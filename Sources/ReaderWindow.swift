import AppKit
import WebKit

enum Mode: Int, CaseIterable {
    case preview, raw, diff
    var title: String { ["Preview", "Raw", "Diff"][rawValue] }
}

final class ReaderWindow: NSWindowController, NSWindowDelegate {
    let url: URL
    private var loadedFile: MarkdownFile?
    private var baseline: URL?
    private var revision = 0
    private var readRevision = 0
    private var mode = Mode.preview
    private let sections = NSSegmentedControl(labels: Mode.allCases.map(\.title), trackingMode: .selectOne, target: nil, action: nil)
    private let body = NSView()
    let findBar = FindBar()
    private let outline = NSPopUpButton(frame: .zero, pullsDown: true)
    private var preview: Preview?
    private var documentMonitor: FileMonitor?
    private var baselineMonitor: FileMonitor?
    private let footer = NSTextField(labelWithString: "")
    private let compare = NSButton(title: "Compare with File…", target: nil, action: nil)
    private let reset = NSButton(title: "Use Git HEAD", target: nil, action: nil)
    private let app: ReaderApp

    init(url: URL, app: ReaderApp) {
        self.url = url
        self.app = app
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 864, height: 680),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        super.init(window: window)
        window.title = url.lastPathComponent
        window.representedURL = url
        window.minSize = NSSize(width: 510, height: 320)
        window.isReleasedWhenClosed = false
        window.setFrameAutosaveName("Leafmark reader")
        window.delegate = self
        sections.target = self
        sections.action = #selector(changeSection)
        sections.selectedSegment = mode.rawValue
        sections.setAccessibilityLabel("Reading view")
        for viewMode in Mode.allCases {
            sections.setToolTip("\(viewMode.title) (⌘\(viewMode.rawValue + 1))", forSegment: viewMode.rawValue)
        }
        let open = NSButton(image: NSImage(systemSymbolName: "folder", accessibilityDescription: "Open Markdown")!,
                            target: app, action: #selector(ReaderApp.openPanel))
        open.isBordered = false
        open.toolTip = "Open Markdown… (⌘O)"
        compare.target = self
        compare.action = #selector(compareFile)
        reset.target = self
        reset.action = #selector(useGit)
        outline.addItem(withTitle: "Headings")
        outline.isEnabled = false
        outline.setAccessibilityLabel("Jump to Heading")
        outline.toolTip = "Jump to Heading (⌘J)"
        findBar.content = { [weak self] in self?.body.subviews.first }
        let header = NSStackView(views: [open, sections, NSView(), outline, reset, compare])
        header.spacing = 12
        header.edgeInsets = NSEdgeInsets(top: 9, left: 16, bottom: 9, right: 16)
        header.views[2].setContentHuggingPriority(.defaultLow, for: .horizontal)
        compare.isHidden = true
        reset.isHidden = true
        footer.font = .monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        footer.textColor = .secondaryLabelColor
        footer.lineBreakMode = .byTruncatingMiddle
        let bottom = NSStackView(views: [footer])
        bottom.edgeInsets = NSEdgeInsets(top: 5, left: 16, bottom: 5, right: 16)
        let stack = NSStackView(views: [header, findBar, Self.separator(), body, Self.separator(), bottom])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 0
        for item in stack.arrangedSubviews { item.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true }
        window.contentView = stack
        documentMonitor = FileMonitor(url) { [weak self] in self?.reload() }
        reload()
    }

    required init?(coder: NSCoder) { fatalError() }

    private static func separator() -> NSBox {
        let rule = NSBox()
        rule.boxType = .separator
        return rule
    }

    func windowWillClose(_ notification: Notification) {
        revision += 1
        readRevision += 1
        documentMonitor = nil
        baselineMonitor = nil
        app.closed(self)
    }

    @objc private func changeSection() { select(Mode(rawValue: sections.selectedSegment)!) }

    func select(_ next: Mode) {
        guard next != mode else { return }
        mode = next
        sections.selectedSegment = next.rawValue
        display()
    }

