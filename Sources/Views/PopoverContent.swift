import SwiftUI

struct PopoverContent: View {
    @Bindable var store: AllocationStore
    @State private var actionMessage: ActionMessage?
    @State private var selectedIndex: Int?

    private var flatAllocations: [AllocationEntry] {
        store.groupedByProject.flatMap(\.1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider()

            if store.liveAllocations.isEmpty && store.staleCount == 0 {
                emptyState
            } else {
                allocationList
            }

            if let msg = actionMessage {
                Divider()
                actionBanner(msg)
            }

            Divider()
            footer
        }
        .frame(width: 360)
        .onKeyPress(.downArrow) { moveSelection(by: 1); return .handled }
        .onKeyPress(.upArrow) { moveSelection(by: -1); return .handled }
        .onKeyPress(.return) {
            guard let idx = selectedIndex, idx < flatAllocations.count else { return .ignored }
            let alloc = flatAllocations[idx]
            if let worktree = alloc.worktree { EditorConfig.shared.open(path: worktree) }
            return .handled
        }
        .onKeyPress(characters: CharacterSet(charactersIn: "c")) { press in
            guard press.modifiers.contains(.command) else { return .ignored }
            guard let idx = selectedIndex, idx < flatAllocations.count else { return .ignored }
            let alloc = flatAllocations[idx]
            if let url = store.bestURL(for: alloc) {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(url, forType: .string)
                showMessage("Copied URL", isError: false)
            }
            return .handled
        }
        .onKeyPress(.escape) { selectedIndex = nil; return .handled }
    }

