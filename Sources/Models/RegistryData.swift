import Foundation

struct RegistryFile: Codable {
    let version: Int
    let allocations: [AllocationEntry]
}

struct AllocationEntry: Codable, Identifiable, Equatable {
    let project: String?
    let worktree: String?
    let worktreeName: String?
    let branch: String?
    let port: Int?
    let ports: [Int]?
    let database: String?
    let databaseAdapter: String?
    let redisDb: Int?
    let redisPrefix: String?
    let allocatedAt: String?
    let links: [String: String]?

    var id: String { worktree ?? UUID().uuidString }

    var displayPorts: [Int] {
        if let ports, !ports.isEmpty { return ports }
        if let port { return [port] }
        return []
    }

    var primaryPort: Int? { displayPorts.first }

    /// Prefer branch, fall back to worktree_name.
    var displayName: String {
        if let branch, !branch.isEmpty { return branch }
        return worktreeName ?? "unknown"
    }

    /// True when worktree_name adds information beyond branch and project.
    var hasDivergentName: Bool {
        guard let name = worktreeName, !name.isEmpty else { return false }
        if name == (project ?? "") { return false }
        if let branch, !branch.isEmpty, name == branch { return false }
        return true
    }

    var portLabel: String {
        displayPorts.map(String.init).joined(separator: ", ")
    }

    var hasDbInfo: Bool {
        (database != nil && !(database?.isEmpty ?? true))
            || redisDb != nil
            || (redisPrefix != nil && !(redisPrefix?.isEmpty ?? true))
    }

    var hasLinks: Bool {
        guard let links else { return false }
        return !links.isEmpty
    }

    enum CodingKeys: String, CodingKey {
        case project, worktree, branch, port, ports, database, links
        case worktreeName = "worktree_name"
        case databaseAdapter = "database_adapter"
        case redisDb = "redis_db"
        case redisPrefix = "redis_prefix"
        case allocatedAt = "allocated_at"
    }
}
