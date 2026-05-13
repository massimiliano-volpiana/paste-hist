import Foundation
import Combine

final class ClipboardStore: ObservableObject {
    static let shared = ClipboardStore()

    @Published private(set) var items: [ClipboardItem] = []

    private let defaultsKey = "pasteIt.clipboardHistory"

    private init() { load() }

    func add(text: String) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        // Ignore if identical to the most recent unpinned item
        let firstUnpinned = items.first { !$0.isPinned }
        if firstUnpinned?.text == text { return }

        let item = ClipboardItem(text: text)
        // Insert after pinned items so pins always stay on top
        let insertIndex = items.firstIndex { !$0.isPinned } ?? items.endIndex
        items.insert(item, at: insertIndex)

        // Trim only unpinned items to respect the max limit
        let max = AppSettings.shared.maxItems
        var unpinned = items.filter { !$0.isPinned }
        if unpinned.count > max {
            unpinned = Array(unpinned.prefix(max))
            items = items.filter { $0.isPinned } + unpinned
        }
        save()
    }

    func togglePin(item: ClipboardItem) {
        guard let index = items.firstIndex(of: item) else { return }
        items[index].isPinned.toggle()
        // Re-sort: pinned on top, unpinned below sorted by original order
        let pinned   = items.filter { $0.isPinned }
        let unpinned = items.filter { !$0.isPinned }
        items = pinned + unpinned
        save()
    }

    func remove(item: ClipboardItem) {
        guard !item.isPinned else { return }
        items.removeAll { $0.id == item.id }
        save()
    }

    func clearAll() {
        // Keep pinned items
        items = items.filter { $0.isPinned }
        save()
    }

    func trimToMax() {
        let max = AppSettings.shared.maxItems
        var unpinned = items.filter { !$0.isPinned }
        guard unpinned.count > max else { return }
        unpinned = Array(unpinned.prefix(max))
        items = items.filter { $0.isPinned } + unpinned
        save()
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