    private func moveSelection(by delta: Int) {
        let count = flatAllocations.count
        guard count > 0 else { return }
        if let idx = selectedIndex {
            selectedIndex = max(0, min(count - 1, idx + delta))
        } else {
            selectedIndex = delta > 0 ? 0 : count - 1
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center, spacing: 8) {
            Text("git-treeline")
                .font(.system(.headline, design: .monospaced))
                .foregroundStyle(.primary)

            Spacer()

            HStack(spacing: 6) {
                routerPill

                if store.totalCount > 0 {
                    statusPill(
                        "\(store.activeCount) up",
                        color: .green,
                        icon: "circle.fill"
                    )
                    let idle = store.totalCount - store.activeCount
                    if idle > 0 {
                        statusPill(
                            "\(idle) idle",
                            color: .orange,
                            icon: "circle"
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
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private func statusPill(_ label: String, color: Color, icon: String) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 6, weight: .bold))
            Text(label)
                .font(.system(.caption2, design: .rounded, weight: .semibold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(color.opacity(0.08))
        .clipShape(Capsule())
        .fixedSize()
    }

    private var routerPill: some View {
        let running = store.routerRunning
        let scheme = store.routerHTTPS ? "https" : "http"
        let port = UserConfigReader.shared.routerPort
        let color: Color = running ? .teal : .secondary
        let icon = running ? (store.routerHTTPS ? "lock.fill" : "network") : "xmark.circle"
        let tooltip = running
            ? "Router active — \(scheme)://localhost:\(port)"
            : "Router offline — start with gtl serve"

        return HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 6, weight: .bold))
            Text("Router")
                .font(.system(.caption2, design: .rounded, weight: .semibold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(color.opacity(running ? 0.08 : 0.04))
        .clipShape(Capsule())
        .fixedSize()
        .opacity(running ? 1.0 : 0.5)
        .help(tooltip)
    }

    // MARK: - Empty

    private var emptyState: some View {
        VStack(spacing: 8) {
            Text("git-treeline")
                .font(.system(size: 16, weight: .bold, design: .monospaced))
                .foregroundStyle(.quaternary)
            Text("No active allocations")
                .font(.callout)
                .foregroundStyle(.secondary)
            Text("Run **gtl setup** in a worktree")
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
                let groups = store.groupedByProject
                ForEach(Array(groups.enumerated()), id: \.element.0) { index, group in
                    let sectionOffset = groups.prefix(index).reduce(0) { $0 + $1.1.count }
                    if index > 0 {
                        Divider()
                            .padding(.horizontal, 14)
                            .padding(.vertical, 2)
                    }
                    ProjectSection(
                        project: group.0,
                        allocations: group.1,
                        store: store,
                        selectedIndex: selectedIndex,
                        sectionOffset: sectionOffset,
                        onError: { self.showMessage($0, isError: true) },
                        onComplete: {
                            store.refreshAll()
                            showMessage("Done", isError: false)
                        }
                    )
                }

                if store.staleCount > 0 {
                    Divider()
                        .padding(.horizontal, 14)
                        .padding(.vertical, 2)
                    staleSection
                }
            }
            .padding(.vertical, 2)
        }
        .frame(maxHeight: 400)
    }

    // MARK: - Stale

    private var staleSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle")
                    .font(.caption2)
                    .foregroundStyle(.orange)
                Text("Stale")
                    .font(.caption)
                    .fontWeight(.semibold)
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
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 4)

            ForEach(store.staleAllocations) { alloc in
                HStack(spacing: 0) {
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(Color.red.opacity(0.3))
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
                .padding(.horizontal, 12)
                .padding(.vertical, 3)
            }
        }
    }

    // MARK: - Action Banner (Toast)

    private func actionBanner(_ msg: ActionMessage) -> some View {
        HStack(spacing: 6) {
            Image(systemName: msg.isError ? "exclamationmark.circle.fill" : "checkmark.circle.fill")
                .font(.caption)
                .foregroundStyle(msg.isError ? .red : .green)
            Text(msg.text)
                .font(.caption)
                .foregroundStyle(msg.isError ? .red : .green)
                .lineLimit(2)
                .truncationMode(.tail)
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    // MARK: - Footer

    private var footer: some View {
        HStack(spacing: 12) {
            Button {
                store.refreshAll()
                showMessage("Refreshed", isError: false)
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
                    .font(.caption)
            }
            .buttonStyle(.borderless)

            if store.staleCount > 0 {
                Button {
                    runAction {
                        let result = try await CLIBridge.shared.pruneStale()
                        store.refreshAll()
                        return result
                    }
                } label: {
                    Label("Prune", systemImage: "leaf")
                        .font(.caption)
                }
                .buttonStyle(.borderless)
            }

            Spacer()

            if UpdateChecker.shared.updateAvailable {
                Button {
                    if let url = UpdateChecker.shared.releaseURL {
                        NSWorkspace.shared.open(url)
                    }
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 10))
                        Text("Update")
                            .font(.caption2)
                            .fontWeight(.medium)
                    }
                    .foregroundStyle(Color(red: 0x22 / 255.0, green: 0xc5 / 255.0, blue: 0x5e / 255.0))
                }
                .buttonStyle(.borderless)
            }

            Menu {
                if UpdateChecker.shared.updateAvailable, let ver = UpdateChecker.shared.latestVersion {
                    Button {
                        if let url = UpdateChecker.shared.releaseURL {
                            NSWorkspace.shared.open(url)
                        }
                    } label: {
                        Label("Update to v\(ver)", systemImage: "arrow.up.circle")
                    }
                    Divider()
                }
                Button("Quit Treeline") {
                    NSApplication.shared.terminate(nil)
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 13))
                    .foregroundStyle(.tertiary)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    // MARK: - Actions

    private struct ActionMessage: Equatable {
        let text: String
        let isError: Bool
        let id = UUID()

        static func == (lhs: ActionMessage, rhs: ActionMessage) -> Bool {
            lhs.id == rhs.id
        }
    }

    private func runAction(_ action: @escaping () async throws -> String) {
        actionMessage = nil
        Task {
            do {
                _ = try await action()
            } catch {
                showMessage(error.localizedDescription, isError: true)
            }
        }
    }

    private func showMessage(_ text: String, isError: Bool) {
        let msg = ActionMessage(text: text, isError: isError)
        withAnimation(.easeInOut(duration: 0.2)) {
            actionMessage = msg
        }
        Task {
            try? await Task.sleep(for: .seconds(isError ? 5 : 2))
            await MainActor.run {
                withAnimation(.easeInOut(duration: 0.2)) {
                    if actionMessage == msg { actionMessage = nil }
                }
            }
        }
    }
}
