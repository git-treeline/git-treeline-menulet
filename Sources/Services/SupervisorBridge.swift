import CryptoKit
import Foundation

enum SupervisorState: Equatable {
    case absent
    case running
    case stopped
    case unknown
}

enum SupervisorError: LocalizedError {
    case notRunning
    case failed(String)

    var errorDescription: String? {
        switch self {
        case .notRunning: "Server not running"
        case .failed(let msg): msg
        }
    }
}

final class SupervisorBridge {
    static let shared = SupervisorBridge()
    private init() {}

    /// Matches Go's supervisor.SocketPath: SHA256(absPath)[:8] as hex.
    func socketPath(for worktreePath: String) -> String {
        let hash = SHA256.hash(data: Data(worktreePath.utf8))
        let hex = Array(hash).prefix(8).map { String(format: "%02x", $0) }.joined()
        return "/tmp/gtl-\(hex).sock"
    }

    func checkState(worktreePath: String) -> SupervisorState {
        let sock = socketPath(for: worktreePath)
        guard FileManager.default.fileExists(atPath: sock) else { return .absent }

        guard let resp = sendCommand(sock, "status") else { return .unknown }
        switch resp {
        case "running": return .running
        case "stopped": return .stopped
        default: return .unknown
        }
    }

    func stop(worktreePath: String) throws {
        let sock = socketPath(for: worktreePath)
        guard let resp = sendCommand(sock, "stop") else { throw SupervisorError.notRunning }
        if resp.hasPrefix("error") { throw SupervisorError.failed(resp) }
    }

    func restart(worktreePath: String) throws {
        let sock = socketPath(for: worktreePath)
        guard let resp = sendCommand(sock, "restart") else { throw SupervisorError.notRunning }
        if resp.hasPrefix("error") { throw SupervisorError.failed(resp) }
    }

    func resume(worktreePath: String) throws {
        let sock = socketPath(for: worktreePath)
        guard let resp = sendCommand(sock, "start") else { throw SupervisorError.notRunning }
        if resp.hasPrefix("error") { throw SupervisorError.failed(resp) }
    }

    // MARK: - Unix Socket

    private func sendCommand(_ socketPath: String, _ command: String) -> String? {
        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0 else { return nil }
        defer { Darwin.close(fd) }

        var addr = sockaddr_un()
        addr.sun_family = sa_family_t(AF_UNIX)
        addr.sun_len = UInt8(MemoryLayout<sockaddr_un>.size)

        let maxLen = MemoryLayout.size(ofValue: addr.sun_path)
        guard socketPath.utf8.count < maxLen else { return nil }

        socketPath.withCString { src in
            withUnsafeMutablePointer(to: &addr.sun_path) { dst in
                UnsafeMutableRawPointer(dst).copyMemory(
                    from: src, byteCount: socketPath.utf8.count + 1
                )
            }
        }

        let connected = withUnsafePointer(to: &addr) { ptr in
            ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sa in
                Darwin.connect(fd, sa, socklen_t(MemoryLayout<sockaddr_un>.size))
            }
        }
        guard connected == 0 else { return nil }

        var tv = timeval(tv_sec: 5, tv_usec: 0)
        setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &tv, socklen_t(MemoryLayout<timeval>.size))

        _ = command.withCString { ptr in
            Darwin.send(fd, ptr, command.utf8.count, 0)
        }

        var buf = [UInt8](repeating: 0, count: 256)
        let n = recv(fd, &buf, buf.count, 0)
        guard n > 0 else { return nil }
        return String(bytes: buf[..<n], encoding: .utf8)
    }
}
