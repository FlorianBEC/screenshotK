import AppKit

class LineAnnotation: Annotation {
    let id = UUID()
    var startPoint: NSPoint
    var endPoint: NSPoint
    var strokeColor: NSColor = .systemRed
    var fillColor: NSColor? = nil
    var strokeWidth: CGFloat = 3.0

    var bounds: NSRect {
        let minX = min(startPoint.x, endPoint.x) - strokeWidth
        let maxX = max(startPoint.x, endPoint.x) + strokeWidth
        let minY = min(startPoint.y, endPoint.y) - strokeWidth
        let maxY = max(startPoint.y, endPoint.y) + strokeWidth
        return NSRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    init(startPoint: NSPoint, endPoint: NSPoint) {
        self.startPoint = startPoint
        self.endPoint = endPoint
    }

    func draw() {
        let path = NSBezierPath()
        path.move(to: startPoint)
        path.line(to: endPoint)
        path.lineWidth = strokeWidth
        path.lineCapStyle = .round

        strokeColor.setStroke()
        path.stroke()
    }

    func contains(_ point: NSPoint) -> Bool {
        let distance = distanceFromPointToLine(point: point, lineStart: startPoint, lineEnd: endPoint)
        return distance < strokeWidth * 3
    }

    private func distanceFromPointToLine(point: NSPoint, lineStart: NSPoint, lineEnd: NSPoint) -> CGFloat {
        let dx = lineEnd.x - lineStart.x
        let dy = lineEnd.y - lineStart.y
        let length = hypot(dx, dy)

        guard length > 0 else { return hypot(point.x - lineStart.x, point.y - lineStart.y) }

        let t = max(0, min(1, ((point.x - lineStart.x) * dx + (point.y - lineStart.y) * dy) / (length * length)))
        let projX = lineStart.x + t * dx
        let projY = lineStart.y + t * dy

        return hypot(point.x - projX, point.y - projY)
    }

    func move(by offset: NSPoint) {
        startPoint.x += offset.x
        startPoint.y += offset.y
        endPoint.x += offset.x
        endPoint.y += offset.y
    }
}
