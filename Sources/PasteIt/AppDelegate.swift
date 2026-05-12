import AppKit
import SwiftUI
import Carbon
import ApplicationServices

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusItem: NSStatusItem?
    private var popupController: PopupWindowController?
    private let clipboardMonitor = ClipboardMonitor.shared
    private var hotkeyObserver: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        PasteLog.clear()
        PasteLog.log("=== PasteIt launched ===")

        let trusted = AXIsProcessTrustedWithOptions(
            [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        )
        PasteLog.log("AXIsProcessTrusted at launch: \(trusted)")

        setupStatusItem()
        setupPopup()
        setupHotkey()
        clipboardMonitor.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        clipboardMonitor.stop()
        HotkeyManager.shared.unregister()
        if let obs = hotkeyObserver { NotificationCenter.default.removeObserver(obs) }
    }

    // MARK: - Status bar

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "clipboard", accessibilityDescription: "PasteIt")
            button.action = #selector(statusItemClicked)
            button.target = self
        }
        buildMenu()
    }

    private func buildMenu() {
        let menu = NSMenu()

        // No key equivalent here — the hotkey is handled by Carbon globally
        let showItem = NSMenuItem(title: "Mostra Storico", action: #selector(togglePopup), keyEquivalent: "")
        showItem.target = self
        menu.addItem(showItem)

        menu.addItem(.separator())

        let clearItem = NSMenuItem(title: "Cancella tutto", action: #selector(clearAll), keyEquivalent: "")
        clearItem.target = self
        menu.addItem(clearItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Esci", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quitItem)

        statusItem?.menu = menu
    }

    // MARK: - Popup

    private func setupPopup() {
        popupController = PopupWindowController.makePanel()
        popupController?.configure()
    }

    @objc private func statusItemClicked() { popupController?.toggle() }
    @objc func togglePopup() { popupController?.toggle() }

    // MARK: - Hotkey

    private func setupHotkey() {
        hotkeyObserver = NotificationCenter.default.addObserver(
            forName: .showPasteIt,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.popupController?.toggle()
        }
        HotkeyManager.shared.register()
    }

    // MARK: - Actions

    @objc private func clearAll() {
        let alert = NSAlert()
        alert.messageText = "Cancella tutto lo storico?"
        alert.informativeText = "Questa azione non può essere annullata."
        alert.addButton(withTitle: "Cancella")
        alert.addButton(withTitle: "Annulla")
        alert.alertStyle = .warning
        if alert.runModal() == .alertFirstButtonReturn {
            ClipboardStore.shared.clearAll()
        }
    }
}
