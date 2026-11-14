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
        let timer = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.poll()
        }
        timer.tolerance = 0.25
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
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
            if let png = pb.data(forType: .png) {
                store.add(imageData: png, isPNG: true)
                return
            }
            if let tiff = pb.data(forType: .tiff) {
                store.add(imageData: tiff, isPNG: false)
                return
            }
            if pb.availableType(from: [NSPasteboard.PasteboardType("public.image")]) != nil,
               let image = (pb.readObjects(forClasses: [NSImage.self], options: nil) as? [NSImage])?.first,
               let tiff = image.tiffRepresentation {
                store.add(imageData: tiff, isPNG: false)
                return
            }
        }

        if let text = pb.string(forType: .string),
           !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            store.add(text: text)
        }
    }
}
