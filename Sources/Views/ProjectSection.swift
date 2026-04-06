import SwiftUI

struct ProjectSection: View {
    let project: String
    let allocations: [AllocationEntry]
    let store: AllocationStore
    var selectedIndex: Int?
    var sectionOffset: Int = 0
    var onError: ((String) -> Void)?
    var onComplete: (() -> Void)?

    @State private var isExpanded: Bool

    init(project: String, allocations: [AllocationEntry], store: AllocationStore, selectedIndex: Int? = nil, sectionOffset: Int = 0, onError: ((String) -> Void)? = nil, onComplete: (() -> Void)? = nil) {
        self.project = project
        self.allocations = allocations
        self.store = store
        self.selectedIndex = selectedIndex
        self.sectionOffset = sectionOffset
        self.onError = onError
        self.onComplete = onComplete
        _isExpanded = State(initialValue: !Self.isCollapsed(project))
    }

    private var listeningCount: Int {
        allocations.filter { store.isListening($0) }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(.tertiary)
                    .rotationEffect(.degrees(isExpanded ? 90 : 0))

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

                if !isExpanded {
                    healthDots
                }

                Spacer()

                if allocations.count > 1 {
                    projectMenu
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 10)
            .padding(.bottom, 4)
            .contentShape(Rectangle())
            .onTapGesture { toggle() }

            if isExpanded {
                ForEach(Array(allocations.enumerated()), id: \.element.id) { localIdx, alloc in
                    let globalIdx = sectionOffset + localIdx
                    AllocationRow(
                        allocation: alloc,
                        isListening: store.isListening(alloc),
                        serverState: store.supervisorState(for: alloc),
                        routerURL: store.routerURL(for: alloc),
                        tunnelURL: store.tunnelURL(for: alloc),
                        bestURL: store.bestURL(for: alloc),
                        linkEdges: store.linkEdges(for: alloc),
                        isSelected: selectedIndex == globalIdx,
                        onError: onError,
                        onComplete: onComplete
                    )
                }
            }
        }
        .animation(.easeInOut(duration: 0.15), value: isExpanded)
    }

    /// Small colored dots summarizing allocation health when collapsed.
    private var healthDots: some View {
        HStack(spacing: 3) {
            ForEach(allocations) { alloc in
                Circle()
                    .fill(store.isListening(alloc) ? Color.green : Color.orange)
                    .frame(width: 5, height: 5)
            }
        }
        .transition(.opacity)
    }

    private func toggle() {
        withAnimation(.easeInOut(duration: 0.15)) {
            isExpanded.toggle()
        }
        Self.setCollapsed(project, !isExpanded)
    }

    // MARK: - Persistence

    private static let storageKey = "collapsedProjects"

    private static func collapsedSet() -> Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: storageKey) ?? [])
    }

    private static func isCollapsed(_ project: String) -> Bool {
        collapsedSet().contains(project)
    }

    private static func setCollapsed(_ project: String, _ collapsed: Bool) {
        var set = collapsedSet()
        if collapsed { set.insert(project) } else { set.remove(project) }
        UserDefaults.standard.set(Array(set), forKey: storageKey)
    }

    // MARK: - Project Menu

    private var projectMenu: some View {
        Menu {
            Button(role: .destructive) {
                guard !project.isEmpty else { return }
                Task {
                    do {
                        _ = try await CLIBridge.shared.releaseProject(project)
                        onComplete?()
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
                        onComplete?()
                    } catch {
                        onError?(error.localizedDescription)
                    }
                }
            } label: {
                Label("Release All + Drop DBs", systemImage: "trash.slash")
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
    }
}
