import AppKit
import SwiftUI

private class PasteItPanel: NSPanel {
    override var acceptsFirstResponder: Bool { true }
    override var canBecomeKey: Bool { true }
}

final class PopupWindowController: NSWindowController {
    private var globalMouseMonitor: Any?
    private var localMouseMonitor: Any?
    private var keyMonitor: Any?
    private var previousApp: NSRunningApplication?

    // MARK: - Factory

    private static let sizeKey   = "pasteHist.popupSize"
    private static let defaultW: CGFloat = 420
    private static let defaultH: CGFloat = 500
    private static let minSize  = NSSize(width: 320, height: 300)
    private static let maxSize  = NSSize(width: 680, height: 900)

    static func makePanel() -> PopupWindowController {
        let saved  = UserDefaults.standard.string(forKey: sizeKey)
                       .map { NSSizeFromString($0) } ?? NSSize(width: defaultW, height: defaultH)
        let w = max(minSize.width,  min(maxSize.width,  saved.width))
        let h = max(minSize.height, min(maxSize.height, saved.height))

        let panel = PasteItPanel(
            contentRect: NSRect(x: 0, y: 0, width: w, height: h),
            styleMask: [.nonactivatingPanel, .titled, .fullSizeContentView, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isMovableByWindowBackground = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isFloatingPanel = true
        panel.becomesKeyOnlyIfNeeded = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isOpaque = false
        panel.minSize = minSize
        panel.maxSize = maxSize

        return PopupWindowController(window: panel)
    }

    func configure() {
        guard let panel = window else { return }
        // Save size to UserDefaults whenever the user resizes
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(windowDidResize(_:)),
            name: NSWindow.didResizeNotification,
            object: panel
        )
        let rootView = ClipboardListView(
            onPaste: { [weak self] item in self?.pasteItem(item) },
            onClose: { [weak self] in self?.hide() }
        )
        let hosting = NSHostingView(rootView: rootView)
        hosting.translatesAutoresizingMaskIntoConstraints = false

        let container = NSView()
        container.wantsLayer = true
        container.layer?.cornerRadius = 14
        container.layer?.masksToBounds = true

        panel.contentView = container
        container.addSubview(hosting)
        NSLayoutConstraint.activate([
            hosting.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            hosting.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            hosting.topAnchor.constraint(equalTo: container.topAnchor),
            hosting.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
    }

    // MARK: - Show / Hide

    func show() {
        guard let panel = window else { return }
        previousApp = NSWorkspace.shared.frontmostApplication
        NavigationState.shared.reset()
        centerNearCursor()

        panel.alphaValue = 0
        // Activate our app so local key monitors receive keyboard events
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)

        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.18
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
        }
        setupMonitors()
    }

    func hide() {
        let target = previousApp
        previousApp = nil
        teardownMonitors()

        guard let panel = window else { return }
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.14
            ctx.timingFunction = CAMediaTimingFunction(name: .easeIn)
            panel.animator().alphaValue = 0
        }, completionHandler: {
            panel.orderOut(nil)
            // Always restore focus to the app that was active before the popup
            target?.activate(options: .activateIgnoringOtherApps)
        })
    }

    func toggle() {
        guard let panel = window else { return }
        if panel.isVisible { hide() } else { show() }
    }

    var isVisible: Bool { window?.isVisible ?? false }

    @objc private func windowDidResize(_ note: Notification) {
        guard let size = window?.frame.size else { return }
        UserDefaults.standard.set(NSStringFromSize(size), forKey: Self.sizeKey)
    }

    // MARK: - Paste

    func pasteItem(_ item: ClipboardItem) {
        PasteLog.log("=== pasteItem called ===")
        PasteLog.log("Text: \((item.text ?? "").prefix(40))")
        PasteLog.log("AXIsProcessTrusted: \(AXIsProcessTrusted())")

        let pb = NSPasteboard.general
        pb.clearContents()
        switch item.itemType {
        case .text:
            pb.setString(item.text ?? "", forType: .string)
        case .image:
            if let path = item.imagePath, let image = NSImage(contentsOfFile: path) {
                pb.writeObjects([image])
            }
        }
        ClipboardMonitor.shared.syncAfterWrite()
        PasteLog.log("Clipboard set. changeCount=\(pb.changeCount)")

        let targetPID  = previousApp?.processIdentifier
        let targetName = previousApp?.localizedName ?? "nil"
        let target     = previousApp
        previousApp    = nil
        teardownMonitors()
        window?.orderOut(nil)
        PasteLog.log("Target app: \(targetName) pid=\(targetPID.map(String.init) ?? "nil")")

        target?.activate(options: .activateIgnoringOtherApps)
        PasteLog.log("activate() called")

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            PasteLog.log("Firing simulateCmdV after delay")
            self.simulateCmdV(toPID: targetPID)
        }
    }

    private func simulateCmdV(toPID pid: pid_t?) {
        PasteLog.log("simulateCmdV — pid=\(pid.map(String.init) ?? "nil")")
        guard let source = CGEventSource(stateID: .hidSystemState) else {
            PasteLog.log("ERROR: CGEventSource returned nil")
            return
        }
        let vKey: CGKeyCode = 9
        guard let dn = CGEvent(keyboardEventSource: source, virtualKey: vKey, keyDown: true),
              let up = CGEvent(keyboardEventSource: source, virtualKey: vKey, keyDown: false)
        else {
            PasteLog.log("ERROR: CGEvent creation failed")
            return
        }
        dn.flags = .maskCommand
        up.flags = .maskCommand

        if let pid {
            PasteLog.log("Posting Cmd+V via postToPid(\(pid))")
            dn.postToPid(pid)
            up.postToPid(pid)
            PasteLog.log("postToPid done")
        } else {
            PasteLog.log("Posting Cmd+V via cgSessionEventTap (no pid)")
            dn.post(tap: .cgSessionEventTap)
            up.post(tap: .cgSessionEventTap)
        }
    }

    // MARK: - Key handling

    private func handleKey(_ event: NSEvent) -> NSEvent? {
        let nav = NavigationState.shared
        let items = ClipboardStore.shared.items
        let filtered: [ClipboardItem] = nav.searchText.isEmpty
            ? items
            : items.filter { ($0.text ?? "").localizedCaseInsensitiveContains(nav.searchText) }

        switch event.keyCode {
        case 125: // arrow down
            if nav.selectedIndex < filtered.count - 1 { nav.selectedIndex += 1 }
            return nil
        case 126: // arrow up
            if nav.selectedIndex > 0 { nav.selectedIndex -= 1 }
            return nil
        case 36: // return
            if !filtered.isEmpty, nav.selectedIndex < filtered.count {
                pasteItem(filtered[nav.selectedIndex])
            }
            return nil
        case 51: // ⌫ — ⌘⌫ deletes clip, ⌘⇧⌫ clears all, plain ⌫ passes through to search
            if event.modifierFlags.contains(.command) && event.modifierFlags.contains(.shift) {
                ClipboardStore.shared.clearAll()
                nav.selectedIndex = 0
                return nil
            }
            if event.modifierFlags.contains(.command) {
                if !filtered.isEmpty, nav.selectedIndex < filtered.count {
                    let item = filtered[nav.selectedIndex]
                    if !item.isPinned {
                        ClipboardStore.shared.remove(item: item)
                        nav.selectedIndex = min(nav.selectedIndex, max(0, filtered.count - 2))
                    }
                }
                return nil
            }
            return event
        case 53: // escape
            hide()
            return nil
        default:
            return event
        }
    }

    // MARK: - Monitors

    private func setupMonitors() {
        teardownMonitors()

        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] _ in self?.hide() }

        localMouseMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] event in
            guard let self, let panel = self.window else { return event }
            if let loc = panel.contentView?.convert(event.locationInWindow, from: nil),
               panel.contentView?.bounds.contains(loc) == true { return event }
            self.hide()
            return event
        }

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, self.isVisible else { return event }
            return self.handleKey(event)
        }
    }

    private func teardownMonitors() {
        if let m = globalMouseMonitor { NSEvent.removeMonitor(m); globalMouseMonitor = nil }
        if let m = localMouseMonitor  { NSEvent.removeMonitor(m); localMouseMonitor  = nil }
        if let m = keyMonitor         { NSEvent.removeMonitor(m); keyMonitor         = nil }
    }

    // MARK: - Positioning

    private func centerNearCursor() {
        guard let panel = window else { return }
        let mouse = NSEvent.mouseLocation
        let size = panel.frame.size
        let margin: CGFloat = 12
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main!
        let visible = screen.visibleFrame

        var x = mouse.x - size.width / 2
        var y = mouse.y + margin
        if y + size.height > visible.maxY - margin { y = mouse.y - size.height - margin }
        x = max(visible.minX + margin, min(x, visible.maxX - size.width - margin))
        y = max(visible.minY + margin, min(y, visible.maxY - size.height - margin))
        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }
}
