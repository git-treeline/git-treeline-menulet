import SwiftUI

struct AllocationRow: View {
    let allocation: AllocationEntry
    let isListening: Bool
    var onError: ((String) -> Void)?

    @State private var isHovering = false

    private var statusColor: Color {
        isListening ? .green : .orange
    }

    var body: some View {
        HStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 1.5)
                .fill(statusColor)
                .frame(width: 3, height: 28)
                .padding(.trailing, 8)

            nameColumn
            Spacer(minLength: 8)
            portBadge

            if isHovering {
                quickActions
                    .transition(.opacity)
            }

            overflowMenu
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(isHovering ? Color.primary.opacity(0.05) : .clear)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .onHover { hovering in withAnimation(.easeInOut(duration: 0.15)) { isHovering = hovering } }
    }

    // MARK: - Name

    private var nameColumn: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(allocation.displayName)
                .font(.body)
                .fontWeight(.medium)
                .lineLimit(1)

            if allocation.hasDivergentName {
                Text(allocation.worktreeName ?? "")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
        }
    }

    // MARK: - Port

    private var portBadge: some View {
        Text(allocation.portLabel)
            .font(.system(.callout, design: .monospaced, weight: .semibold))
            .foregroundStyle(isListening ? .primary : .secondary)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(statusColor.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 4))
    }

    // MARK: - Quick actions (hover)

    private var quickActions: some View {
        HStack(spacing: 2) {
            if let worktree = allocation.worktree {
                iconButton("curlybraces", help: "Open in Cursor") {
                    openInApp("Cursor", path: worktree)
                }
                if allocation.primaryPort != nil {
                    iconButton("globe", help: "Open in Browser") {
                        if let p = allocation.primaryPort,
                           let u = URL(string: "http://localhost:\(p)") {
                            NSWorkspace.shared.open(u)
                        }
                    }
                }
                iconButton("doc.on.doc", help: "Copy Port") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(allocation.portLabel, forType: .string)
                }
            }
        }
        .padding(.leading, 4)
    }

    // MARK: - Overflow

    private var overflowMenu: some View {
        Menu {
            if let worktree = allocation.worktree {
                Button { openInApp("Cursor", path: worktree) } label: {
                    Label("Open in Cursor", systemImage: "curlybraces")
                }
                Button { openInApp("Terminal", path: worktree) } label: {
                    Label("Open in Terminal", systemImage: "terminal")
                }
                Button {
                    NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: worktree)
                } label: {
                    Label("Reveal in Finder", systemImage: "folder")
                }

                Divider()

                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(allocation.portLabel, forType: .string)
                } label: {
                    Label("Copy Port", systemImage: "doc.on.doc")
                }

                if let p = allocation.primaryPort, let u = URL(string: "http://localhost:\(p)") {
                    Button { NSWorkspace.shared.open(u) } label: {
                        Label("Open in Browser", systemImage: "globe")
                    }
                }

                Divider()

                Button {
                    runAction { try await CLIBridge.shared.refresh(worktreePath: worktree) }
                } label: {
                    Label("Refresh Env", systemImage: "arrow.clockwise")
                }

                Button(role: .destructive) {
                    runAction { try await CLIBridge.shared.release(worktreePath: worktree) }
                } label: {
                    Label("Release", systemImage: "trash")
                }
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .frame(width: 20, height: 20)
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
    }

    // MARK: - Helpers

    private func iconButton(_ symbol: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 22, height: 22)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .help(help)
    }

    private func runAction(_ action: @escaping () async throws -> String) {
        Task {
            do {
                _ = try await action()
            } catch {
                await MainActor.run { onError?(error.localizedDescription) }
            }
        }
    }

    private func openInApp(_ appName: String, path: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        process.arguments = ["-a", appName, path]
        try? process.run()
    }
}
