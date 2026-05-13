import Foundation

enum ClipType: String, Codable, CaseIterable {
    case all, link, email

    var label: String {
        switch self {
        case .all:   return "All"
        case .link:  return "Links"
        case .email: return "Emails"
        }
    }
}

struct ClipboardItem: Identifiable, Codable, Equatable {
    let id: UUID
    let text: String
    let timestamp: Date
    var isPinned: Bool

    var clipType: ClipType {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.hasPrefix("http://") || t.hasPrefix("https://") { return .link }
        let emailPattern = "^[A-Za-z0-9._%+\\-]+@[A-Za-z0-9.\\-]+\\.[A-Za-z]{2,}$"
        if let re = try? NSRegularExpression(pattern: emailPattern),
           re.firstMatch(in: t, range: NSRange(t.startIndex..., in: t)) != nil { return .email }
        return .all
    }

    var preview: String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.count > 60 ? String(trimmed.prefix(60)) + "…" : trimmed
    }

    init(text: String) {
        self.id        = UUID()
        self.text      = text
        self.timestamp = Date()
        self.isPinned  = false
    }

    static func == (lhs: ClipboardItem, rhs: ClipboardItem) -> Bool {
        lhs.id == rhs.id
    }
}
