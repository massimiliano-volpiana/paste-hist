import Foundation
import Carbon
import ServiceManagement

final class AppSettings: ObservableObject {
    static let shared = AppSettings()

    @Published var launchAtLogin: Bool {
        didSet {
            do {
                if launchAtLogin {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                launchAtLogin = !launchAtLogin // revert on failure
            }
        }
    }

    @Published var captureImages: Bool {
        didSet { UserDefaults.standard.set(captureImages, forKey: Keys.captureImages) }
    }

    @Published var persistHistory: Bool {
        didSet {
            UserDefaults.standard.set(persistHistory, forKey: Keys.persistHistory)
            if !persistHistory {
                UserDefaults.standard.removeObject(forKey: "pasteIt.clipboardHistory")
            }
        }
    }

    @Published var maxItems: Int {
        didSet {
            UserDefaults.standard.set(maxItems, forKey: Keys.maxItems)
            ClipboardStore.shared.trimToMax()
        }
    }

    @Published var hotkeyKeyCode: UInt32 {
        didSet {
            UserDefaults.standard.set(Int(hotkeyKeyCode), forKey: Keys.hotkeyKeyCode)
            HotkeyManager.shared.reregister()
        }
    }

    @Published var hotkeyModifiers: UInt32 {
        didSet {
            UserDefaults.standard.set(Int(hotkeyModifiers), forKey: Keys.hotkeyModifiers)
            HotkeyManager.shared.reregister()
        }
    }

    private enum Keys {
        static let captureImages   = "captureImages"
        static let persistHistory  = "persistHistory"
        static let maxItems        = "maxItems"
        static let hotkeyKeyCode   = "hotkeyKeyCode"
        static let hotkeyModifiers = "hotkeyModifiers"
    }

    private init() {
        let ud = UserDefaults.standard
        launchAtLogin   = SMAppService.mainApp.status == .enabled
        captureImages   = ud.object(forKey: Keys.captureImages)   as? Bool   ?? false
        persistHistory  = ud.object(forKey: Keys.persistHistory)  as? Bool   ?? true
        maxItems        = ud.object(forKey: Keys.maxItems)         as? Int    ?? 50
        hotkeyKeyCode   = UInt32(ud.object(forKey: Keys.hotkeyKeyCode)   as? Int ?? kVK_ANSI_V)
        hotkeyModifiers = UInt32(ud.object(forKey: Keys.hotkeyModifiers) as? Int ?? (cmdKey | shiftKey))
    }

    // MARK: - Display helpers

    static func displayString(for keyCode: UInt32, modifiers: UInt32) -> String {
        var s = ""
        if modifiers & UInt32(controlKey) != 0 { s += "⌃" }
        if modifiers & UInt32(optionKey)  != 0 { s += "⌥" }
        if modifiers & UInt32(shiftKey)   != 0 { s += "⇧" }
        if modifiers & UInt32(cmdKey)     != 0 { s += "⌘" }
        s += keyName(for: keyCode)
        return s
    }

    static func keyName(for keyCode: UInt32) -> String {
        let map: [UInt32: String] = [
            0x00: "A", 0x01: "S", 0x02: "D", 0x03: "F", 0x04: "H",
            0x05: "G", 0x06: "Z", 0x07: "X", 0x08: "C", 0x09: "V",
            0x0B: "B", 0x0C: "Q", 0x0D: "W", 0x0E: "E", 0x0F: "R",
            0x10: "Y", 0x11: "T", 0x12: "1", 0x13: "2", 0x14: "3",
            0x15: "4", 0x16: "6", 0x17: "5", 0x18: "=", 0x19: "9",
            0x1A: "7", 0x1B: "-", 0x1C: "8", 0x1D: "0", 0x1E: "]",
            0x1F: "O", 0x20: "U", 0x21: "[", 0x22: "I", 0x23: "P",
            0x25: "L", 0x26: "J", 0x28: "K", 0x2D: "N", 0x2E: "M",
            0x31: "Space",
        ]
        return map[keyCode] ?? "(\(keyCode))"
    }
}
