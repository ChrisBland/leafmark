import AppKit

/// Anchor to text so inserting lines above the viewport keeps the same passage on screen.
struct TextPosition {
    let origin: NSPoint
    private let line: String
    private let index: Int
    private let offset: CGFloat

    init?(in scroll: NSScrollView?) {
        guard let scroll, let text = scroll.documentView as? NSTextView,
              let layout = text.layoutManager, let container = text.textContainer, layout.numberOfGlyphs > 0 else { return nil }
        origin = scroll.contentView.bounds.origin
        let inset = text.textContainerOrigin
        let point = NSPoint(x: 0, y: max(0, origin.y - inset.y))
        let glyph = layout.glyphIndex(for: point, in: container)
        index = layout.characterIndexForGlyph(at: glyph)
        let value = text.string as NSString
        let end = NSMaxRange(value.lineRange(for: NSRange(location: index, length: 0)))
        line = value.substring(with: NSRange(location: index, length: min(128, end - index)))
        offset = origin.y - layout.lineFragmentRect(forGlyphAt: glyph, effectiveRange: nil).minY - inset.y
    }

    func restore(in scroll: NSScrollView) {
        guard let text = scroll.documentView as? NSTextView, let layout = text.layoutManager else { return }
        let value = text.string as NSString
        var point = origin
        if origin.y > 0, !line.isEmpty, value.length > 0 {
            let pivot = min(index, value.length)
            let before = value.range(of: line, options: [.literal, .backwards], range: NSRange(location: 0, length: min(value.length, pivot + (line as NSString).length)))
            let after = value.range(of: line, options: .literal, range: NSRange(location: pivot, length: value.length - pivot))
            let found = [before, after].filter { $0.location != NSNotFound }.min { abs($0.location - index) < abs($1.location - index) }
            if let found {
                layout.ensureLayout(forCharacterRange: found)
                let glyph = layout.glyphIndexForCharacter(at: found.location)
                point.y = layout.lineFragmentRect(forGlyphAt: glyph, effectiveRange: nil).minY + text.textContainerOrigin.y + offset
            }
        }
        let clip = scroll.contentView
        clip.scroll(to: clip.constrainBoundsRect(NSRect(origin: point, size: clip.bounds.size)).origin)
        scroll.reflectScrolledClipView(clip)
    }
}
