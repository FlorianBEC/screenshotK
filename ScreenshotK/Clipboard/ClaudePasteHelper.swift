import AppKit

class ClaudePasteHelper {
    static let shared = ClaudePasteHelper()

    private var observer: NSObjectProtocol?
    private var isWaiting = false

    private init() {}

    func waitForTerminalAndPaste() {
        guard !isWaiting else { return }
        isWaiting = true

        // Observer les changements d'application active
        observer = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            self?.handleAppActivation(notification)
        }
    }

    private func handleAppActivation(_ notification: Notification) {
        guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              let bundleId = app.bundleIdentifier else {
            return
        }

        NSLog("ScreenshotK: App activée: \(bundleId)")

        // Liste des terminaux supportés
        let terminalBundleIds = [
            "com.apple.Terminal",
            "com.googlecode.iterm2",
            "io.alacritty",
            "com.github.wez.wezterm",
            "dev.warp.Warp-Stable",
            "com.mitchellh.ghostty",
            "net.kovidgoyal.kitty"
        ]

        if terminalBundleIds.contains(bundleId) {
            NSLog("ScreenshotK: Terminal détecté!")
            // Arrêter d'observer
            stopObserving()

            // Petit délai pour que le terminal ait le focus
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                self.simulateControlV()
            }
        }
    }

    private func stopObserving() {
        if let observer = observer {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
            self.observer = nil
        }
        isWaiting = false
    }

    func simulatePaste() {
        print("ScreenshotK: Simulation Ctrl+V via AppleScript")

        // Activer le Terminal puis envoyer Ctrl+V
        let script = """
        tell application "Terminal"
            activate
        end tell
        delay 0.3
        tell application "System Events"
            keystroke "v" using control down
        end tell
        """

        var error: NSDictionary?
        if let appleScript = NSAppleScript(source: script) {
            appleScript.executeAndReturnError(&error)
            if let error = error {
                print("ScreenshotK: Erreur AppleScript: \(error)")
            } else {
                print("ScreenshotK: Ctrl+V envoyé!")
            }
        }
    }

    private func simulateControlV() {
        simulatePaste()
    }

    deinit {
        stopObserving()
    }
}
