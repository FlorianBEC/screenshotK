import AppKit

class RectangleAnnotation: Annotation {
    let id = UUID()
    var startPoint: NSPoint
    var endPoint: NSPoint
    var strokeColor: NSColor = .systemRed
    var fillColor: NSColor? = nil
    var strokeWidth: CGFloat = 3.0

    var bounds: NSRect {
        NSRect(
            x: min(startPoint.x, endPoint.x),
            y: min(startPoint.y, endPoint.y),
            width: abs(endPoint.x - startPoint.x),
            height: abs(endPoint.y - startPoint.y)
        )
    }

    init(startPoint: NSPoint, endPoint: NSPoint) {
        self.startPoint = startPoint
        self.endPoint = endPoint
    }

    func draw() {
        let path = NSBezierPath(rect: bounds)
        path.lineWidth = strokeWidth
        path.lineJoinStyle = .round

        if let fill = fillColor {
            fill.setFill()
            path.fill()
        }

        strokeColor.setStroke()
        path.stroke()
    }

    func contains(_ point: NSPoint) -> Bool {
        let hitArea = bounds.insetBy(dx: -strokeWidth * 2, dy: -strokeWidth * 2)
        return hitArea.contains(point)
    }

    func move(by offset: NSPoint) {
        startPoint.x += offset.x
        startPoint.y += offset.y
        endPoint.x += offset.x
        endPoint.y += offset.y
    }
}
