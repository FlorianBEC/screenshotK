import AppKit
import Carbon.HIToolbox

protocol SettingsPanelDelegate: AnyObject {
    func settingsDidChange()
}

class SettingsPanel: NSWindowController {

    weak var delegate: SettingsPanelDelegate?

    private var regionField: ShortcutField!
    private var windowField: ShortcutField!
    private var fullscreenField: ShortcutField!
    private var historyField: ShortcutField!

    init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "Préférences - ScreenshotK"
        window.center()

        super.init(window: window)
        setupUI()
        loadCurrentShortcuts()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupUI() {
        guard let window = window else { return }

        let contentView = NSView(frame: window.contentView!.bounds)
        contentView.wantsLayer = true

        let titleLabel = NSTextField(labelWithString: "Raccourcis clavier")
        titleLabel.font = NSFont.systemFont(ofSize: 16, weight: .semibold)
        titleLabel.frame = NSRect(x: 20, y: 250, width: 200, height: 24)
        contentView.addSubview(titleLabel)

        let subtitleLabel = NSTextField(labelWithString: "Cliquez sur un champ et appuyez sur la nouvelle combinaison")
        subtitleLabel.font = NSFont.systemFont(ofSize: 11)
        subtitleLabel.textColor = .secondaryLabelColor
        subtitleLabel.frame = NSRect(x: 20, y: 228, width: 360, height: 16)
        contentView.addSubview(subtitleLabel)

        // Raccourcis
        var y: CGFloat = 185

        regionField = createShortcutRow(label: "Capture région:", y: y, in: contentView)
        y -= 40

        windowField = createShortcutRow(label: "Capture fenêtre:", y: y, in: contentView)
        y -= 40

        fullscreenField = createShortcutRow(label: "Capture écran:", y: y, in: contentView)
        y -= 40

        historyField = createShortcutRow(label: "Historique:", y: y, in: contentView)

        // Boutons
        let resetBtn = NSButton(title: "Réinitialiser", target: self, action: #selector(resetDefaults))
        resetBtn.bezelStyle = .rounded
        resetBtn.frame = NSRect(x: 20, y: 20, width: 100, height: 32)
        contentView.addSubview(resetBtn)

        let saveBtn = NSButton(title: "Enregistrer", target: self, action: #selector(saveSettings))
        saveBtn.bezelStyle = .rounded
        saveBtn.keyEquivalent = "\r"
        saveBtn.frame = NSRect(x: 280, y: 20, width: 100, height: 32)
        contentView.addSubview(saveBtn)

        window.contentView = contentView
    }

    private func createShortcutRow(label: String, y: CGFloat, in view: NSView) -> ShortcutField {
        let labelView = NSTextField(labelWithString: label)
        labelView.font = NSFont.systemFont(ofSize: 13)
        labelView.frame = NSRect(x: 20, y: y, width: 140, height: 24)
        view.addSubview(labelView)

        let field = ShortcutField(frame: NSRect(x: 170, y: y, width: 150, height: 28))
        view.addSubview(field)

        return field
    }

    private func loadCurrentShortcuts() {
        let settings = SettingsManager.shared
        regionField.shortcut = settings.regionShortcut
        windowField.shortcut = settings.windowShortcut
        fullscreenField.shortcut = settings.fullscreenShortcut
        historyField.shortcut = settings.historyShortcut
    }

    @objc private func resetDefaults() {
        SettingsManager.shared.resetToDefaults()
        loadCurrentShortcuts()
    }

    @objc private func saveSettings() {
        let settings = SettingsManager.shared
        settings.regionShortcut = regionField.shortcut
        settings.windowShortcut = windowField.shortcut
        settings.fullscreenShortcut = fullscreenField.shortcut
        settings.historyShortcut = historyField.shortcut

        delegate?.settingsDidChange()
        window?.close()
    }
}

// MARK: - ShortcutField

class ShortcutField: NSView {

    var shortcut: ShortcutConfig = ShortcutConfig(keyCode: 0, modifiers: 0) {
        didSet { updateDisplay() }
    }

    private var label: NSTextField!
    private var isRecording = false

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupUI()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }

    private func setupUI() {
        wantsLayer = true
        layer?.backgroundColor = NSColor.controlBackgroundColor.cgColor
        layer?.borderColor = NSColor.separatorColor.cgColor
        layer?.borderWidth = 1
        layer?.cornerRadius = 6

        label = NSTextField(labelWithString: "")
        label.font = NSFont.monospacedSystemFont(ofSize: 13, weight: .medium)
        label.alignment = .center
        label.frame = bounds.insetBy(dx: 8, dy: 4)
        label.autoresizingMask = [.width, .height]
        addSubview(label)

        let clickGesture = NSClickGestureRecognizer(target: self, action: #selector(startRecording))
        addGestureRecognizer(clickGesture)
    }

    private func updateDisplay() {
        if isRecording {
            label.stringValue = "Appuyez sur une touche..."
            label.textColor = .systemBlue
        } else {
            label.stringValue = shortcut.displayString
            label.textColor = .labelColor
        }
    }

    @objc private func startRecording() {
        isRecording = true
        layer?.borderColor = NSColor.systemBlue.cgColor
        layer?.borderWidth = 2
        updateDisplay()
        window?.makeFirstResponder(self)
    }

    private func stopRecording() {
        isRecording = false
        layer?.borderColor = NSColor.separatorColor.cgColor
        layer?.borderWidth = 1
        updateDisplay()
    }

    override var acceptsFirstResponder: Bool { true }

    override func keyDown(with event: NSEvent) {
        guard isRecording else {
            super.keyDown(with: event)
            return
        }

        // Ignorer les touches de modification seules
        let modifierOnlyKeys: [UInt16] = [54, 55, 56, 57, 58, 59, 60, 61, 62, 63]
        if modifierOnlyKeys.contains(event.keyCode) {
            return
        }

        // Créer le nouveau raccourci
        let modifiers = event.modifierFlags.intersection([.control, .option, .shift, .command])

        // Nécessite au moins un modificateur
        guard !modifiers.isEmpty else {
            NSSound.beep()
            return
        }

        shortcut = ShortcutConfig(keyCode: event.keyCode, modifiers: modifiers.rawValue)
        stopRecording()
    }

    override func resignFirstResponder() -> Bool {
        stopRecording()
        return super.resignFirstResponder()
    }
}
