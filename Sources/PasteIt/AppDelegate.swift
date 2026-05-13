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
    private var settingsWindow: NSWindow?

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
        let showItem = NSMenuItem(title: "Show History", action: #selector(togglePopup), keyEquivalent: "")
        showItem.target = self
        menu.addItem(showItem)

        menu.addItem(.separator())

        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(.separator())

        let clearItem = NSMenuItem(title: "Clear All", action: #selector(clearAll), keyEquivalent: "")
        clearItem.target = self
        menu.addItem(clearItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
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

    // MARK: - Settings

    @objc private func openSettings() {
        if let win = settingsWindow, win.isVisible {
            win.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        let hosting = NSHostingController(rootView: SettingsView())
        let window = NSWindow(contentViewController: hosting)
        window.title = "PasteIt Settings"
        window.styleMask = [.titled, .closable, .fullSizeContentView]
        window.titlebarAppearsTransparent = true
        window.backgroundColor = .clear
        window.isOpaque = false
        window.hasShadow = true
        if let cv = window.contentView {
            cv.wantsLayer = true
            cv.layer?.cornerRadius = 12
            cv.layer?.masksToBounds = true
        }
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow = window
    }

    // MARK: - Actions

    @objc private func clearAll() {
        let alert = NSAlert()
        alert.messageText = "Clear all history?"
        alert.informativeText = "This action cannot be undone."
        alert.addButton(withTitle: "Clear")
        alert.addButton(withTitle: "Cancel")
        alert.alertStyle = .warning
        if alert.runModal() == .alertFirstButtonReturn {
            ClipboardStore.shared.clearAll()
        }
    }
}
