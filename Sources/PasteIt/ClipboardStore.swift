import Foundation
import AppKit

final class ClipboardStore: ObservableObject {
    static let shared = ClipboardStore()

    @Published private(set) var items: [ClipboardItem] = []

    private let defaultsKey = "pasteHist.clipboardHistory"
    private let maxImageBytes = 50_000_000
    private let persistenceQueue = DispatchQueue(label: "com.pastehist.persistence", qos: .utility)

    static let imagesDir: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("PasteHist/images")
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base
    }()

    private init() {
        load()
        removeOrphanImages()
    }

    // MARK: - Query

    func filteredItems(searchText: String, filter: ClipType) -> [ClipboardItem] {
        guard !searchText.isEmpty || filter != .all else { return items }
        return items.filter { item in
            let matchesSearch = searchText.isEmpty || (item.text ?? "").localizedCaseInsensitiveContains(searchText)
            let matchesFilter = filter == .all || item.clipType == filter
            return matchesSearch && matchesFilter
        }
    }

    // MARK: - Add

    func add(text: String) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        let firstUnpinned = items.first { !$0.isPinned }
        if firstUnpinned?.text == text { return }
        insert(ClipboardItem(text: text))
    }

    func add(imageData: Data, isPNG: Bool) {
        guard imageData.count < maxImageBytes else { return }
        persistenceQueue.async { [weak self] in
            let png = isPNG
                ? imageData
                : NSBitmapImageRep(data: imageData)?.representation(using: .png, properties: [:])
            guard let png else { return }
            let url = ClipboardStore.imagesDir.appendingPathComponent("\(UUID().uuidString).png")
            guard (try? png.write(to: url)) != nil else { return }
            DispatchQueue.main.async {
                self?.insert(ClipboardItem(imagePath: url.path))
            }
        }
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

    // images left behind when history was not persisted or the app was killed mid-write
    private func removeOrphanImages() {
        let referencedPaths = Set(items.compactMap { $0.imagePath })
        persistenceQueue.async {
            let files = (try? FileManager.default.contentsOfDirectory(
                at: ClipboardStore.imagesDir, includingPropertiesForKeys: nil)) ?? []
            for file in files where !referencedPaths.contains(file.path) {
                try? FileManager.default.removeItem(at: file)
            }
        }
    }

    // MARK: - Persistence

    private func save() {
        guard AppSettings.shared.persistHistory else { return }
        let snapshot = items
        let key = defaultsKey
        persistenceQueue.async {
            if let data = try? JSONEncoder().encode(snapshot) {
                UserDefaults.standard.set(data, forKey: key)
            }
        }
    }

    // runs on the persistence queue so a pending save cannot rewrite the history afterwards
    func deletePersistedHistory() {
        let key = defaultsKey
        persistenceQueue.async {
            UserDefaults.standard.removeObject(forKey: key)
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
