import AppKit

// MARK: - Protocol

protocol Annotation: AnyObject {
    var id: UUID { get }
    var strokeColor: NSColor { get set }
    var fillColor: NSColor? { get set }
    var strokeWidth: CGFloat { get set }
    var bounds: NSRect { get }

    func draw()
    func contains(_ point: NSPoint) -> Bool
    func move(by offset: NSPoint)
}

// MARK: - Drawing Tool Enum

enum DrawingTool: String, CaseIterable {
    case selection = "V"
    case rectangle = "R"
    case ellipse = "O"
    case arrow = "A"
    case line = "L"
    case freehand = "P"
    case text = "T"

    var name: String {
        switch self {
        case .selection: return "Sélection"
        case .rectangle: return "Rectangle"
        case .ellipse: return "Ellipse"
        case .arrow: return "Flèche"
        case .line: return "Ligne"
        case .freehand: return "Crayon"
        case .text: return "Texte"
        }
    }

    var icon: String {
        switch self {
        case .selection: return "arrow.up.left"
        case .rectangle: return "rectangle"
        case .ellipse: return "circle"
        case .arrow: return "arrow.right"
        case .line: return "line.diagonal"
        case .freehand: return "pencil"
        case .text: return "textformat"
        }
    }
}

// MARK: - Color Preset

enum ColorPreset: CaseIterable {
    case red, orange, yellow, green, blue, purple, black, white

    var color: NSColor {
        switch self {
        case .red: return NSColor.systemRed
        case .orange: return NSColor.systemOrange
        case .yellow: return NSColor.systemYellow
        case .green: return NSColor.systemGreen
        case .blue: return NSColor.systemBlue
        case .purple: return NSColor.systemPurple
        case .black: return NSColor.black
        case .white: return NSColor.white
        }
    }
}
