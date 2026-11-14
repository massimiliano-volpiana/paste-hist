import SwiftUI
import AppKit

// MARK: - Relative time helper
private func relativeTime(from date: Date) -> String {
    let seconds = Int(Date().timeIntervalSince(date))
    if seconds < 5  { return "just now" }
    if seconds < 60 { return "\(seconds)s ago" }
    let minutes = seconds / 60
    if minutes < 60 { return "\(minutes)m ago" }
    let hours = minutes / 60
    if hours < 24   { return "\(hours)h ago" }
    let days = hours / 24
    if days == 1    { return "yesterday" }
    return "\(days) days ago"
}

// MARK: - Help popover
private struct HelpView: View {
    @ObservedObject private var settings = AppSettings.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("How it works")
                .font(.system(size: 13, weight: .semibold))

            Group {
                HelpRow(icon: "keyboard",
                        text: "Open with \(AppSettings.displayString(for: settings.hotkeyKeyCode, modifiers: settings.hotkeyModifiers)) from anywhere")
                HelpRow(icon: "arrow.up.arrow.down", text: "↑↓ navigate · ↵ paste into previous app")
                HelpRow(icon: "pin", text: "Pin items to keep them forever at the top")
                HelpRow(icon: "trash", text: "⌘⌫ delete item · ⌘⇧⌫ clear all unpinned")
                HelpRow(icon: "internaldrive",
                        text: settings.persistHistory
                            ? "History saved on disk — survives restarts and shutdowns"
                            : "History not saved — cleared on restart")
                HelpRow(icon: "number",
                        text: "Up to \(settings.maxItems) items kept; oldest removed automatically")
                HelpRow(icon: "arrow.up.left.and.arrow.down.right",
                        text: "Drag the window edges to resize — size is remembered")
            }
        }
        .padding(14)
        .frame(width: 300)
    }
}

private struct HelpRow: View {
    let icon: String
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .frame(width: 16)
            Text(text)
                .font(.system(size: 12))
                .foregroundColor(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Filter chip
private struct FilterChip: View {
    let label: String
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 11, weight: isActive ? .semibold : .regular))
                .foregroundColor(isActive ? .white : .primary.opacity(0.7))
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(isActive ? Color.accentColor : Color.primary.opacity(0.08))
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Image preview
private struct ImagePreview: View {
    let path: String?
    @State private var image: NSImage? = nil

    var body: some View {
        Group {
            if let img = image {
                let size = img.size
                let maxW: CGFloat = 400
                let maxH: CGFloat = 300
                let scale = min(maxW / size.width, maxH / size.height, 1)
                Image(nsImage: img)
                    .resizable()
                    .scaledToFit()
                    .frame(width: size.width * scale, height: size.height * scale)
            } else {
                ProgressView().frame(width: 80, height: 60)
            }
        }
        .padding(8)
        .task {
            guard let path else { return }
            image = await ThumbnailCache.preview(for: path)
        }
    }
}

// MARK: - Single row
struct ClipboardRowView: View {
    let item: ClipboardItem
    let isSelected: Bool
    let onPaste: () -> Void
    let onDelete: () -> Void
    let onTogglePin: () -> Void

    @State private var isHovered = false
    @State private var thumbnail: NSImage? = nil
    @State private var showPreview = false

    private var displayedThumbnail: NSImage? {
        thumbnail ?? item.imagePath.flatMap(ThumbnailCache.cachedThumbnail(for:))
    }

