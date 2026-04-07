import Foundation
import SwiftUI

// MARK: - Link Graph

struct LinkEdge: Identifiable {
    enum Direction { case outgoing, incoming }

    let label: String
    let direction: Direction
    let color: Color

    var id: String { "\(direction == .outgoing ? ">" : "<")\(label)" }

    var arrow: String { direction == .outgoing ? "→" : "←" }
}

enum LinkColor {
    private static let palette: [Color] = [
        .purple, .indigo, .pink, .teal, .blue, .orange, .red, .green,
    ]

    static func forPair(_ a: String, _ b: String) -> Color {
        let key = [a, b].sorted().joined(separator: "\0")
        let hash = key.utf8.reduce(0) { ($0 &* 31) &+ UInt($1) }
        return palette[Int(hash % UInt(palette.count))]
    }
}

@Observable
final class AllocationStore {
    private(set) var allocations: [AllocationEntry] = []
    private(set) var listeningPorts: Set<Int> = []
    private(set) var stalePaths: Set<String> = []
    private(set) var supervisorStates: [String: SupervisorState] = [:]
    private(set) var routerRunning = false
    private(set) var routerHTTPS = false
    private(set) var lastUpdated: Date?

    private let watcher = RegistryWatcher()
    private let portChecker = PortChecker()
    private var portCheckTimer: Timer?
    private var statusSyncTimer: Timer?

    var liveAllocations: [AllocationEntry] {
        allocations.filter { !isStale($0) }
    }

    var staleAllocations: [AllocationEntry] {
        allocations.filter { isStale($0) }
    }

    var groupedByProject: [(String, [AllocationEntry])] {
        let grouped = Dictionary(grouping: liveAllocations) { $0.project ?? "" }
        return grouped
            .sorted { $0.key < $1.key }
            .map { ($0.key, $0.value.sorted { ($0.primaryPort ?? 0) < ($1.primaryPort ?? 0) }) }
    }

    var activeCount: Int {
        liveAllocations.filter { isListening($0) }.count
    }

    var supervisedCount: Int {
        liveAllocations.filter { supervisorState(for: $0) == .running }.count
    }

    var totalCount: Int { liveAllocations.count }
    var staleCount: Int { staleAllocations.count }

    init() {
        routerRunning = RouterStatus.shared.isRunning
        routerHTTPS = RouterStatus.shared.isHTTPS

        watcher.onChange = { [weak self] entries in
            let stale = Self.detectStale(entries)
            DispatchQueue.main.async {
                self?.allocations = entries
                self?.stalePaths = stale
                self?.lastUpdated = Date()
                self?.refreshPorts()
                self?.refreshSupervisorStates()
                self?.refreshServices()
            }
        }

        portCheckTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            self?.refreshPorts()
            self?.refreshSupervisorStates()
            self?.refreshServices()
        }

        statusSyncTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.syncBranches()
        }
    }

    /// Runs `gtl status --json --check` in the background. This syncs branch
    /// data back to registry.json; the file watcher picks up the change.
    private func syncBranches() {
        guard !allocations.isEmpty else { return }
        Task { _ = try? await CLIBridge.shared.syncStatus() }
    }

    func isListening(_ allocation: AllocationEntry) -> Bool {
        allocation.displayPorts.contains { listeningPorts.contains($0) }
    }

    func isStale(_ allocation: AllocationEntry) -> Bool {
        guard let path = allocation.worktree else { return true }
        return stalePaths.contains(path)
    }

    func supervisorState(for allocation: AllocationEntry) -> SupervisorState {
        guard let path = allocation.worktree else { return .absent }
        return supervisorStates[path] ?? .absent
    }

    /// Compute link edges for a given allocation by scanning outgoing links
    /// and finding incoming links from other allocations.
    func linkEdges(for allocation: AllocationEntry) -> [LinkEdge] {
        let myProject = allocation.project ?? ""
        var edges: [LinkEdge] = []

        // Outgoing: this allocation's links field
        if let links = allocation.links {
            for (targetProject, targetBranch) in links.sorted(by: { $0.key < $1.key }) {
                let color = LinkColor.forPair(myProject, targetProject)
                edges.append(LinkEdge(label: "\(targetProject)/\(targetBranch)", direction: .outgoing, color: color))
            }
        }

        // Incoming: other allocations that link TO this allocation's project+branch
        let myBranch = allocation.branch ?? ""
        for other in liveAllocations where other.id != allocation.id {
            guard let otherLinks = other.links, let linkedBranch = otherLinks[myProject] else { continue }
            if linkedBranch == myBranch {
                let otherProject = other.project ?? ""
                let color = LinkColor.forPair(otherProject, myProject)
                edges.append(LinkEdge(label: otherProject, direction: .incoming, color: color))
            }
        }

        return edges
    }

    func refreshAll() {
        watcher.forceRead()
        refreshPorts()
        refreshSupervisorStates()
        refreshServices()
    }

    func refreshPorts() {
        let ports = liveAllocations.flatMap(\.displayPorts)
        guard !ports.isEmpty else {
            listeningPorts = []
            return
        }

        Task {
            let listening = await portChecker.checkPorts(ports)
            await MainActor.run {
                self.listeningPorts = listening
            }
        }
    }

    func refreshSupervisorStates() {
        let paths = liveAllocations.compactMap(\.worktree)
        guard !paths.isEmpty else {
            supervisorStates = [:]
            return
        }

        Task.detached {
            var states: [String: SupervisorState] = [:]
            for path in paths {
                states[path] = SupervisorBridge.shared.checkState(worktreePath: path)
            }
            let snapshot = states
            await MainActor.run { [weak self] in
                self?.supervisorStates = snapshot
            }
        }
    }

    var routerScheme: String { routerHTTPS ? "https" : "http" }
    var tunnelDomain: String? { UserConfigReader.shared.tunnelDomain }

    func routerURL(for allocation: AllocationEntry) -> String? {
        let domain = UserConfigReader.shared.routerDomain
        // Never construct subdomain URLs for localhost — browsers break them
        guard domain != "localhost",
              routerRunning,
              let key = RouteKey.make(project: allocation.project ?? "", branch: allocation.branch) else {
            return nil
        }
        return "\(routerScheme)://\(key).\(domain)"
    }

    func tunnelURL(for allocation: AllocationEntry) -> String? {
        guard let domain = tunnelDomain,
              let key = RouteKey.make(project: allocation.project ?? "", branch: allocation.branch) else {
            return nil
        }
        return "https://\(key).\(domain)"
    }

    func bestURL(for allocation: AllocationEntry) -> String? {
        if let router = routerURL(for: allocation) { return router }
        if let port = allocation.primaryPort {
            return "http://localhost:\(port)"
        }
        return nil
    }

    private func refreshServices() {
        Task.detached {
            UserConfigReader.shared.reload()
            RouterStatus.shared.refresh()
            let running = RouterStatus.shared.isRunning
            let https = RouterStatus.shared.isHTTPS
            await MainActor.run { [weak self] in
                self?.routerRunning = running
                self?.routerHTTPS = https
            }
        }
    }

    private static func detectStale(_ entries: [AllocationEntry]) -> Set<String> {
        var stale = Set<String>()
        for entry in entries {
            guard let path = entry.worktree else { continue }
            if !FileManager.default.fileExists(atPath: path) {
                stale.insert(path)
            }
        }
        return stale
    }

    deinit {
        portCheckTimer?.invalidate()
        statusSyncTimer?.invalidate()
    }
}
