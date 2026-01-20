import AppKit

struct CaptureItem: Identifiable, Codable {
    let id: UUID
    let date: Date
    let filename: String

    init(filename: String) {
        self.id = UUID()
        self.date = Date()
        self.filename = filename
    }
}

class HistoryManager: ObservableObject {

    @Published var captures: [CaptureItem] = []

    private let maxHistoryCount = 50
    private let historyDirectory: URL

    init() {
        // Créer le dossier d'historique
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        historyDirectory = appSupport.appendingPathComponent("ScreenshotK/History", isDirectory: true)

        try? FileManager.default.createDirectory(at: historyDirectory, withIntermediateDirectories: true)

        loadHistory()
    }

    func addCapture(_ image: NSImage) {
        let filename = "capture_\(UUID().uuidString).png"
        let fileURL = historyDirectory.appendingPathComponent(filename)

        // Sauvegarder l'image
        guard let tiffData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData),
              let pngData = bitmap.representation(using: .png, properties: [:]) else {
            return
        }

        do {
            try pngData.write(to: fileURL)

            let item = CaptureItem(filename: filename)
            captures.insert(item, at: 0)

            // Limiter l'historique
            while captures.count > maxHistoryCount {
                if let removed = captures.popLast() {
                    deleteFile(removed.filename)
                }
            }

            saveHistory()
        } catch {
            print("Erreur sauvegarde capture: \(error)")
        }
    }

    func getImage(for item: CaptureItem) -> NSImage? {
        let fileURL = historyDirectory.appendingPathComponent(item.filename)
        return NSImage(contentsOf: fileURL)
    }

    func deleteCapture(_ item: CaptureItem) {
        captures.removeAll { $0.id == item.id }
        deleteFile(item.filename)
        saveHistory()
    }

    func clearHistory() {
        for item in captures {
            deleteFile(item.filename)
        }
        captures.removeAll()
        saveHistory()
    }

    // MARK: - Private

    private func deleteFile(_ filename: String) {
        let fileURL = historyDirectory.appendingPathComponent(filename)
        try? FileManager.default.removeItem(at: fileURL)
    }

    private func loadHistory() {
        let historyFile = historyDirectory.appendingPathComponent("history.json")

        guard FileManager.default.fileExists(atPath: historyFile.path),
              let data = try? Data(contentsOf: historyFile),
              let items = try? JSONDecoder().decode([CaptureItem].self, from: data) else {
            return
        }

        // Vérifier que les fichiers existent toujours
        captures = items.filter { item in
            let fileURL = historyDirectory.appendingPathComponent(item.filename)
            return FileManager.default.fileExists(atPath: fileURL.path)
        }
    }

    private func saveHistory() {
        let historyFile = historyDirectory.appendingPathComponent("history.json")

        guard let data = try? JSONEncoder().encode(captures) else { return }
        try? data.write(to: historyFile)
    }
}
