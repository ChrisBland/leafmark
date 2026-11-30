import AppKit
import UniformTypeIdentifiers
#if LEAFMARK_UPDATES
import Sparkle
#endif

final class WelcomeView: NSView {
    weak var app: ReaderApp?
    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        urls(sender).isEmpty ? [] : .copy
    }
    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        let files = urls(sender)
        files.forEach { app?.open($0) }
        return !files.isEmpty
    }
    private func urls(_ sender: NSDraggingInfo) -> [URL] {
        let urls = sender.draggingPasteboard.readObjects(forClasses: [NSURL.self],
                                                          options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
        return urls.filter { ReaderApp.extensions.contains($0.pathExtension.lowercased()) }
    }
}

final class ReaderApp: NSObject, NSApplicationDelegate, NSMenuItemValidation {
    static let extensions = ["md", "markdown", "mdown", "mkd", "mkdn", "mdwn"]
    private var readers: [URL: ReaderWindow] = [:]
    private var welcome: NSWindow?
    #if LEAFMARK_UPDATES
    private let updates = SPUStandardUpdaterController(startingUpdater: false, updaterDelegate: nil, userDriverDelegate: nil)
    #endif
    private var activeReader: ReaderWindow? { NSApp.keyWindow?.windowController as? ReaderWindow }
    private var guideURL: URL { Bundle.main.url(forResource: "Guide", withExtension: "md")! }

