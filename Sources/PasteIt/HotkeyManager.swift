import Carbon
import Foundation
import AppKit

// MARK: - Carbon key codes
private let kVK_ANSI_V: Int = 0x09

// MARK: - Global C-style callback required by Carbon
private func hotKeyHandler(
    nextHandler: EventHandlerCallRef?,
    theEvent: EventRef?,
    userData: UnsafeMutableRawPointer?
) -> OSStatus {
    NotificationCenter.default.post(name: .showPasteIt, object: nil)
    return noErr
}

final class HotkeyManager {
    static let shared = HotkeyManager()

    private var eventHandlerRef: EventHandlerRef?
    private var hotKeyRef: EventHotKeyRef?

    private init() {}

    func register() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        InstallEventHandler(
            GetApplicationEventTarget(),
            hotKeyHandler,
            1,
            &eventType,
            nil,
            &eventHandlerRef
        )

        let s = AppSettings.shared
        var hotKeyID = EventHotKeyID(signature: OSType(0x5049_5431), id: 1)
        RegisterEventHotKey(
            s.hotkeyKeyCode,
            s.hotkeyModifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
    }

    func reregister() {
        unregister()
        register()
    }

    func unregister() {
        if let ref = hotKeyRef {
            UnregisterEventHotKey(ref)
            hotKeyRef = nil
        }
        if let ref = eventHandlerRef {
            RemoveEventHandler(ref)
            eventHandlerRef = nil
        }
    }
}

extension Notification.Name {
    static let showPasteIt = Notification.Name("showPasteIt")
}
