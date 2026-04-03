import Foundation
import SwiftUI

@Observable
final class AllocationStore {
    private(set) var allocations: [AllocationEntry] = []
    private(set) var listeningPorts: Set<Int> = []
    private(set) var stalePaths: Set<String> = []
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

    var totalCount: Int { liveAllocations.count }
    var staleCount: Int { staleAllocations.count }

    init() {
        watcher.onChange = { [weak self] entries in
            let stale = Self.detectStale(entries)
            DispatchQueue.main.async {
                self?.allocations = entries
                self?.stalePaths = stale
                self?.lastUpdated = Date()
                self?.refreshPorts()
            }
        }

        portCheckTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            self?.refreshPorts()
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
