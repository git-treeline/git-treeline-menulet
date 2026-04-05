import Foundation
import Testing
@testable import GitTreelineMenulet

@Suite("AllocationEntry")
struct AllocationEntryTests {

    private func entry(
        branch: String? = nil,
        worktreeName: String? = nil,
        port: Int? = nil,
        ports: [Int]? = nil
    ) -> AllocationEntry {
        let json: [String: Any?] = [
            "project": "test",
            "worktree": "/tmp/wt",
            "worktree_name": worktreeName as Any,
            "branch": branch as Any,
            "port": port as Any,
            "ports": ports as Any,
        ]
        let data = try! JSONSerialization.data(withJSONObject: json.compactMapValues { $0 })
        return try! JSONDecoder().decode(AllocationEntry.self, from: data)
    }

    @Test("displayName prefers branch over worktree_name")
    func displayNameBranch() {
        let e = entry(branch: "feature/auth", worktreeName: "abc123")
        #expect(e.displayName == "feature/auth")
    }

    @Test("displayName falls back to worktree_name")
    func displayNameFallback() {
        let e = entry(branch: nil, worktreeName: "abc123")
        #expect(e.displayName == "abc123")
    }

    @Test("displayName returns unknown when both missing")
    func displayNameUnknown() {
        let e = entry(branch: nil, worktreeName: nil)
        #expect(e.displayName == "unknown")
    }

    @Test("hasDivergentName true when branch differs from worktree_name")
    func divergent() {
        let e = entry(branch: "feature/auth", worktreeName: "abc123")
        #expect(e.hasDivergentName == true)
    }

    @Test("hasDivergentName false when branch matches worktree_name")
    func notDivergent() {
        let e = entry(branch: "main", worktreeName: "main")
        #expect(e.hasDivergentName == false)
    }

    @Test("displayPorts prefers ports array over single port")
    func portsArray() {
        let e = entry(port: 3000, ports: [3000, 3001])
        #expect(e.displayPorts == [3000, 3001])
    }

    @Test("displayPorts falls back to single port")
    func singlePort() {
        let e = entry(port: 3000, ports: nil)
        #expect(e.displayPorts == [3000])
    }

    @Test("portLabel joins multiple ports")
    func portLabel() {
        let e = entry(ports: [3060, 3061])
        #expect(e.portLabel == "3060, 3061")
    }
}
