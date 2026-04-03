import SwiftUI

struct ProjectSection: View {
    let project: String
    let allocations: [AllocationEntry]
    let store: AllocationStore
    var onError: ((String) -> Void)?

    private var activeCount: Int {
        allocations.filter { store.isListening($0) }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Text(project.isEmpty ? "Unnamed" : project.uppercased())
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.secondary)

                Text("\(allocations.count)")
                    .font(.system(.caption2, design: .rounded, weight: .bold))
                    .foregroundStyle(.tertiary)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(.quaternary.opacity(0.5))
                    .clipShape(Capsule())

                Spacer()

                if allocations.count > 1 {
                    projectMenu
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)
            .padding(.bottom, 4)

            ForEach(allocations) { alloc in
                AllocationRow(
                    allocation: alloc,
                    isListening: store.isListening(alloc),
                    onError: onError
                )
            }
        }
    }

    private var projectMenu: some View {
        Menu {
            Button(role: .destructive) {
                guard !project.isEmpty else { return }
                Task {
                    do {
                        _ = try await CLIBridge.shared.releaseProject(project)
                    } catch {
                        onError?(error.localizedDescription)
                    }
                }
            } label: {
                Label("Release All", systemImage: "trash")
            }
            Button(role: .destructive) {
                guard !project.isEmpty else { return }
                Task {
                    do {
                        _ = try await CLIBridge.shared.releaseProject(project, dropDB: true)
                    } catch {
                        onError?(error.localizedDescription)
                    }
                }
            } label: {
                Label("Release All + Drop DBs", systemImage: "trash.slash")
            }
        } label: {
            Image(systemName: "ellipsis.circle")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
    }
}
