import SwiftUI

struct AllocationRow: View {
    let allocation: AllocationEntry
    let isListening: Bool
    let serverState: SupervisorState
    let routerURL: String?
    let tunnelURL: String?
    let bestURL: String?
    var linkEdges: [LinkEdge] = []
    var isSelected: Bool = false
    var onError: ((String) -> Void)?
    var onComplete: (() -> Void)?

    @State private var isHovered = false
    @State private var wasListening = false
    @State private var pulsePort = false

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
                .frame(width: 3)

            Spacer().frame(width: 8)

            nameColumn

            Spacer(minLength: 8)

            portBadge

            overflowMenu
        }
        .frame(minHeight: 36)
        .padding(.horizontal, 10)
        .padding(.vertical, 2)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(isSelected ? Color.accentColor.opacity(0.10) : (isHovered ? Color.primary.opacity(0.04) : Color.clear))
        )
        .contentShape(Rectangle())
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.12)) { isHovered = hovering }
        }
        .onTapGesture {
            let flags = NSEvent.modifierFlags
            if flags.contains(.command), let url = bestURL, let u = URL(string: url) {
                NSWorkspace.shared.open(u)
            } else if flags.contains(.option), let url = bestURL {
                copyToClipboard(url)
                onComplete?()
            } else if let worktree = allocation.worktree {
                EditorConfig.shared.open(path: worktree)
            }
        }
        .help(editorInfo != nil ? "Click: open in \(editorInfo!.display) · ⌘Click: browser · ⌥Click: copy URL" : "⌘Click: open in browser · ⌥Click: copy URL")
        .onChange(of: isListening) { oldValue, newValue in
            if !oldValue && newValue {
                withAnimation(.easeOut(duration: 0.3)) { pulsePort = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    withAnimation(.easeIn(duration: 0.2)) { pulsePort = false }
                }
            }
        }
    }

    // MARK: - Name

    private var nameColumn: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 4) {
                Text(allocation.displayName)
                    .font(.body)
                    .fontWeight(.medium)
                    .lineLimit(1)

                if isHovered, let info = editorInfo {
                    Image(systemName: "curlybraces")
                        .font(.system(size: 9))
                        .foregroundStyle(.tertiary)
                        .transition(.opacity)
                        .help("Open in \(info.display)")
                }
            }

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

            if !linkEdges.isEmpty {
                HStack(spacing: 4) {
                    ForEach(linkEdges) { edge in
                        HStack(spacing: 2) {
                            Text(edge.arrow)
                                .font(.system(size: 8, weight: .bold))
                            Text(edge.label)
                                .font(.system(.caption2, design: .rounded, weight: .medium))
                        }
                        .foregroundStyle(edge.color)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(edge.color.opacity(0.10))
                        .clipShape(Capsule())
                    }
                }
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
            .scaleEffect(pulsePort ? 1.12 : 1.0)
            .opacity(pulsePort ? 0.7 : 1.0)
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

                Menu {
                    if let url = bestURL {
                        Button { copyToClipboard(url) } label: {
                            Label("URL", systemImage: "link")
                        }
                    }
                    if let tunnel = tunnelURL {
                        Button { copyToClipboard(tunnel) } label: {
                            Label("Tunnel URL", systemImage: "globe")
                        }
                    }
                    Button { copyToClipboard(allocation.portLabel) } label: {
                        Label("Port", systemImage: "number")
                    }
                    if let db = allocation.database, !db.isEmpty {
                        Button { copyToClipboard(db) } label: {
                            Label("Database", systemImage: "cylinder")
                        }
                    }
                    if let prefix = allocation.redisPrefix, !prefix.isEmpty {
                        Button { copyToClipboard(prefix) } label: {
                            Label("Redis Prefix", systemImage: "key")
                        }
                    } else if let redisDb = allocation.redisDb {
                        Button { copyToClipboard(String(redisDb)) } label: {
                            Label("Redis DB \(redisDb)", systemImage: "key")
                        }
                    }
                } label: {
                    Label("Copy", systemImage: "doc.on.doc")
                }

                if allocation.hasDbInfo || allocation.hasLinks {
                    Divider()

                    if let db = allocation.database, !db.isEmpty {
                        Label(db, systemImage: "cylinder")
                    }
                    if let prefix = allocation.redisPrefix, !prefix.isEmpty {
                        Label("redis: \(prefix)", systemImage: "key")
                    } else if let redisDb = allocation.redisDb {
                        Label("redis db \(redisDb)", systemImage: "key")
                    }
                    if let links = allocation.links {
                        ForEach(links.sorted(by: { $0.key < $1.key }), id: \.key) { project, branch in
                            Label("\(project) → \(branch)", systemImage: "arrow.triangle.branch")
                        }
                    }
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
