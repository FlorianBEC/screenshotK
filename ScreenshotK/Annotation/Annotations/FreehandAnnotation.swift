import AppKit

class FreehandAnnotation: Annotation {
    let id = UUID()
    var points: [NSPoint] = []
    var strokeColor: NSColor = .systemRed
    var fillColor: NSColor? = nil
    var strokeWidth: CGFloat = 3.0

    var bounds: NSRect {
        guard !points.isEmpty else { return .zero }
        let xs = points.map { $0.x }
        let ys = points.map { $0.y }
        let padding = strokeWidth
        return NSRect(
            x: (xs.min() ?? 0) - padding,
            y: (ys.min() ?? 0) - padding,
            width: ((xs.max() ?? 0) - (xs.min() ?? 0)) + padding * 2,
            height: ((ys.max() ?? 0) - (ys.min() ?? 0)) + padding * 2
        )
    }

    init(startPoint: NSPoint) {
        self.points = [startPoint]
    }

    func addPoint(_ point: NSPoint) {
        points.append(point)
    }

    func draw() {
        guard points.count > 1 else { return }

        let path = NSBezierPath()
        path.move(to: points[0])

        // Utiliser des courbes pour un tracé plus lisse
        if points.count > 2 {
            for i in 1..<points.count - 1 {
                let p0 = points[i - 1]
                let p1 = points[i]
                let p2 = points[i + 1]

                let midPoint1 = NSPoint(x: (p0.x + p1.x) / 2, y: (p0.y + p1.y) / 2)
                let midPoint2 = NSPoint(x: (p1.x + p2.x) / 2, y: (p1.y + p2.y) / 2)

                path.line(to: midPoint1)
                path.curve(to: midPoint2, controlPoint1: p1, controlPoint2: p1)
            }
            path.line(to: points.last!)
        } else {
            for point in points.dropFirst() {
                path.line(to: point)
            }
        }

        path.lineWidth = strokeWidth
        path.lineCapStyle = .round
        path.lineJoinStyle = .round

        strokeColor.setStroke()
        path.stroke()
    }

    func contains(_ point: NSPoint) -> Bool {
        guard points.count > 1 else { return false }

        for i in 0..<points.count - 1 {
            let distance = distanceFromPointToLine(point: point, lineStart: points[i], lineEnd: points[i + 1])
            if distance < strokeWidth * 3 {
                return true
            }
        }
        return false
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
        for i in 0..<points.count {
            points[i].x += offset.x
            points[i].y += offset.y
        }
    }
}
