import AppKit

class TextAnnotation: Annotation {
    let id = UUID()
    var text: String
    var position: NSPoint
    var fontSize: CGFloat = 18.0
    var strokeColor: NSColor = .systemRed
    var fillColor: NSColor? = nil
    var strokeWidth: CGFloat = 1.0

    private var cachedBounds: NSRect?

    var bounds: NSRect {
        if let cached = cachedBounds {
            return cached
        }
        let attributes = textAttributes
        let size = text.isEmpty ? NSSize(width: 100, height: fontSize + 4) : text.size(withAttributes: attributes)
        let rect = NSRect(
            x: position.x,
            y: position.y,
            width: max(size.width + 8, 50),
            height: size.height + 4
        )
        cachedBounds = rect
        return rect
    }

    private var textAttributes: [NSAttributedString.Key: Any] {
        [
            .font: NSFont.systemFont(ofSize: fontSize, weight: .medium),
            .foregroundColor: strokeColor
        ]
    }

    init(position: NSPoint, text: String = "") {
        self.position = position
        self.text = text
    }

    func draw() {
        // Fond semi-transparent
        if let fill = fillColor {
            fill.setFill()
            let bgRect = bounds.insetBy(dx: -4, dy: -2)
            let bgPath = NSBezierPath(roundedRect: bgRect, xRadius: 4, yRadius: 4)
            bgPath.fill()
        }

        // Texte
        let attributes = textAttributes
        text.draw(at: NSPoint(x: position.x + 4, y: position.y + 2), withAttributes: attributes)
    }

    func contains(_ point: NSPoint) -> Bool {
        let hitArea = bounds.insetBy(dx: -8, dy: -8)
        return hitArea.contains(point)
    }

    func move(by offset: NSPoint) {
        position.x += offset.x
        position.y += offset.y
        cachedBounds = nil
    }

    func updateText(_ newText: String) {
        text = newText
        cachedBounds = nil
    }
}
