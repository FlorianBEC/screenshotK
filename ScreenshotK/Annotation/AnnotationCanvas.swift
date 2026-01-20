import AppKit

protocol AnnotationCanvasDelegate: AnyObject {
    func canvasDidUpdate()
}

class AnnotationCanvas: NSView {

    weak var delegate: AnnotationCanvasDelegate?

    var backgroundImage: NSImage? {
        didSet { needsDisplay = true }
    }

    var annotations: [Annotation] = []
    var selectedAnnotation: Annotation?
    var currentTool: DrawingTool = .arrow
    var currentColor: NSColor = .systemRed
    var currentStrokeWidth: CGFloat = 3.0

    private var currentAnnotation: Annotation?
    private var dragStartPoint: NSPoint?
    private var isDraggingSelection = false
    private var textField: NSTextField?

    override var acceptsFirstResponder: Bool { true }
    override var isFlipped: Bool { false }

    // MARK: - Drawing

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        // Fond
        NSColor.white.setFill()
        bounds.fill()

        // Image de fond
        if let image = backgroundImage {
            image.draw(in: bounds)
        }

        // Annotations existantes
        for annotation in annotations {
            annotation.draw()
        }

        // Annotation en cours de création
        currentAnnotation?.draw()

        // Sélection
        if let selected = selectedAnnotation {
            drawSelectionIndicator(around: selected.bounds)
        }
    }

    private func drawSelectionIndicator(around rect: NSRect) {
        let selectionRect = rect.insetBy(dx: -6, dy: -6)

        // Bordure pointillée
        NSColor.systemBlue.setStroke()
        let path = NSBezierPath(rect: selectionRect)
        path.lineWidth = 1.5
        path.setLineDash([4, 4], count: 2, phase: 0)
        path.stroke()

        // Poignées aux coins
        let handleSize: CGFloat = 8
        let handles = [
            NSPoint(x: selectionRect.minX, y: selectionRect.minY),
            NSPoint(x: selectionRect.maxX, y: selectionRect.minY),
            NSPoint(x: selectionRect.maxX, y: selectionRect.maxY),
            NSPoint(x: selectionRect.minX, y: selectionRect.maxY)
        ]

        NSColor.white.setFill()
        NSColor.systemBlue.setStroke()
        for handle in handles {
            let handleRect = NSRect(
                x: handle.x - handleSize / 2,
                y: handle.y - handleSize / 2,
                width: handleSize,
                height: handleSize
            )
            let handlePath = NSBezierPath(ovalIn: handleRect)
            handlePath.fill()
            handlePath.lineWidth = 1.5
            handlePath.stroke()
        }
    }

    // MARK: - Mouse Events

    override func mouseDown(with event: NSEvent) {
        let location = convert(event.locationInWindow, from: nil)
        dragStartPoint = location

        if currentTool == .selection {
            handleSelectionMouseDown(at: location)
        } else if currentTool == .text {
            handleTextMouseDown(at: location)
        } else {
            startNewAnnotation(at: location)
        }
    }

    override func mouseDragged(with event: NSEvent) {
        let location = convert(event.locationInWindow, from: nil)

        if isDraggingSelection, let start = dragStartPoint, let selected = selectedAnnotation {
            let offset = NSPoint(x: location.x - start.x, y: location.y - start.y)
            selected.move(by: offset)
            dragStartPoint = location
            needsDisplay = true
        } else if let annotation = currentAnnotation {
            updateAnnotation(annotation, to: location)
            needsDisplay = true
        }
    }

    override func mouseUp(with event: NSEvent) {
        if isDraggingSelection {
            isDraggingSelection = false
            delegate?.canvasDidUpdate()
        } else if let annotation = currentAnnotation {
            // Valider l'annotation si elle a une taille suffisante
            if annotation.bounds.width > 5 || annotation.bounds.height > 5 {
                annotations.append(annotation)
                delegate?.canvasDidUpdate()
            }
            currentAnnotation = nil
            needsDisplay = true
        }
        dragStartPoint = nil
    }

    // MARK: - Selection

    private func handleSelectionMouseDown(at location: NSPoint) {
        // Chercher une annotation sous le curseur
        for annotation in annotations.reversed() {
            if annotation.contains(location) {
                selectedAnnotation = annotation
                isDraggingSelection = true
                needsDisplay = true
                return
            }
        }

        // Désélectionner
        selectedAnnotation = nil
        needsDisplay = true
    }

    // MARK: - Text Tool

    private func handleTextMouseDown(at location: NSPoint) {
        // Retirer le champ de texte existant
        finishTextEditing()

        // Créer une nouvelle annotation texte
        let textAnnotation = TextAnnotation(position: location, text: "")
        textAnnotation.strokeColor = currentColor
        textAnnotation.fontSize = currentStrokeWidth * 6

        // Créer un champ de texte pour l'édition
        let textField = NSTextField(frame: NSRect(x: location.x, y: location.y, width: 200, height: 30))
        textField.isBezeled = false
        textField.drawsBackground = false
        textField.font = NSFont.systemFont(ofSize: textAnnotation.fontSize, weight: .medium)
        textField.textColor = currentColor
        textField.focusRingType = .none
        textField.delegate = self
        textField.tag = annotations.count

        addSubview(textField)
        textField.becomeFirstResponder()

        annotations.append(textAnnotation)
        self.textField = textField
    }

    private func finishTextEditing() {
        guard let textField = textField else { return }

        let index = textField.tag
        if index < annotations.count, let textAnnotation = annotations[index] as? TextAnnotation {
            if textField.stringValue.isEmpty {
                // Supprimer l'annotation vide
                annotations.remove(at: index)
            } else {
                textAnnotation.updateText(textField.stringValue)
            }
        }

        textField.removeFromSuperview()
        self.textField = nil
        needsDisplay = true
        delegate?.canvasDidUpdate()
    }

    // MARK: - Annotation Creation

    private func startNewAnnotation(at location: NSPoint) {
        selectedAnnotation = nil

        switch currentTool {
        case .rectangle:
            let annotation = RectangleAnnotation(startPoint: location, endPoint: location)
            annotation.strokeColor = currentColor
            annotation.strokeWidth = currentStrokeWidth
            currentAnnotation = annotation

        case .ellipse:
            let annotation = EllipseAnnotation(startPoint: location, endPoint: location)
            annotation.strokeColor = currentColor
            annotation.strokeWidth = currentStrokeWidth
            currentAnnotation = annotation

        case .arrow:
            let annotation = ArrowAnnotation(startPoint: location, endPoint: location)
            annotation.strokeColor = currentColor
            annotation.strokeWidth = currentStrokeWidth
            currentAnnotation = annotation

        case .line:
            let annotation = LineAnnotation(startPoint: location, endPoint: location)
            annotation.strokeColor = currentColor
            annotation.strokeWidth = currentStrokeWidth
            currentAnnotation = annotation

        case .freehand:
            let annotation = FreehandAnnotation(startPoint: location)
            annotation.strokeColor = currentColor
            annotation.strokeWidth = currentStrokeWidth
            currentAnnotation = annotation

        default:
            break
        }

        needsDisplay = true
    }

    private func updateAnnotation(_ annotation: Annotation, to location: NSPoint) {
        switch annotation {
        case let rect as RectangleAnnotation:
            rect.endPoint = location
        case let ellipse as EllipseAnnotation:
            ellipse.endPoint = location
        case let arrow as ArrowAnnotation:
            arrow.endPoint = location
        case let line as LineAnnotation:
            line.endPoint = location
        case let freehand as FreehandAnnotation:
            freehand.addPoint(location)
        default:
            break
        }
    }

    // MARK: - Keyboard Events

    override func keyDown(with event: NSEvent) {
        // Supprimer avec Backspace ou Delete
        if event.keyCode == 51 || event.keyCode == 117 {
            deleteSelectedAnnotation()
            return
        }

        // Échap pour désélectionner
        if event.keyCode == 53 {
            selectedAnnotation = nil
            needsDisplay = true
            return
        }

        // Raccourcis d'outils
        if let char = event.charactersIgnoringModifiers?.uppercased() {
            for tool in DrawingTool.allCases {
                if tool.rawValue == char {
                    currentTool = tool
                    delegate?.canvasDidUpdate()
                    return
                }
            }
        }

        super.keyDown(with: event)
    }

    func deleteSelectedAnnotation() {
        guard let selected = selectedAnnotation else { return }
        if let index = annotations.firstIndex(where: { $0.id == selected.id }) {
            annotations.remove(at: index)
            selectedAnnotation = nil
            needsDisplay = true
            delegate?.canvasDidUpdate()
        }
    }

    // MARK: - Public Methods

    func clearAllAnnotations() {
        annotations.removeAll()
        selectedAnnotation = nil
        currentAnnotation = nil
        needsDisplay = true
        delegate?.canvasDidUpdate()
    }

    func renderToImage() -> NSImage? {
        guard let backgroundImage = backgroundImage else { return nil }

        let size = backgroundImage.size
        let image = NSImage(size: size)

        image.lockFocus()

        // Dessiner l'image de fond
        backgroundImage.draw(in: NSRect(origin: .zero, size: size))

        // Dessiner les annotations
        for annotation in annotations {
            annotation.draw()
        }

        image.unlockFocus()

        return image
    }
}

// MARK: - NSTextFieldDelegate

extension AnnotationCanvas: NSTextFieldDelegate {
    func controlTextDidEndEditing(_ obj: Notification) {
        finishTextEditing()
    }
}
