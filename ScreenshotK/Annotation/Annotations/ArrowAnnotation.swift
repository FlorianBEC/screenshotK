import AppKit

class ArrowAnnotation: Annotation {
    let id = UUID()
    var startPoint: NSPoint
    var endPoint: NSPoint
    var strokeColor: NSColor = .systemRed
    var fillColor: NSColor? = nil
    var strokeWidth: CGFloat = 3.0

    private let headLength: CGFloat = 20.0
    private let headWidth: CGFloat = 12.0

    var bounds: NSRect {
        let minX = min(startPoint.x, endPoint.x) - headWidth
        let maxX = max(startPoint.x, endPoint.x) + headWidth
        let minY = min(startPoint.y, endPoint.y) - headWidth
        let maxY = max(startPoint.y, endPoint.y) + headWidth
        return NSRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    init(startPoint: NSPoint, endPoint: NSPoint) {
        self.startPoint = startPoint
        self.endPoint = endPoint
    }

    func draw() {
        let path = createArrowPath()
        path.lineWidth = strokeWidth
        path.lineCapStyle = .round
        path.lineJoinStyle = .round

        strokeColor.setStroke()
        strokeColor.setFill()
        path.fill()
        path.stroke()
    }

    private func createArrowPath() -> NSBezierPath {
        let dx = endPoint.x - startPoint.x
        let dy = endPoint.y - startPoint.y
        let length = hypot(dx, dy)

        guard length > 0 else { return NSBezierPath() }

        let angle = atan2(dy, dx)

        // Points de la tête de flèche
        let headPoint1 = NSPoint(
            x: endPoint.x - headLength * cos(angle - .pi / 6),
            y: endPoint.y - headLength * sin(angle - .pi / 6)
        )
        let headPoint2 = NSPoint(
            x: endPoint.x - headLength * cos(angle + .pi / 6),
            y: endPoint.y - headLength * sin(angle + .pi / 6)
        )

        // Point de jonction (où la ligne rejoint la tête)
        let junctionPoint = NSPoint(
            x: endPoint.x - headLength * 0.6 * cos(angle),
            y: endPoint.y - headLength * 0.6 * sin(angle)
        )

        let path = NSBezierPath()

        // Ligne principale
        path.move(to: startPoint)
        path.line(to: junctionPoint)

        // Tête de flèche
        let headPath = NSBezierPath()
        headPath.move(to: endPoint)
        headPath.line(to: headPoint1)
        headPath.line(to: junctionPoint)
        headPath.line(to: headPoint2)
        headPath.close()

        path.append(headPath)

        return path
    }

    func contains(_ point: NSPoint) -> Bool {
        // Vérifier si le point est proche de la ligne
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
