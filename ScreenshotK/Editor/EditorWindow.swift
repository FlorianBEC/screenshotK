import AppKit

class EditorWindow: NSObject, NSWindowDelegate {

    private var window: NSWindow?
    private var canvas: AnnotationCanvas?
    private var toolbar: AnnotationToolbar?
    private let originalImage: NSImage
    private let historyManager: HistoryManager

    init(image: NSImage, historyManager: HistoryManager) {
        self.originalImage = image
        self.historyManager = historyManager
        super.init()
    }

    func show() {
        let imageSize = originalImage.size
        let screenFrame = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1200, height: 800)

        // Calculer la taille de la fenêtre (max 80% de l'écran)
        let maxWidth = screenFrame.width * 0.8
        let maxHeight = screenFrame.height * 0.8
        let toolbarHeight: CGFloat = 60

        var windowWidth = imageSize.width
        var windowHeight = imageSize.height + toolbarHeight

        if windowWidth > maxWidth {
            let scale = maxWidth / windowWidth
            windowWidth = maxWidth
            windowHeight = imageSize.height * scale + toolbarHeight
        }

        if windowHeight > maxHeight {
            let scale = (maxHeight - toolbarHeight) / (windowHeight - toolbarHeight)
            windowHeight = maxHeight
            windowWidth = windowWidth * scale
        }

        // Centrer la fenêtre
        let windowX = screenFrame.midX - windowWidth / 2
        let windowY = screenFrame.midY - windowHeight / 2

        let windowFrame = NSRect(x: windowX, y: windowY, width: windowWidth, height: windowHeight)

        // Créer la fenêtre
        let window = NSWindow(
            contentRect: windowFrame,
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )

        window.title = "ScreenshotK - Éditeur"
        window.delegate = self
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 400, height: 300)

        // Créer la vue principale
        let contentView = NSView(frame: NSRect(x: 0, y: 0, width: windowWidth, height: windowHeight))

        // Toolbar en haut
        let toolbar = AnnotationToolbar(frame: NSRect(x: 10, y: windowHeight - toolbarHeight - 10, width: windowWidth - 20, height: 50))
        toolbar.delegate = self
        toolbar.autoresizingMask = [.width, .minYMargin]
        contentView.addSubview(toolbar)
        self.toolbar = toolbar

        // Canvas
        let canvasFrame = NSRect(x: 0, y: 0, width: windowWidth, height: windowHeight - toolbarHeight)
        let scrollView = NSScrollView(frame: canvasFrame)
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = true
        scrollView.autoresizingMask = [.width, .height]
        scrollView.borderType = .noBorder
        scrollView.backgroundColor = NSColor.windowBackgroundColor

        let canvas = AnnotationCanvas(frame: NSRect(origin: .zero, size: imageSize))
        canvas.backgroundImage = originalImage
        canvas.delegate = self
        self.canvas = canvas

        scrollView.documentView = canvas
        contentView.addSubview(scrollView)

        window.contentView = contentView
        window.makeKeyAndOrderFront(nil)

        self.window = window

        NSApp.activate(ignoringOtherApps: true)
    }

    private func copyToClipboard() {
        guard let image = canvas?.renderToImage() else { return }

        // Copier dans le presse-papier
        ClipboardManager.shared.copyImage(image)

        // Sauvegarder dans l'historique
        historyManager.addCapture(image)

        // Feedback visuel
        showCopyFeedback()
    }

    private func showCopyFeedback() {
        guard let window = window else { return }

        let feedbackView = NSTextField(labelWithString: "✓ Copié dans le presse-papier")
        feedbackView.font = NSFont.systemFont(ofSize: 14, weight: .medium)
        feedbackView.textColor = .white
        feedbackView.backgroundColor = NSColor.systemGreen.withAlphaComponent(0.9)
        feedbackView.drawsBackground = true
        feedbackView.alignment = .center
        feedbackView.wantsLayer = true
        feedbackView.layer?.cornerRadius = 8

        let size = feedbackView.intrinsicContentSize
        feedbackView.frame = NSRect(
            x: (window.frame.width - size.width - 40) / 2,
            y: window.frame.height - 100,
            width: size.width + 40,
            height: size.height + 16
        )

        window.contentView?.addSubview(feedbackView)

        // Animation de disparition
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 0.3
                feedbackView.animator().alphaValue = 0
            }, completionHandler: {
                feedbackView.removeFromSuperview()
            })
        }
    }

    // MARK: - NSWindowDelegate

    func windowWillClose(_ notification: Notification) {
        window = nil
        canvas = nil
        toolbar = nil
    }
}

// MARK: - AnnotationCanvasDelegate

extension EditorWindow: AnnotationCanvasDelegate {
    func canvasDidUpdate() {
        // Peut être utilisé pour mettre à jour l'UI si nécessaire
    }
}

// MARK: - AnnotationToolbarDelegate

extension EditorWindow: AnnotationToolbarDelegate {
    func toolbarDidSelectTool(_ tool: DrawingTool) {
        canvas?.currentTool = tool
    }

    func toolbarDidSelectColor(_ color: NSColor) {
        canvas?.currentColor = color
    }

    func toolbarDidSelectStrokeWidth(_ width: CGFloat) {
        canvas?.currentStrokeWidth = width
    }

    func toolbarDidRequestCopy() {
        copyToClipboard()
    }

    func toolbarDidRequestCopyToClaude() {
        copyToClipboard()

        // Fermer la fenêtre
        window?.close()

        // Délai court puis activation automatique du Terminal
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            ClaudePasteHelper.shared.simulatePaste()
        }
    }

    func toolbarDidRequestClear() {
        canvas?.clearAllAnnotations()
    }

    func toolbarDidRequestClose() {
        window?.close()
    }
}
