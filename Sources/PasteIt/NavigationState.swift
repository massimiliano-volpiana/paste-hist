import Foundation

final class NavigationState: ObservableObject {
    static let shared = NavigationState()
    private init() {}

    @Published var selectedIndex: Int = 0
    @Published var searchText: String = ""

    func reset() {
        selectedIndex = 0
        searchText = ""
    }
}
