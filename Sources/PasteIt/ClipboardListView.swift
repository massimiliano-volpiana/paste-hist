import SwiftUI
import AppKit

// MARK: - Relative time helper
private func relativeTime(from date: Date) -> String {
    let seconds = Int(Date().timeIntervalSince(date))
    if seconds < 5  { return "adesso" }
    if seconds < 60 { return "\(seconds) sec fa" }
    let minutes = seconds / 60
    if minutes < 60 { return "\(minutes) min fa" }
    let hours = minutes / 60
    if hours < 24   { return "\(hours) ore fa" }
    let days = hours / 24
    if days == 1    { return "ieri" }
    return "\(days) giorni fa"
}

// MARK: - Single row
struct ClipboardRowView: View {
    let item: ClipboardItem
    let isSelected: Bool
    let onPaste: () -> Void
    let onDelete: () -> Void

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "doc.on.clipboard")
                .font(.system(size: 14, weight: .light))
                .foregroundColor(isSelected ? .white.opacity(0.9) : .secondary)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.preview)
                    .font(.system(size: 13))
                    .foregroundColor(isSelected ? .white : .primary)
                    .lineLimit(2)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text(relativeTime(from: item.timestamp))
                    .font(.system(size: 10))
                    .foregroundColor(isSelected ? .white.opacity(0.75) : .secondary)
            }

            Spacer(minLength: 0)

            if isHovered || isSelected {
                Button(action: onDelete) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundColor(isSelected ? .white.opacity(0.8) : .secondary)
                }
                .buttonStyle(.plain)
                .transition(.opacity.combined(with: .scale))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isSelected
                      ? Color.accentColor
                      : (isHovered ? Color.primary.opacity(0.07) : Color.clear))
        )
        .contentShape(Rectangle())
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) { isHovered = hovering }
        }
        .onTapGesture { onPaste() }
    }
}

// MARK: - Main list view
struct ClipboardListView: View {
    @ObservedObject private var store = ClipboardStore.shared
    @ObservedObject private var nav   = NavigationState.shared
    @FocusState private var searchFocused: Bool

    var onPaste: (ClipboardItem) -> Void
    var onClose: () -> Void

    private var filtered: [ClipboardItem] {
        nav.searchText.isEmpty
            ? store.items
            : store.items.filter { $0.text.localizedCaseInsensitiveContains(nav.searchText) }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Search bar
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                    .font(.system(size: 13))
                TextField("Cerca…", text: $nav.searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14))
                    .focused($searchFocused)
                if !nav.searchText.isEmpty {
                    Button { nav.searchText = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color.primary.opacity(0.05))

            Divider()

            if filtered.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "clipboard")
                        .font(.system(size: 36, weight: .ultraLight))
                        .foregroundColor(.secondary)
                    Text(store.items.isEmpty ? "Nessun elemento nel clipboard" : "Nessun risultato")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }
                Spacer()
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 2) {
                            ForEach(Array(filtered.enumerated()), id: \.element.id) { index, item in
                                ClipboardRowView(
                                    item: item,
                                    isSelected: index == nav.selectedIndex,
                                    onPaste: { onPaste(item) },
                                    onDelete: {
                                        withAnimation(.spring(response: 0.25)) {
                                            store.remove(item: item)
                                            if nav.selectedIndex >= filtered.count - 1 {
                                                nav.selectedIndex = max(0, filtered.count - 2)
                                            }
                                        }
                                    }
                                )
                                .id(index)
                            }
                        }
                        .padding(.vertical, 6)
                        .padding(.horizontal, 6)
                    }
                    .onChange(of: nav.selectedIndex) { newIndex in
                        withAnimation { proxy.scrollTo(newIndex, anchor: .center) }
                    }
                }
            }

            Divider()

            // Footer
            HStack {
                Text("\(store.items.count) element\(store.items.count == 1 ? "o" : "i")")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                Spacer()
                Text("↑↓ naviga · ↵ incolla · esc chiudi")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(Color.primary.opacity(0.03))
        }
        .background(.ultraThinMaterial)
        .onAppear {
            nav.reset()
        }
        .onChange(of: nav.searchText) { _ in
            nav.selectedIndex = 0
        }
    }
}
