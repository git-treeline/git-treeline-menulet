import SwiftUI

struct PopoverContent: View {
    @Bindable var store: AllocationStore
    @State private var actionError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider()

            if store.liveAllocations.isEmpty && store.staleCount == 0 {
                emptyState
            } else {
                allocationList
            }

            Divider()
            footer
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center) {
            Text("Treeline")
                .font(.system(.headline, design: .rounded))

            Spacer()

            HStack(spacing: 6) {
                if store.routerRunning {
                    statusPill(
                        "Router",
                        color: .teal,
                        icon: store.routerHTTPS ? "lock.fill" : "network"
                    )
                }

                if store.totalCount > 0 {
                    statusPill(
                        "\(store.activeCount)",
                        color: .green,
                        icon: "arrow.up"
                    )
                    if store.totalCount - store.activeCount > 0 {
                        statusPill(
                            "\(store.totalCount - store.activeCount)",
                            color: .orange,
                            icon: "arrow.down"
                        )
                    }
                }
                if store.staleCount > 0 {
                    statusPill(
                        "\(store.staleCount)",
                        color: .red.opacity(0.7),
                        icon: "exclamationmark.triangle"
                    )
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    private func statusPill(_ count: String, color: Color, icon: String) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 8, weight: .bold))
            Text(count)
                .font(.system(.caption2, design: .rounded, weight: .bold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(color.opacity(0.1))
        .clipShape(Capsule())
    }

    // MARK: - Empty

    private var emptyState: some View {
        VStack(spacing: 6) {
            Image(systemName: "arrow.triangle.branch")
                .font(.title2)
                .foregroundStyle(.quaternary)
            Text("No active allocations")
                .font(.callout)
                .foregroundStyle(.secondary)
            Text("Run gtl setup in a worktree")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
    }

    // MARK: - List

    private var allocationList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(store.groupedByProject, id: \.0) { project, entries in
                    ProjectSection(
                        project: project,
                        allocations: entries,
                        store: store,
                        onError: { self.showError($0) },
                        onComplete: { store.refreshAll() }
                    )
                }

                if store.staleCount > 0 {
                    staleSection
                }
            }
            .padding(.vertical, 2)
        }
        .frame(maxHeight: 380)
    }

    // MARK: - Stale

    private var staleSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle")
                    .font(.caption2)
                    .foregroundStyle(.orange)
                Text("STALE")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.orange)

                Spacer()

                Button {
                    runAction {
                        let result = try await CLIBridge.shared.pruneStale()
                        store.refreshAll()
                        return result
                    }
                } label: {
                    Text("Prune")
                        .font(.caption2)
                        .fontWeight(.medium)
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.orange)
            }
            .padding(.horizontal, 12)
            .padding(.top, 10)
            .padding(.bottom, 4)

            ForEach(store.staleAllocations) { alloc in
                HStack(spacing: 0) {
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(Color.red.opacity(0.4))
                        .frame(width: 3, height: 20)
                        .padding(.trailing, 8)

                    Text(alloc.displayName)
                        .font(.callout)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)

                    Spacer()

                    Text(alloc.portLabel)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.quaternary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 3)
            }
        }
    }

    // MARK: - Footer

    private var footer: some View {
        VStack(spacing: 0) {
            if let error = actionError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .lineLimit(2)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                Divider()
            }

            HStack(spacing: 4) {
                Button {
                    runAction {
                        let result = try await CLIBridge.shared.pruneStale()
                        store.refreshAll()
                        return result
                    }
                } label: {
                    Image(systemName: "leaf.arrow.triangle.circlepath")
                        .font(.caption)
                }
                .buttonStyle(.borderless)
                .help("Prune stale worktrees")

                Button {
                    store.refreshAll()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.caption)
                }
                .buttonStyle(.borderless)
                .help("Refresh all")

                Spacer()

                if let updated = store.lastUpdated {
                    Text(updated, style: .relative)
                        .font(.caption2)
                        .foregroundStyle(.quaternary)
                }

                Button {
                    NSApplication.shared.terminate(nil)
                } label: {
                    Image(systemName: "xmark.circle")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.borderless)
                .help("Quit Treeline")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
    }

    // MARK: - Actions

    private func runAction(_ action: @escaping () async throws -> String) {
        actionError = nil
        Task {
            do {
                _ = try await action()
            } catch {
                showError(error.localizedDescription)
            }
        }
    }

    private func showError(_ message: String) {
        actionError = message
        Task {
            try? await Task.sleep(for: .seconds(5))
            await MainActor.run {
                if actionError == message { actionError = nil }
            }
        }
    }
}