    func reload() {
        readRevision += 1
        let request = readRevision, url = self.url
        if loadedFile == nil { footer.stringValue = "Reading \(url.lastPathComponent)…" }
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = Result { try MarkdownFile(url) }
            DispatchQueue.main.async { [weak self] in
                guard let self, request == self.readRevision else { return }
                switch result {
                case .success(let file):
                    if self.loadedFile == nil && file.byteCount > 1_048_576 && self.mode == .preview {
                        self.mode = .raw
                        self.sections.selectedSegment = Mode.raw.rawValue
                    }
                    let hadFile = self.loadedFile != nil
                    self.loadedFile = file
                    self.display(preservePosition: hadFile)
                    if !hadFile { self.app.didRead(url) }
                case .failure(let error):
                    self.revision += 1
                    if self.loadedFile == nil { self.replaceBody(with: self.message(error.localizedDescription)) }
                    self.footer.stringValue = "Could not reload · " + error.localizedDescription
                }
            }
        }
    }

    @objc func compareFile() {
        guard let window else { return }
        let panel = app.filePanel()
        panel.prompt = "Compare"
        panel.message = "Choose the earlier file to compare with \(url.lastPathComponent)."
        panel.beginSheetModal(for: window) { [weak self] response in
            guard response == .OK, let url = panel.url, let self else { return }
            self.baseline = url
            self.baselineMonitor = FileMonitor(url) { [weak self] in
                guard let self, self.mode == .diff else { return }
                self.display(preservePosition: true)
            }
            self.mode = .diff
            self.sections.selectedSegment = Mode.diff.rawValue
            self.display()
        }
    }

    @objc private func useGit() {
        baseline = nil
        baselineMonitor = nil
        display()
    }

    var canJump: Bool { !outline.isHidden && outline.isEnabled }
    func showOutline() { if canJump { outline.performClick(nil) } }

    private func setOutline(_ headings: [[String: Any]]) {
        outline.removeAllItems()
        outline.addItem(withTitle: "Headings")
        for heading in headings {
            guard let id = heading["id"] as? String, let title = heading["title"] as? String,
                  let level = heading["level"] as? Int else { continue }
            let item = NSMenuItem(title: title, action: #selector(jump(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = id
            item.indentationLevel = max(0, level - 1)
            outline.menu?.addItem(item)
        }
        outline.isEnabled = outline.numberOfItems > 1
    }

    @objc private func jump(_ sender: NSMenuItem) {
        if let id = sender.representedObject as? String { preview?.jump(to: id) }
    }

    private func display(preservePosition: Bool = false) {
        revision += 1
        findBar.contentChanged()
        outline.isHidden = mode != .preview
        if mode != .preview { preview = nil }
        compare.isHidden = mode != .diff
        reset.isHidden = mode != .diff || baseline == nil
        guard let document = loadedFile else { return }
        let size = ByteCountFormatter.string(fromByteCount: Int64(document.byteCount), countStyle: .file)
        footer.stringValue = "\(url.lastPathComponent)   ·   \(size)"
        switch mode {
        case .preview:
            if let preview {
                preview.update(document)
            } else {
                let next = Preview(document) { [weak app] url in app?.open(url) }
                next.onOutline = { [weak self] headings in self?.setOutline(headings) }
                setOutline([])
                preview = next
                replaceBody(with: next.makeView())
            }
        case .raw:
            showText(document.text, diff: false, preservePosition: preservePosition)
        case .diff:
            let request = revision, baseline = self.baseline
            footer.stringValue = "\(baseline?.lastPathComponent ?? "Git HEAD")   →   \(url.lastPathComponent)"
            if !preservePosition { replaceBody(with: message("Comparing files…")) }
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                let result = Result { try document.unifiedDiff(against: baseline) }
                DispatchQueue.main.async { [weak self] in
                    guard let self, request == self.revision else { return }
                    switch result {
                    case .success(let patch):
                        if patch.isEmpty { self.replaceBody(with: self.message("No differences.")) }
                        else { self.showText(patch, diff: true, preservePosition: preservePosition) }
                    case .failure(let error):
                        self.replaceBody(with: self.message(error.localizedDescription))
                    }
                }
            }
        }
    }

    private func message(_ string: String) -> NSView {
        let view = NSView(), label = NSTextField(wrappingLabelWithString: string)
        label.alignment = .center
        label.textColor = .secondaryLabelColor
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([label.centerXAnchor.constraint(equalTo: view.centerXAnchor), label.centerYAnchor.constraint(equalTo: view.centerYAnchor),
                                     label.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, constant: -60),
                                     label.widthAnchor.constraint(lessThanOrEqualToConstant: 380)])
        return view
    }

    private func replaceBody(with view: NSView) {
        body.subviews.forEach { $0.removeFromSuperview() }
        view.frame = body.bounds
        view.autoresizingMask = [.width, .height]
        body.addSubview(view)
        if !findBar.isHidden,
           let editor = window?.firstResponder as? NSTextView, editor.isFieldEditor { return }
        if let scroll = view as? NSScrollView { window?.makeFirstResponder(scroll.documentView) }
        else if view is WKWebView { window?.makeFirstResponder(view) }
    }

    private func showText(_ value: String, diff: Bool, preservePosition: Bool) {
        let existing = preservePosition ? body.subviews.first as? NSScrollView : nil
        let scroll = existing ?? NSTextView.scrollableTextView()
        let text = scroll.documentView as! NSTextView
        if existing == nil {
            text.isEditable = false
            text.isRichText = false
            text.isAutomaticLinkDetectionEnabled = false
            text.textContainerInset = NSSize(width: 22, height: 18)
            // Use the same layout manager for drawing and locating the visible line on reload.
            text.layoutManager?.allowsNonContiguousLayout = false
            replaceBody(with: scroll)
        }
        let anchor = TextPosition(in: existing)
        text.string = value
        text.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
        text.textColor = .textColor
        text.setAccessibilityLabel(diff ? "Unified diff" : "Raw Markdown")
        if diff, let storage = text.textStorage {
            let lines = value as NSString
            var offset = 0, number = 0
            storage.beginEditing()
            while offset < lines.length {
                let range = lines.lineRange(for: NSRange(location: offset, length: 0))
                let color: NSColor?
                switch (number, lines.character(at: offset)) {
                case (0...1, _): color = .secondaryLabelColor
                case (_, 43): color = .systemGreen
                case (_, 45): color = .systemRed
                case (_, 64): color = .systemBlue
                default: color = nil
                }
                if let color { storage.addAttribute(.foregroundColor, value: color, range: range) }
                offset = NSMaxRange(range)
                number += 1
            }
            storage.endEditing()
        }
        anchor?.restore(in: scroll)
    }
}
