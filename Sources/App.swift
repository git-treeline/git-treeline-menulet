import SwiftUI

@main
struct GitTreelineMenulet: App {
    @State private var store = AllocationStore()

    var body: some Scene {
        MenuBarExtra {
            PopoverContent(store: store)
                .frame(width: 320)
        } label: {
            MenuBarLabel(store: store)
        }
        .menuBarExtraStyle(.window)
    }
}

struct MenuBarLabel: View {
    let store: AllocationStore

    var body: some View {
        let up = store.activeCount
        let total = store.totalCount

        if total == 0 {
            Label("gtl", systemImage: "arrow.triangle.branch")
        } else {
            Label("\(up)/\(total)", systemImage: "arrow.triangle.branch")
        }
    }
}
