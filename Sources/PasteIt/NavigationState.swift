import Foundation

final class NavigationState: ObservableObject {
    static let shared = NavigationState()
    private init() {}

    @Published var selectedIndex: Int = 0
    @Published var searchText: String = ""
    @Published var activeFilter: ClipType = .all
    @Published var isSearchFocused: Bool = false
    @Published var showSettings: Bool = false

    func reset() {
        selectedIndex = 0
        searchText = ""
        activeFilter = .all
        showSettings = false
    }
}
