import Foundation
import Combine

final class ClipboardStore: ObservableObject {
    static let shared = ClipboardStore()

    @Published private(set) var items: [ClipboardItem] = []

    private let maxItems = 50
    private let defaultsKey = "pasteIt.clipboardHistory"

    private init() {
        load()
    }

    func add(text: String) {
        // Ignore empty strings
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        // Ignore consecutive duplicates
        if let first = items.first, first.text == text { return }

        let item = ClipboardItem(text: text)
        items.insert(item, at: 0)
        if items.count > maxItems {
            items = Array(items.prefix(maxItems))
        }
        save()
    }

    func remove(item: ClipboardItem) {
        items.removeAll { $0.id == item.id }
        save()
    }

    func clearAll() {
        items.removeAll()
        save()
    }

    // MARK: - Persistence

    private func save() {
        do {
            let data = try JSONEncoder().encode(items)
            UserDefaults.standard.set(data, forKey: defaultsKey)
        } catch {
            print("ClipboardStore: failed to save — \(error)")
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: defaultsKey) else { return }
        do {
            items = try JSONDecoder().decode([ClipboardItem].self, from: data)
        } catch {
            print("ClipboardStore: failed to load — \(error)")
            items = []
        }
    }
}
