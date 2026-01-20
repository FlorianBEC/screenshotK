import AppKit
import Carbon.HIToolbox

class AppDelegate: NSObject, NSApplicationDelegate, SettingsPanelDelegate {

    private var statusItem: NSStatusItem!
    private var screenCaptureManager: ScreenCaptureManager!
    private var historyManager: HistoryManager!
    private var historyPanel: HistoryPanel?
    private var settingsPanel: SettingsPanel?
    private var eventMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Configurer l'app comme agent (pas d'icône dans le dock)
        NSApp.setActivationPolicy(.accessory)

        // Initialiser les managers
        historyManager = HistoryManager()
        screenCaptureManager = ScreenCaptureManager(historyManager: historyManager)

        // Créer l'icône dans la barre de menu
        setupMenuBar()

        // Configurer les raccourcis globaux
        setupGlobalShortcuts()
    }

    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "camera.viewfinder", accessibilityDescription: "ScreenshotK")
        }

        updateMenu()
    }

    private func updateMenu() {
        let menu = NSMenu()
        let settings = SettingsManager.shared

        menu.addItem(NSMenuItem(title: "Capture région  [\(settings.regionShortcut.displayString)]", action: #selector(captureRegionAction), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Capture fenêtre  [\(settings.windowShortcut.displayString)]", action: #selector(captureWindowAction), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Capture écran  [\(settings.fullscreenShortcut.displayString)]", action: #selector(captureFullScreenAction), keyEquivalent: ""))

        menu.addItem(NSMenuItem.separator())

        menu.addItem(NSMenuItem(title: "Historique  [\(settings.historyShortcut.displayString)]", action: #selector(showHistoryAction), keyEquivalent: ""))

        menu.addItem(NSMenuItem.separator())

        menu.addItem(NSMenuItem(title: "Préférences...", action: #selector(showSettingsAction), keyEquivalent: ","))

        menu.addItem(NSMenuItem.separator())

        menu.addItem(NSMenuItem(title: "Quitter", action: #selector(quitApp), keyEquivalent: "q"))

        statusItem.menu = menu
    }

    // MARK: - Global Shortcuts

    private func setupGlobalShortcuts() {
        // Supprimer l'ancien monitor
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
        }

        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleGlobalKeyEvent(event)
        }
    }

    private func handleGlobalKeyEvent(_ event: NSEvent) {
        let keyCode = event.keyCode
        let modifiers = event.modifierFlags.intersection([.control, .option, .shift, .command])
        let settings = SettingsManager.shared

        let currentShortcut = ShortcutConfig(keyCode: keyCode, modifiers: modifiers.rawValue)

        if currentShortcut == settings.regionShortcut {
            captureRegionAction()
        } else if currentShortcut == settings.windowShortcut {
            captureWindowAction()
        } else if currentShortcut == settings.fullscreenShortcut {
            captureFullScreenAction()
        } else if currentShortcut == settings.historyShortcut {
            showHistoryAction()
        }
    }

    // MARK: - SettingsPanelDelegate

    func settingsDidChange() {
        setupGlobalShortcuts()
        updateMenu()
    }

    // MARK: - Menu Actions

    @objc private func captureRegionAction() {
        Task { @MainActor in
            await screenCaptureManager.captureRegion()
        }
    }

    @objc private func captureWindowAction() {
        Task { @MainActor in
            await screenCaptureManager.captureWindow()
        }
    }

    @objc private func captureFullScreenAction() {
        Task { @MainActor in
            await screenCaptureManager.captureFullScreen()
        }
    }

    @objc private func showHistoryAction() {
        if historyPanel == nil {
            historyPanel = HistoryPanel(historyManager: historyManager)
        }
        historyPanel?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func showSettingsAction() {
        if settingsPanel == nil {
            settingsPanel = SettingsPanel()
            settingsPanel?.delegate = self
        }
        settingsPanel?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}
