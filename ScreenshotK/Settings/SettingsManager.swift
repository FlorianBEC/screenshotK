import AppKit
import Carbon.HIToolbox

struct ShortcutConfig: Codable, Equatable {
    var keyCode: UInt16
    var modifiers: UInt // NSEvent.ModifierFlags.rawValue

    var modifierFlags: NSEvent.ModifierFlags {
        NSEvent.ModifierFlags(rawValue: modifiers)
    }

    var displayString: String {
        var parts: [String] = []
        let flags = modifierFlags
        if flags.contains(.control) { parts.append("⌃") }
        if flags.contains(.option) { parts.append("⌥") }
        if flags.contains(.shift) { parts.append("⇧") }
        if flags.contains(.command) { parts.append("⌘") }
        parts.append(keyCodeToString(keyCode))
        return parts.joined()
    }

    private func keyCodeToString(_ code: UInt16) -> String {
        let keyMap: [UInt16: String] = [
            0x00: "A", 0x01: "S", 0x02: "D", 0x03: "F", 0x04: "H",
            0x05: "G", 0x06: "Z", 0x07: "X", 0x08: "C", 0x09: "V",
            0x0B: "B", 0x0C: "Q", 0x0D: "W", 0x0E: "E", 0x0F: "R",
            0x10: "Y", 0x11: "T", 0x12: "1", 0x13: "2", 0x14: "3",
            0x15: "4", 0x16: "6", 0x17: "5", 0x18: "=", 0x19: "9",
            0x1A: "7", 0x1B: "-", 0x1C: "8", 0x1D: "0", 0x1F: "O",
            0x20: "U", 0x22: "I", 0x23: "P", 0x25: "L", 0x26: "J",
            0x28: "K", 0x2D: "N", 0x2E: "M",
            0x31: "Space", 0x24: "↩", 0x30: "Tab", 0x33: "⌫", 0x35: "Esc"
        ]
        return keyMap[code] ?? "?"
    }

    static func == (lhs: ShortcutConfig, rhs: ShortcutConfig) -> Bool {
        lhs.keyCode == rhs.keyCode && lhs.modifiers == rhs.modifiers
    }
}

class SettingsManager {
    static let shared = SettingsManager()

    private let defaults = UserDefaults.standard

    private let regionKey = "shortcut_region"
    private let windowKey = "shortcut_window"
    private let fullscreenKey = "shortcut_fullscreen"
    private let historyKey = "shortcut_history"

    var regionShortcut: ShortcutConfig {
        get { loadShortcut(key: regionKey) ?? defaultRegionShortcut }
        set { saveShortcut(newValue, key: regionKey) }
    }

    var windowShortcut: ShortcutConfig {
        get { loadShortcut(key: windowKey) ?? defaultWindowShortcut }
        set { saveShortcut(newValue, key: windowKey) }
    }

    var fullscreenShortcut: ShortcutConfig {
        get { loadShortcut(key: fullscreenKey) ?? defaultFullscreenShortcut }
        set { saveShortcut(newValue, key: fullscreenKey) }
    }

    var historyShortcut: ShortcutConfig {
        get { loadShortcut(key: historyKey) ?? defaultHistoryShortcut }
        set { saveShortcut(newValue, key: historyKey) }
    }

    // Valeurs par défaut: ⌃⌥3, ⌃⌥4, ⌃⌥5, ⌃⌥H
    let defaultRegionShortcut = ShortcutConfig(keyCode: UInt16(kVK_ANSI_3), modifiers: NSEvent.ModifierFlags([.control, .option]).rawValue)
    let defaultWindowShortcut = ShortcutConfig(keyCode: UInt16(kVK_ANSI_4), modifiers: NSEvent.ModifierFlags([.control, .option]).rawValue)
    let defaultFullscreenShortcut = ShortcutConfig(keyCode: UInt16(kVK_ANSI_5), modifiers: NSEvent.ModifierFlags([.control, .option]).rawValue)
    let defaultHistoryShortcut = ShortcutConfig(keyCode: UInt16(kVK_ANSI_H), modifiers: NSEvent.ModifierFlags([.control, .option]).rawValue)

    private func loadShortcut(key: String) -> ShortcutConfig? {
        guard let data = defaults.data(forKey: key),
              let config = try? JSONDecoder().decode(ShortcutConfig.self, from: data) else {
            return nil
        }
        return config
    }

    private func saveShortcut(_ config: ShortcutConfig, key: String) {
        if let data = try? JSONEncoder().encode(config) {
            defaults.set(data, forKey: key)
        }
    }

    func resetToDefaults() {
        defaults.removeObject(forKey: regionKey)
        defaults.removeObject(forKey: windowKey)
        defaults.removeObject(forKey: fullscreenKey)
        defaults.removeObject(forKey: historyKey)
    }
}