    var body: some View {
        HStack(spacing: 10) {
            // Pin button
            Button(action: onTogglePin) {
                Image(systemName: item.isPinned ? "pin.fill" : "pin")
                    .font(.system(size: 13, weight: .light))
                    .foregroundColor(item.isPinned
                        ? (isSelected ? .white : .accentColor)
                        : (isSelected ? .white.opacity(0.5) : Color.primary.opacity(0.2)))
            }
            .buttonStyle(.plain)
            .help(item.isPinned ? "Unpin" : "Pin")
            .frame(width: 20)

            if item.itemType == .image {
                // Thumbnail
                Group {
                    if let img = displayedThumbnail {
                        Image(nsImage: img)
                            .resizable()
                            .scaledToFill()
                    } else {
                        Color.primary.opacity(0.08)
                    }
                }
                .frame(width: 48, height: 34)
                .clipShape(RoundedRectangle(cornerRadius: 4))
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(Color.white.opacity(0.15), lineWidth: 0.5)
                )
                .onTapGesture { showPreview.toggle() }
                .popover(isPresented: $showPreview, arrowEdge: .trailing) {
                    ImagePreview(path: item.imagePath)
                }
                .task(id: item.id) {
                    guard displayedThumbnail == nil, let path = item.imagePath else { return }
                    thumbnail = await ThumbnailCache.thumbnail(for: path)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Image")
                        .font(.system(size: 13))
                        .foregroundColor(isSelected ? .white : .primary)
                    Text(relativeTime(from: item.timestamp))
                        .font(.system(size: 10))
                        .foregroundColor(isSelected ? .white.opacity(0.75) : .secondary)
                }
            } else {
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
            }

            Spacer(minLength: 0)

            // Delete button on the right — hidden for pinned items
            if (isHovered || isSelected) && !item.isPinned {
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
    @State private var showHelp = false

    var onPaste: (ClipboardItem) -> Void
    var onClose: () -> Void

    private var filtered: [ClipboardItem] {
        store.filteredItems(searchText: nav.searchText, filter: nav.activeFilter)
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                listContent
                    .frame(width: geo.size.width, height: geo.size.height)
                    .offset(x: nav.showSettings ? -geo.size.width : 0)

                settingsContent
                    .frame(width: geo.size.width, height: geo.size.height)
                    .offset(x: nav.showSettings ? 0 : geo.size.width)
            }
            .animation(.spring(response: 0.3, dampingFraction: 0.85), value: nav.showSettings)
            .clipped()
        }
        .background(.regularMaterial)
        .onAppear { nav.reset() }
        .onChange(of: nav.searchText)   { _ in nav.selectedIndex = 0 }
        .onChange(of: searchFocused)    { focused in nav.isSearchFocused = focused }
        .onChange(of: nav.activeFilter) { _ in nav.selectedIndex = 0 }
    }

    // MARK: - List

    private var listContent: some View {
        let filtered = self.filtered
        return VStack(spacing: 0) {
            // Search bar
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                    .font(.system(size: 13))
                TextField("Search…", text: $nav.searchText)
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

            // Filter chips
            HStack(spacing: 6) {
                ForEach(ClipType.allCases, id: \.self) { type in
                    FilterChip(label: type.label, isActive: nav.activeFilter == type) {
                        nav.activeFilter = type
                        nav.selectedIndex = 0
                    }
                }
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)

            Divider()

            if filtered.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "clipboard")
                        .font(.system(size: 36, weight: .ultraLight))
                        .foregroundColor(.secondary)
                    Text(store.items.isEmpty ? "Nothing copied yet" : "No results")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }
                Spacer()
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 2) {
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
                                    },
                                    onTogglePin: {
                                        withAnimation(.spring(response: 0.25)) {
                                            store.togglePin(item: item)
                                        }
                                    }
                                )
                                .id(item.id)
                            }
                        }
                        .padding(.vertical, 6)
                        .padding(.horizontal, 6)
                    }
                    .onChange(of: nav.selectedIndex) { newIndex in
                        guard filtered.indices.contains(newIndex) else { return }
                        withAnimation { proxy.scrollTo(filtered[newIndex].id, anchor: .center) }
                    }
                }
            }

            Divider()

            // Footer
            HStack {
                Text("\(store.items.count) \(store.items.count == 1 ? "item" : "items")")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                Spacer()
                Text("↑↓ navigate · ↵ paste · ⌘⌫ delete · ⌘⇧⌫ clear all · esc close")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
                Button {
                    showHelp.toggle()
                } label: {
                    Image(systemName: "questionmark.circle")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .popover(isPresented: $showHelp, arrowEdge: .top) {
                    HelpView()
                }

                Button {
                    withAnimation { nav.showSettings = true }
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(Color.primary.opacity(0.03))
        }
    }

    // MARK: - Settings

    private var settingsContent: some View {
        VStack(spacing: 0) {
            // Header with back button
            HStack {
                Button {
                    withAnimation { nav.showSettings = false }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 12, weight: .semibold))
                        Text("Back")
                            .font(.system(size: 13))
                    }
                    .foregroundColor(.accentColor)
                }
                .buttonStyle(.plain)
                Spacer()
                Text("Settings")
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
                // invisible spacer to center title
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left").opacity(0)
                    Text("Back").opacity(0)
                }
                .font(.system(size: 13))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color.primary.opacity(0.05))

            Divider()

            ScrollView {
                SettingsView()
                    .frame(maxWidth: .infinity)
            }
        }
    }
}
