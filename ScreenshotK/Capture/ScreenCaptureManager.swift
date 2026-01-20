import AppKit
import ScreenCaptureKit

@MainActor
class ScreenCaptureManager {

    private let historyManager: HistoryManager
    private var regionSelector: RegionSelector?
    private var windowPicker: WindowPicker?
    private var activeEditor: EditorWindow?

    init(historyManager: HistoryManager) {
        self.historyManager = historyManager
    }

    // MARK: - Capture Region

    func captureRegion() async {
        regionSelector = RegionSelector { [weak self] rect in
            guard let self = self, let rect = rect else { return }
            Task {
                await self.performRegionCapture(rect: rect)
            }
        }
        regionSelector?.show()
    }

    private func performRegionCapture(rect: NSRect) async {
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            guard let display = content.displays.first else { return }

            let filter = SCContentFilter(display: display, excludingWindows: [])
            let config = SCStreamConfiguration()
            config.width = Int(display.width)
            config.height = Int(display.height)
            config.pixelFormat = kCVPixelFormatType_32BGRA

            let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)

            // Recadrer l'image selon la sélection
            let screenHeight = CGFloat(display.height)
            let flippedRect = NSRect(
                x: rect.origin.x,
                y: screenHeight - rect.origin.y - rect.height,
                width: rect.width,
                height: rect.height
            )

            if let croppedImage = cropImage(image, to: flippedRect) {
                let nsImage = NSImage(cgImage: croppedImage, size: NSSize(width: croppedImage.width, height: croppedImage.height))
                openEditor(with: nsImage)
            }
        } catch {
            print("Erreur capture région: \(error)")
        }
    }

    // MARK: - Capture Window

    func captureWindow() async {
        windowPicker = WindowPicker { [weak self] window in
            guard let self = self, let window = window else { return }
            Task {
                await self.performWindowCapture(window: window)
            }
        }
        windowPicker?.show()
    }

    private func performWindowCapture(window: SCWindow) async {
        do {
            guard try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true).displays.first != nil else { return }

            let filter = SCContentFilter(desktopIndependentWindow: window)
            let config = SCStreamConfiguration()
            config.width = Int(window.frame.width * 2) // Retina
            config.height = Int(window.frame.height * 2)
            config.pixelFormat = kCVPixelFormatType_32BGRA
            config.captureResolution = .best

            let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
            let nsImage = NSImage(cgImage: image, size: NSSize(width: image.width / 2, height: image.height / 2))
            openEditor(with: nsImage)
        } catch {
            print("Erreur capture fenêtre: \(error)")
        }
    }

    // MARK: - Capture Full Screen

    func captureFullScreen() async {
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            guard let display = content.displays.first else { return }

            let filter = SCContentFilter(display: display, excludingWindows: [])
            let config = SCStreamConfiguration()
            config.width = Int(display.width * 2)
            config.height = Int(display.height * 2)
            config.pixelFormat = kCVPixelFormatType_32BGRA
            config.captureResolution = .best

            let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
            let nsImage = NSImage(cgImage: image, size: NSSize(width: image.width / 2, height: image.height / 2))
            openEditor(with: nsImage)
        } catch {
            print("Erreur capture écran: \(error)")
        }
    }

    // MARK: - Helpers

    private func cropImage(_ image: CGImage, to rect: NSRect) -> CGImage? {
        let cgRect = CGRect(
            x: rect.origin.x * 2,
            y: rect.origin.y * 2,
            width: rect.width * 2,
            height: rect.height * 2
        )
        return image.cropping(to: cgRect)
    }

    private func openEditor(with image: NSImage) {
        let editor = EditorWindow(image: image, historyManager: historyManager)
        self.activeEditor = editor
        editor.show()
    }
}
