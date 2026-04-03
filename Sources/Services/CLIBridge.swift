import Foundation

enum CLIError: LocalizedError {
    case notFound
    case failed(String)

    var errorDescription: String? {
        switch self {
        case .notFound:
            "gtl not found in PATH. Install: brew install git-treeline/tap/git-treeline"
        case .failed(let msg):
            msg
        }
    }
}

final class CLIBridge {
    static let shared = CLIBridge()

    private let gtlPath: String?

    private init() {
        gtlPath = Self.findExecutable()
    }

    var isAvailable: Bool { gtlPath != nil }

    func release(worktreePath: String, dropDB: Bool = false) async throws -> String {
        var args = ["release", worktreePath, "--force"]
        if dropDB { args.insert("--drop-db", at: 2) }
        return try await run(args)
    }

    func refresh(worktreePath: String) async throws -> String {
        try await run(["refresh", worktreePath])
    }

    func releaseProject(_ project: String, dropDB: Bool = false) async throws -> String {
        var args = ["release", "--project", project, "--force"]
        if dropDB { args.insert("--drop-db", at: 3) }
        return try await run(args)
    }

    func pruneStale() async throws -> String {
        try await run(["prune", "--stale", "--force"])
    }

    /// Runs `gtl status --json --check` which syncs branch data back to registry.json
    /// as a side effect. Returns quickly (~50ms for 5 worktrees).
    func syncStatus() async throws -> String {
        try await run(["status", "--json", "--check"])
    }

    // MARK: - Private

    private func run(_ arguments: [String]) async throws -> String {
        guard let path = gtlPath else { throw CLIError.notFound }

        return try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: path)
            process.arguments = arguments
            process.environment = Self.buildEnv()

            let stdout = Pipe()
            let stderr = Pipe()
            process.standardOutput = stdout
            process.standardError = stderr

            process.terminationHandler = { _ in
                let out = String(data: stdout.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
                let err = String(data: stderr.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""

                if process.terminationStatus == 0 {
                    continuation.resume(returning: out.trimmingCharacters(in: .whitespacesAndNewlines))
                } else {
                    let raw = err.isEmpty ? out : err
                    let firstLine = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                        .components(separatedBy: .newlines)
                        .first ?? "Command failed"
                    continuation.resume(throwing: CLIError.failed(firstLine))
                }
            }

            do {
                try process.run()
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }

    private static func findExecutable() -> String? {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let candidates = [
            "\(home)/go/bin/gtl",
            "\(home)/.local/bin/gtl",
            "/opt/homebrew/bin/gtl",
            "/usr/local/bin/gtl",
        ]

        for path in candidates {
            if FileManager.default.isExecutableFile(atPath: path) { return path }
        }

        // Fall back to `which`
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["which", "gtl"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        try? process.run()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else { return nil }
        let path = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let path, !path.isEmpty else { return nil }
        return path
    }

    private static func buildEnv() -> [String: String] {
        var env = ProcessInfo.processInfo.environment
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let extra = ["/opt/homebrew/bin", "/usr/local/bin", "\(home)/go/bin"]
        let current = env["PATH"] ?? "/usr/bin:/bin"
        env["PATH"] = (extra + [current]).joined(separator: ":")
        return env
    }
}
