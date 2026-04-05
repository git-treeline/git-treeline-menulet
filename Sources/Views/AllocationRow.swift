import SwiftUI

struct AllocationRow: View {
    let allocation: AllocationEntry
    let isListening: Bool
    let serverState: SupervisorState
    let routerURL: String?
    let tunnelURL: String?
    let bestURL: String?
    var onError: ((String) -> Void)?
    var onComplete: (() -> Void)?

    private var statusColor: Color {
        isListening ? .green : .orange
    }

    private var isSupervised: Bool {
        serverState == .running || serverState == .stopped
    }

    private var editorInfo: EditorInfo? { EditorConfig.shared.editor }

    var body: some View {
        HStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 1.5)
                .fill(statusColor)
                .frame(width: 3, height: routerURL != nil ? 36 : 28)
                .padding(.trailing, 8)

            nameColumn
            Spacer(minLength: 8)
            portBadge
            overflowMenu
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture {
            guard let worktree = allocation.worktree else { return }
            EditorConfig.shared.open(path: worktree)
        }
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

            if let url = routerURL {
                Text(url)
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(.teal.opacity(0.8))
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

    // MARK: - Overflow

    private var overflowMenu: some View {
        Menu {
            if let worktree = allocation.worktree {
                if let info = editorInfo {
                    Button { EditorConfig.shared.open(path: worktree) } label: {
                        Label("Open in \(info.display)", systemImage: "curlybraces")
                    }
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

                if let urlString = bestURL, let u = URL(string: urlString) {
                    Button { NSWorkspace.shared.open(u) } label: {
                        Label("Open in Browser", systemImage: "globe")
                    }
                }

                if let url = bestURL {
                    Button { copyToClipboard(url) } label: {
                        Label("Copy URL", systemImage: "doc.on.doc")
                    }
                }

                if let tunnel = tunnelURL {
                    Button { copyToClipboard(tunnel) } label: {
                        Label("Copy Tunnel URL", systemImage: "link")
                    }
                }

                Button { copyToClipboard(allocation.portLabel) } label: {
                    Label("Copy Port", systemImage: "number")
                }

                if isSupervised {
                    Divider()

                    if serverState == .running {
                        Button {
                            runAction { try SupervisorBridge.shared.stop(worktreePath: worktree); return "" }
                        } label: {
                            Label("Stop Server", systemImage: "stop.circle")
                        }
                        Button {
                            runAction { try SupervisorBridge.shared.restart(worktreePath: worktree); return "" }
                        } label: {
                            Label("Restart Server", systemImage: "arrow.triangle.2.circlepath")
                        }
                    } else if serverState == .stopped {
                        Button {
                            runAction { try SupervisorBridge.shared.resume(worktreePath: worktree); return "" }
                        } label: {
                            Label("Resume Server", systemImage: "play.circle")
                        }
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
        .menuIndicator(.hidden)
        .fixedSize()
    }

    // MARK: - Helpers

    private func copyToClipboard(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    private func runAction(_ action: @escaping () async throws -> String) {
        Task {
            do {
                _ = try await action()
                await MainActor.run { onComplete?() }
            } catch {
                await MainActor.run { onError?(error.localizedDescription) }
            }
        }
    }

    private func runAction(_ action: @escaping () throws -> String) {
        Task.detached {
            do {
                _ = try action()
                await MainActor.run { [onComplete] in onComplete?() }
            } catch {
                await MainActor.run { [onError] in onError?(error.localizedDescription) }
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
