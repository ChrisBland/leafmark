import AppKit
import WebKit

final class FindBar: NSStackView, NSSearchFieldDelegate {
    private let field = NSSearchField()
    private let status = NSTextField(labelWithString: "")
    private var request = 0
    var content: (() -> NSView?)?

    init() {
        super.init(frame: .zero)
        orientation = .horizontal
        spacing = 8
        edgeInsets = NSEdgeInsets(top: 4, left: 16, bottom: 8, right: 16)
        field.placeholderString = "Find in this view"
        field.setAccessibilityLabel("Find in this view")
        field.delegate = self
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        status.setContentCompressionResistancePriority(.required, for: .horizontal)
        status.textColor = .secondaryLabelColor
        status.font = .systemFont(ofSize: 11)
        addArrangedSubview(field)
        addArrangedSubview(status)
        for (symbol, label, action) in [("chevron.up", "Previous match", #selector(previous)),
                                        ("chevron.down", "Next match", #selector(next))] {
            let button = NSButton(image: NSImage(systemSymbolName: symbol, accessibilityDescription: label)!, target: self, action: action)
            button.toolTip = label
            addArrangedSubview(button)
        }
        addArrangedSubview(NSButton(title: "Done", target: self, action: #selector(dismiss)))
        isHidden = true
    }

    required init?(coder: NSCoder) { fatalError() }

    func show() {
        isHidden = false
        field.selectText(nil)
    }

    @objc private func dismiss() {
        request += 1
        isHidden = true
        status.stringValue = ""
        if let scroll = content?() as? NSScrollView { window?.makeFirstResponder(scroll.documentView) }
        else { window?.makeFirstResponder(content?()) }
    }

    @objc func next() { search(backwards: false) }
    @objc func previous() { search(backwards: true) }
    func controlTextDidChange(_ notification: Notification) { search(backwards: false, incremental: true) }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        switch selector {
        case #selector(NSResponder.cancelOperation(_:)): dismiss()
        case #selector(NSResponder.insertNewline(_:)):
            if NSApp.currentEvent?.modifierFlags.contains(.shift) == true { previous() } else { next() }
        default: return false
        }
        return true
    }

    func contentChanged() {
        request += 1
        status.stringValue = ""
    }

    private func search(backwards: Bool, incremental: Bool = false) {
        request += 1
        let id = request, query = field.stringValue
        guard !query.isEmpty else {
            if isHidden { show() }
            status.stringValue = ""
            if let web = content?() as? WKWebView { web.find("", configuration: .init()) { _ in } }
            return
        }
        isHidden = false
        if let web = content?() as? WKWebView {
            let config = WKFindConfiguration()
            config.backwards = backwards
            config.wraps = true
            web.find(query, configuration: config) { [weak self] result in
                guard let self, id == self.request else { return }
                self.status.stringValue = result.matchFound ? "" : "No matches"
            }
        } else if let scroll = content?() as? NSScrollView, let text = scroll.documentView as? NSTextView {
            let value = text.string as NSString, selected = text.selectedRange()
            let options: NSString.CompareOptions = backwards ? [.caseInsensitive, .backwards] : [.caseInsensitive]
            let pivot = backwards || incremental ? selected.location : NSMaxRange(selected)
            let before = NSRange(location: 0, length: pivot), after = NSRange(location: pivot, length: value.length - pivot)
            var match = value.range(of: query, options: options, range: backwards ? before : after)
            if match.location == NSNotFound { match = value.range(of: query, options: options, range: backwards ? after : before) }
            status.stringValue = match.location == NSNotFound ? "No matches" : ""
            if match.location != NSNotFound {
                text.setSelectedRange(match)
                text.scrollRangeToVisible(match)
                text.showFindIndicator(for: match)
            }
        } else {
            status.stringValue = "No matches"
        }
    }
}
