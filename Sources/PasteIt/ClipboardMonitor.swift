import AppKit
import Foundation

final class ClipboardMonitor {
    static let shared = ClipboardMonitor()

    private var timer: Timer?
    private var lastChangeCount: Int = -1
    private let store: ClipboardStore

    init(store: ClipboardStore = .shared) {
        self.store = store
    }

    func start() {
        lastChangeCount = NSPasteboard.general.changeCount
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.poll()
        }
        RunLoop.main.add(timer!, forMode: .common)
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    // Call this immediately after writing to NSPasteboard programmatically.
    // Syncs the monitor's baseline so it doesn't treat the app's own write as a user copy.
    func syncAfterWrite() {
        lastChangeCount = NSPasteboard.general.changeCount
    }

    private func poll() {
        let pb = NSPasteboard.general
        guard pb.changeCount != lastChangeCount else { return }
        lastChangeCount = pb.changeCount

        // Images take priority over text (screenshots have both)
        if AppSettings.shared.captureImages {
            let imageTypes: [NSPasteboard.PasteboardType] = [.tiff, .png,
                NSPasteboard.PasteboardType("public.image")]
            if pb.availableType(from: imageTypes) != nil,
               let images = pb.readObjects(forClasses: [NSImage.self], options: nil) as? [NSImage],
               let image = images.first {
                store.add(image: image)
                return
            }
        }

        if let text = pb.string(forType: .string),
           !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            store.add(text: text)
        }
    }
}
