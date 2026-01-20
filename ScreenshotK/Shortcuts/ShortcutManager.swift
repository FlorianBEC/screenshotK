import AppKit
import Carbon.HIToolbox

class ShortcutManager {

    struct Shortcut {
        let keyCode: UInt16
        let modifiers: NSEvent.ModifierFlags
        let action: () -> Void
    }

    private var shortcuts: [Shortcut] = []
    private var eventMonitor: Any?

    init() {
        setupGlobalMonitor()
    }

    deinit {
        unregisterAll()
    }

    func register(keyCode: UInt16, modifiers: NSEvent.ModifierFlags, action: @escaping () -> Void) {
        let shortcut = Shortcut(keyCode: keyCode, modifiers: modifiers, action: action)
        shortcuts.append(shortcut)
    }

    func unregisterAll() {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
        shortcuts.removeAll()
    }

    private func setupGlobalMonitor() {
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleKeyEvent(event)
        }
    }

    private func handleKeyEvent(_ event: NSEvent) {
        let keyCode = event.keyCode
        let modifiers = event.modifierFlags.intersection([.command, .shift, .option, .control])

        for shortcut in shortcuts {
            if shortcut.keyCode == keyCode && shortcut.modifiers == modifiers {
                DispatchQueue.main.async {
                    shortcut.action()
                }
                break
            }
        }
    }
}
