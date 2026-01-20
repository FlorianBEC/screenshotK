import AppKit
import ScreenCaptureKit

class WindowPicker: NSObject {

    private var overlayWindow: NSWindow?
    private var pickerView: WindowPickerView?
    private let completion: (SCWindow?) -> Void

    init(completion: @escaping (SCWindow?) -> Void) {
        self.completion = completion
        super.init()
    }

    func show() {
        Task { @MainActor in
            await loadWindowsAndShow()
        }
    }

    @MainActor
    private func loadWindowsAndShow() async {
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: true)
            let windows = content.windows.filter { window in
                guard let app = window.owningApplication else { return false }
                return app.bundleIdentifier != Bundle.main.bundleIdentifier &&
                       window.frame.width > 100 && window.frame.height > 100
            }

            guard let screen = NSScreen.main else { return }

            let window = NSWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )

            window.level = .screenSaver
            window.isOpaque = false
            window.backgroundColor = NSColor.black.withAlphaComponent(0.5)
            window.ignoresMouseEvents = false
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

            let pickerView = WindowPickerView(frame: screen.frame, windows: windows)
            pickerView.onWindowSelected = { [weak self] scWindow in
                self?.handleSelection(scWindow)
            }
            pickerView.onCancel = { [weak self] in
                self?.cancel()
            }

            window.contentView = pickerView
            window.makeKeyAndOrderFront(nil)

            self.overlayWindow = window
            self.pickerView = pickerView

            NSApp.activate(ignoringOtherApps: true)
        } catch {
            print("Erreur chargement fenêtres: \(error)")
            completion(nil)
        }
    }

    private func handleSelection(_ window: SCWindow?) {
        close()
        completion(window)
    }

    private func cancel() {
        close()
        completion(nil)
    }

    private func close() {
        overlayWindow?.orderOut(nil)
        overlayWindow = nil
        pickerView = nil
    }
}

class WindowPickerView: NSView {

    var onWindowSelected: ((SCWindow?) -> Void)?
    var onCancel: (() -> Void)?

    private let windows: [SCWindow]
    private var hoveredWindowIndex: Int?

    init(frame: NSRect, windows: [SCWindow]) {
        self.windows = windows
        super.init(frame: frame)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var acceptsFirstResponder: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        // Fond semi-transparent
        NSColor.black.withAlphaComponent(0.5).setFill()
        dirtyRect.fill()

        // Dessiner les contours des fenêtres
        for (index, window) in windows.enumerated() {
            let frame = convertToViewCoordinates(window.frame)

            if index == hoveredWindowIndex {
                // Fenêtre survolée
                NSColor.systemBlue.withAlphaComponent(0.3).setFill()
                frame.fill()

                NSColor.systemBlue.setStroke()
                let path = NSBezierPath(rect: frame)
                path.lineWidth = 3.0
                path.stroke()

                // Nom de l'application
                if let appName = window.owningApplication?.applicationName {
                    let attributes: [NSAttributedString.Key: Any] = [
                        .font: NSFont.systemFont(ofSize: 14, weight: .bold),
                        .foregroundColor: NSColor.white,
                        .backgroundColor: NSColor.systemBlue
                    ]
                    let textPoint = NSPoint(x: frame.minX + 8, y: frame.maxY - 24)
                    appName.draw(at: textPoint, withAttributes: attributes)
                }
            } else {
                // Fenêtre normale
                NSColor.white.withAlphaComponent(0.2).setStroke()
                let path = NSBezierPath(rect: frame)
                path.lineWidth = 1.0
                path.stroke()
            }
        }

        // Instructions
        let instructions = "Cliquez sur une fenêtre pour la capturer • Échap pour annuler"
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 14),
            .foregroundColor: NSColor.white
        ]
        let textSize = instructions.size(withAttributes: attributes)
        let textPoint = NSPoint(
            x: bounds.midX - textSize.width / 2,
            y: 50
        )
        instructions.draw(at: textPoint, withAttributes: attributes)
    }

    private func convertToViewCoordinates(_ rect: CGRect) -> NSRect {
        guard let screen = NSScreen.main else { return rect }
        return NSRect(
            x: rect.origin.x,
            y: screen.frame.height - rect.origin.y - rect.height,
            width: rect.width,
            height: rect.height
        )
    }

    override func mouseMoved(with event: NSEvent) {
        let location = convert(event.locationInWindow, from: nil)
        hoveredWindowIndex = nil

        for (index, window) in windows.enumerated() {
            let frame = convertToViewCoordinates(window.frame)
            if frame.contains(location) {
                hoveredWindowIndex = index
                break
            }
        }
        needsDisplay = true
    }

    override func mouseDown(with event: NSEvent) {
        let location = convert(event.locationInWindow, from: nil)

        for window in windows {
            let frame = convertToViewCoordinates(window.frame)
            if frame.contains(location) {
                onWindowSelected?(window)
                return
            }
        }
        onCancel?()
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { // Escape
            onCancel?()
        }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach { removeTrackingArea($0) }
        addTrackingArea(NSTrackingArea(
            rect: bounds,
            options: [.mouseMoved, .activeAlways],
            owner: self,
            userInfo: nil
        ))
    }
}
