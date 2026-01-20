import AppKit

class RegionSelector: NSObject {

    private var overlayWindow: NSWindow?
    private var selectionView: RegionSelectionView?
    private let completion: (NSRect?) -> Void

    init(completion: @escaping (NSRect?) -> Void) {
        self.completion = completion
        super.init()
    }

    func show() {
        guard let screen = NSScreen.main else { return }

        let window = NSWindow(
            contentRect: screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        window.level = .screenSaver
        window.isOpaque = false
        window.backgroundColor = NSColor.black.withAlphaComponent(0.3)
        window.ignoresMouseEvents = false
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let selectionView = RegionSelectionView(frame: screen.frame)
        selectionView.onSelectionComplete = { [weak self] rect in
            self?.handleSelection(rect)
        }
        selectionView.onCancel = { [weak self] in
            self?.cancel()
        }

        window.contentView = selectionView
        window.makeKeyAndOrderFront(nil)

        self.overlayWindow = window
        self.selectionView = selectionView

        NSApp.activate(ignoringOtherApps: true)
    }

    private func handleSelection(_ rect: NSRect?) {
        close()
        completion(rect)
    }

    private func cancel() {
        close()
        completion(nil)
    }

    private func close() {
        overlayWindow?.orderOut(nil)
        overlayWindow = nil
        selectionView = nil
    }
}

class RegionSelectionView: NSView {

    var onSelectionComplete: ((NSRect?) -> Void)?
    var onCancel: (() -> Void)?

    private var startPoint: NSPoint?
    private var currentRect: NSRect?
    private var isSelecting = false

    override var acceptsFirstResponder: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        // Fond semi-transparent
        NSColor.black.withAlphaComponent(0.4).setFill()
        dirtyRect.fill()

        // Zone de sélection
        if let rect = currentRect {
            // Effacer la zone sélectionnée (la rendre claire)
            NSColor.clear.setFill()
            rect.fill()

            // Bordure de sélection
            NSColor.white.setStroke()
            let path = NSBezierPath(rect: rect)
            path.lineWidth = 2.0
            path.stroke()

            // Afficher les dimensions
            let sizeText = "\(Int(rect.width)) x \(Int(rect.height))"
            let attributes: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 12, weight: .medium),
                .foregroundColor: NSColor.white,
                .backgroundColor: NSColor.black.withAlphaComponent(0.7)
            ]
            let textSize = sizeText.size(withAttributes: attributes)
            let textPoint = NSPoint(
                x: rect.midX - textSize.width / 2,
                y: rect.maxY + 8
            )
            sizeText.draw(at: textPoint, withAttributes: attributes)
        }

        // Instructions
        if !isSelecting {
            let instructions = "Cliquez et faites glisser pour sélectionner une zone • Échap pour annuler"
            let attributes: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 14),
                .foregroundColor: NSColor.white
            ]
            let textSize = instructions.size(withAttributes: attributes)
            let textPoint = NSPoint(
                x: bounds.midX - textSize.width / 2,
                y: bounds.midY
            )
            instructions.draw(at: textPoint, withAttributes: attributes)
        }
    }

    override func mouseDown(with event: NSEvent) {
        startPoint = convert(event.locationInWindow, from: nil)
        isSelecting = true
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        guard let start = startPoint else { return }
        let current = convert(event.locationInWindow, from: nil)

        currentRect = NSRect(
            x: min(start.x, current.x),
            y: min(start.y, current.y),
            width: abs(current.x - start.x),
            height: abs(current.y - start.y)
        )
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        guard let rect = currentRect, rect.width > 10 && rect.height > 10 else {
            onCancel?()
            return
        }
        onSelectionComplete?(rect)
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { // Escape
            onCancel?()
        }
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .crosshair)
    }
}
