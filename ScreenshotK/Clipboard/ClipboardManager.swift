import AppKit

class ClipboardManager {

    static let shared = ClipboardManager()

    private let pasteboard = NSPasteboard.general

    private init() {}

    func copyImage(_ image: NSImage) {
        pasteboard.clearContents()
        pasteboard.writeObjects([image])
    }

    func copyImageAsPNG(_ image: NSImage) {
        guard let tiffData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData),
              let pngData = bitmap.representation(using: .png, properties: [:]) else {
            return
        }

        pasteboard.clearContents()
        pasteboard.setData(pngData, forType: .png)
    }

    func hasImage() -> Bool {
        return pasteboard.canReadObject(forClasses: [NSImage.self], options: nil)
    }

    func getImage() -> NSImage? {
        guard let objects = pasteboard.readObjects(forClasses: [NSImage.self], options: nil),
              let image = objects.first as? NSImage else {
            return nil
        }
        return image
    }
}
