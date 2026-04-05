import SwiftUI

@main
struct GitTreelineMenulet: App {
    @State private var store = AllocationStore()

    var body: some Scene {
        MenuBarExtra {
            PopoverContent(store: store)
        } label: {
            MenuBarLabel(store: store)
        }
        .menuBarExtraStyle(.window)
    }
}

struct MenuBarLabel: View {
    let store: AllocationStore

    private var dotColor: Color? {
        if store.staleCount > 0 { return .red }
        if store.totalCount == 0 { return nil }
        if store.activeCount == store.totalCount { return .green }
        return .orange
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Image(systemName: "arrow.triangle.branch")
            if let color = dotColor {
                Circle()
                    .fill(color)
                    .frame(width: 5, height: 5)
                    .offset(x: 1, y: 1)
            }
        }
    }
}
