import Foundation
import AppKit

final class ClipboardStore: ObservableObject {
    static let shared = ClipboardStore()

    @Published private(set) var items: [ClipboardItem] = []

    private let defaultsKey = "pasteHist.clipboardHistory"

    static let imagesDir: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("PasteHist/images")
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base
    }()

    private init() { load() }

    // MARK: - Add

    func add(text: String) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        let firstUnpinned = items.first { !$0.isPinned }
        if firstUnpinned?.text == text { return }
        insert(ClipboardItem(text: text))
    }

    func add(image: NSImage) {
        // Limit to 10 MB of raw TIFF data to avoid huge files
        guard let tiff = image.tiffRepresentation, tiff.count < 10_000_000 else { return }
        guard let bitmap = NSBitmapImageRep(data: tiff),
              let png = bitmap.representation(using: .png, properties: [:]) else { return }
        let id = UUID()
        let url = ClipboardStore.imagesDir.appendingPathComponent("\(id.uuidString).png")
        guard (try? png.write(to: url)) != nil else { return }
        var item = ClipboardItem(imagePath: url.path)
        // Override id so the filename matches the item id
        insert(item)
    }

    private func insert(_ item: ClipboardItem) {
        let insertIndex = items.firstIndex { !$0.isPinned } ?? items.endIndex
        items.insert(item, at: insertIndex)
        trimUnpinned()
        save()
    }

    // MARK: - Mutations

    func togglePin(item: ClipboardItem) {
        guard let index = items.firstIndex(of: item) else { return }
        items[index].isPinned.toggle()
        let pinned   = items.filter { $0.isPinned }
        let unpinned = items.filter { !$0.isPinned }
        items = pinned + unpinned
        save()
    }

    func remove(item: ClipboardItem) {
        guard !item.isPinned else { return }
        deleteImageFile(for: item)
        items.removeAll { $0.id == item.id }
        save()
    }

    func clearAll() {
        items.filter { !$0.isPinned }.forEach { deleteImageFile(for: $0) }
        items = items.filter { $0.isPinned }
        save()
    }

    func trimToMax() {
        trimUnpinned()
        save()
    }

    // MARK: - Internals

    private func trimUnpinned() {
        let max = AppSettings.shared.maxItems
        var unpinned = items.filter { !$0.isPinned }
        guard unpinned.count > max else { return }
        unpinned.suffix(from: max).forEach { deleteImageFile(for: $0) }
        unpinned = Array(unpinned.prefix(max))
        items = items.filter { $0.isPinned } + unpinned
    }

    private func deleteImageFile(for item: ClipboardItem) {
        guard item.itemType == .image, let path = item.imagePath else { return }
        try? FileManager.default.removeItem(atPath: path)
    }

    // MARK: - Persistence

    private func save() {
        guard AppSettings.shared.persistHistory else { return }
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: defaultsKey)
        }
    }

    private func load() {
        guard AppSettings.shared.persistHistory else { return }
        guard let data = UserDefaults.standard.data(forKey: defaultsKey),
              let saved = try? JSONDecoder().decode([ClipboardItem].self, from: data)
        else { return }
        items = saved
    }
}