    func applicationWillFinishLaunching(_ notification: Notification) { buildMenu() }
    func applicationDidFinishLaunching(_ notification: Notification) {
        #if LEAFMARK_UPDATES
        updates.startUpdater()
        #endif
        if readers.isEmpty { showWelcome() }
        NSApp.activate(ignoringOtherApps: true)
    }
    func application(_ application: NSApplication, open urls: [URL]) {
        urls.filter(\.isFileURL).forEach(open)
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if !hasVisibleWindows { showWelcome() }
        return true
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func open(_ url: URL) {
        let file = url.standardizedFileURL
        if let reader = readers[file] {
            reader.showWindow(nil)
            return
        }
        let reader = ReaderWindow(url: file, app: self)
        if let previous = NSApp.keyWindow, previous.windowController is ReaderWindow {
            reader.window?.cascadeTopLeft(from: NSPoint(x: previous.frame.minX + 18, y: previous.frame.maxY - 18))
        } else if UserDefaults.standard.string(forKey: "NSWindow Frame Leafmark reader") == nil {
            reader.window?.center()
        }
        readers[file] = reader
        reader.showWindow(nil)
        welcome?.close()
        welcome = nil
    }

    func closed(_ reader: ReaderWindow) { readers.removeValue(forKey: reader.url) }
    func didRead(_ url: URL) {
        if url != guideURL { NSDocumentController.shared.noteNewRecentDocumentURL(url) }
    }

    func filePanel() -> NSOpenPanel {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = Self.extensions.compactMap { UTType(filenameExtension: $0) }
        return panel
    }

    @objc func openPanel() {
        let panel = filePanel()
        panel.allowsMultipleSelection = true
        if panel.runModal() == .OK { panel.urls.forEach(open) }
    }

    @objc private func showGuide() { open(guideURL) }
    @objc private func reloadFile() { activeReader?.reload() }
    @objc private func compareFile() { activeReader?.compareFile() }
    @objc private func findText() { activeReader?.findBar.show() }
    @objc private func nextMatch() { activeReader?.findBar.next() }
    @objc private func previousMatch() { activeReader?.findBar.previous() }
    @objc private func showOutline() { activeReader?.showOutline() }
    @objc private func showMode(_ sender: NSMenuItem) {
        if let mode = Mode(rawValue: sender.tag) { activeReader?.select(mode) }
    }

    #if LEAFMARK_UPDATES
    @objc private func toggleUpdates() {
        let enabled = !updates.updater.automaticallyChecksForUpdates
        updates.updater.automaticallyChecksForUpdates = enabled
        updates.updater.automaticallyDownloadsUpdates = enabled
    }
    #endif

    @objc private func makeDefault() {
        let markdown = UTType(importedAs: "net.daringfireball.markdown", conformingTo: .plainText)
        NSWorkspace.shared.setDefaultApplication(at: Bundle.main.bundleURL, toOpen: markdown) { error in
            DispatchQueue.main.async {
                let alert = NSAlert()
                if let error {
                    alert.messageText = "The default reader could not be changed."
                    alert.informativeText = error.localizedDescription + "\n\nIn Finder, select a Markdown file, press ⌘I, choose Leafmark under Open with, then click Change All."
                } else {
                    alert.messageText = "Leafmark is your default Markdown reader."
                    alert.informativeText = "Double-click a Markdown file in Finder to open it here."
                }
                alert.runModal()
            }
        }
    }

    private func showWelcome() {
        if let welcome { welcome.makeKeyAndOrderFront(nil); return }
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 530, height: 380),
                              styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.title = "Leafmark"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        let content = WelcomeView()
        content.app = self
        content.registerForDraggedTypes([.fileURL])
        window.contentView = content
        let icon = NSImageView(image: NSApp.applicationIconImage)
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.setAccessibilityElement(false)
        icon.widthAnchor.constraint(equalToConstant: 80).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 80).isActive = true
        let title = NSTextField(labelWithString: "Leafmark")
        title.font = NSFont(name: "Georgia", size: 38) ?? .systemFont(ofSize: 38, weight: .semibold)
        let subtitle = NSTextField(labelWithString: "Drop a Markdown file here to read it.")
        subtitle.textColor = .secondaryLabelColor
        let button = NSButton(title: "Open Markdown…", target: self, action: #selector(openPanel))
        button.bezelStyle = .rounded
        button.controlSize = .large
        button.keyEquivalent = "\r"
        let guide = NSButton(title: "Read the guide", target: self, action: #selector(showGuide))
        guide.bezelStyle = .inline
        let column = NSStackView(views: [icon, title, subtitle, button, guide])
        column.orientation = .vertical
        column.spacing = 8
        column.setCustomSpacing(22, after: subtitle)
        column.setCustomSpacing(12, after: button)
        column.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(column)
        NSLayoutConstraint.activate([column.centerXAnchor.constraint(equalTo: content.centerXAnchor),
                                     column.centerYAnchor.constraint(equalTo: content.centerYAnchor)])
        window.center()
        welcome = window
        window.makeKeyAndOrderFront(nil)
    }

    private func buildMenu() {
        let bar = NSMenu()
        func menu(_ title: String) -> NSMenu {
            let item = NSMenuItem()
            bar.addItem(item)
            let menu = NSMenu(title: title)
            item.submenu = menu
            return menu
        }
        let app = menu("Leafmark")
        app.addItem(withTitle: "About Leafmark", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        #if LEAFMARK_UPDATES
        app.addItem(withTitle: "Check for Updates…", action: #selector(SPUStandardUpdaterController.checkForUpdates(_:)), keyEquivalent: "").target = updates
        app.addItem(withTitle: "Automatically Update Leafmark", action: #selector(toggleUpdates), keyEquivalent: "").target = self
        app.addItem(.separator())
        #endif
        app.addItem(withTitle: "Make Default Markdown Reader…", action: #selector(makeDefault), keyEquivalent: "").target = self
        app.addItem(.separator())
        app.addItem(withTitle: "Hide Leafmark", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        app.addItem(withTitle: "Quit Leafmark", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let file = menu("File")
        file.addItem(withTitle: "Open Markdown…", action: #selector(openPanel), keyEquivalent: "o").target = self
        file.addItem(withTitle: "Compare with File…", action: #selector(compareFile), keyEquivalent: "").target = self
        file.addItem(withTitle: "Reload File", action: #selector(reloadFile), keyEquivalent: "r").target = self
        file.addItem(.separator())
        file.addItem(withTitle: "Close Window", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        let edit = menu("Edit")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        edit.addItem(.separator())
        edit.addItem(withTitle: "Find…", action: #selector(findText), keyEquivalent: "f").target = self
        edit.addItem(withTitle: "Find Next", action: #selector(nextMatch), keyEquivalent: "g").target = self
        let previous = edit.addItem(withTitle: "Find Previous", action: #selector(previousMatch), keyEquivalent: "g")
        previous.target = self
        previous.keyEquivalentModifierMask = [.command, .shift]
        let view = menu("View")
        for mode in Mode.allCases {
            let item = view.addItem(withTitle: mode.title, action: #selector(showMode(_:)), keyEquivalent: String(mode.rawValue + 1))
            item.target = self
            item.tag = mode.rawValue
        }
        view.addItem(.separator())
        view.addItem(withTitle: "Jump to Heading…", action: #selector(showOutline), keyEquivalent: "j").target = self
        let windows = menu("Window")
        windows.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        NSApp.windowsMenu = windows
        let help = menu("Help")
        help.addItem(withTitle: "Leafmark Guide", action: #selector(showGuide), keyEquivalent: "").target = self
        NSApp.mainMenu = bar
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        #if LEAFMARK_UPDATES
        if menuItem.action == #selector(toggleUpdates) {
            menuItem.state = updates.updater.automaticallyChecksForUpdates ? .on : .off
            return true
        }
        #endif
        switch menuItem.action {
        case #selector(reloadFile), #selector(compareFile), #selector(showMode(_:)),
             #selector(findText), #selector(nextMatch), #selector(previousMatch): return activeReader != nil
        case #selector(showOutline): return activeReader?.canJump == true
        default: return true
        }
    }
}
