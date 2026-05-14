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
    }

    init(imagePath: String) {
        id            = UUID()
        timestamp     = Date()
        isPinned      = false
        itemType      = .image
        text          = nil
        self.imagePath = imagePath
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

    var clipType: ClipType {
        guard itemType == .text, let t = text?.trimmingCharacters(in: .whitespacesAndNewlines) else {
            return .image
        }
        if t.hasPrefix("http://") || t.hasPrefix("https://") { return .link }
        let emailPattern = "^[A-Za-z0-9._%+\\-]+@[A-Za-z0-9.\\-]+\\.[A-Za-z]{2,}$"
        if let re = try? NSRegularExpression(pattern: emailPattern),
           re.firstMatch(in: t, range: NSRange(t.startIndex..., in: t)) != nil { return .email }
        return .all
    }

    static func == (lhs: ClipboardItem, rhs: ClipboardItem) -> Bool {
        lhs.id == rhs.id
    }
}
