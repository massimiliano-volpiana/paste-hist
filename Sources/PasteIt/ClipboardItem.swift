import Foundation

enum ItemType: String, Codable {
    case text, image
}

enum ClipType: String, Codable, CaseIterable {
    case all, link, email, image

    var label: String {
        switch self {
        case .all:   return "All"
        case .link:  return "Links"
        case .email: return "Emails"
        case .image: return "Images"
        }
    }
}

struct ClipboardItem: Identifiable, Codable, Equatable {
    let id: UUID
    let timestamp: Date
    var isPinned: Bool
    let itemType: ItemType
    let text: String?
    let imagePath: String?
    let clipType: ClipType

    // MARK: - Codable (backward-compatible with old text-only items)

    enum CodingKeys: String, CodingKey {
        case id, timestamp, isPinned, itemType, text, imagePath
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id        = try c.decode(UUID.self,   forKey: .id)
        timestamp = try c.decode(Date.self,   forKey: .timestamp)
        isPinned  = try c.decode(Bool.self,   forKey: .isPinned)
        itemType  = try c.decodeIfPresent(ItemType.self, forKey: .itemType) ?? .text
        text      = try c.decodeIfPresent(String.self,   forKey: .text)
        imagePath = try c.decodeIfPresent(String.self,   forKey: .imagePath)
        clipType  = Self.classify(itemType: itemType, text: text)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id,        forKey: .id)
        try c.encode(timestamp, forKey: .timestamp)
        try c.encode(isPinned,  forKey: .isPinned)
        try c.encode(itemType,  forKey: .itemType)
        try c.encodeIfPresent(text,      forKey: .text)
        try c.encodeIfPresent(imagePath, forKey: .imagePath)
    }

    // MARK: - Initialisers

    init(text: String) {
        id        = UUID()
        timestamp = Date()
        isPinned  = false
        itemType  = .text
        self.text = text
        imagePath = nil
        clipType  = Self.classify(itemType: .text, text: text)
    }

    init(imagePath: String) {
        id            = UUID()
        timestamp     = Date()
        isPinned      = false
        itemType      = .image
        text          = nil
        self.imagePath = imagePath
        clipType      = .image
    }

    // MARK: - Helpers

    var preview: String {
        switch itemType {
        case .text:
            let t = (text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            return t.count > 60 ? String(t.prefix(60)) + "…" : t
        case .image:
            return "Image"
        }
    }

    private static let emailRegex = try! NSRegularExpression(
        pattern: "^[A-Za-z0-9._%+\\-]+@[A-Za-z0-9.\\-]+\\.[A-Za-z]{2,}$")

    private static func classify(itemType: ItemType, text: String?) -> ClipType {
        guard itemType == .text, let t = text?.trimmingCharacters(in: .whitespacesAndNewlines) else {
            return .image
        }
        if t.hasPrefix("http://") || t.hasPrefix("https://") { return .link }
        if emailRegex.firstMatch(in: t, range: NSRange(t.startIndex..., in: t)) != nil { return .email }
        return .all
    }

    static func == (lhs: ClipboardItem, rhs: ClipboardItem) -> Bool {
        lhs.id == rhs.id
    }
}
