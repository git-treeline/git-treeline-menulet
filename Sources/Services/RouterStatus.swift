import Darwin
import Foundation

/// Checks whether the `gtl serve` router is actually listening
/// and whether HTTPS certificates are installed.
final class RouterStatus {
    static let shared = RouterStatus()

    private(set) var isRunning = false
    private(set) var isHTTPS = false

    private static var caCertPath: String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return "\(home)/Library/Application Support/git-treeline/certs/ca.pem"
    }

    private init() { refresh() }

    func refresh() {
        let port = UserConfigReader.shared.routerPort
        isRunning = Self.isPortListening(port)
        isHTTPS = FileManager.default.fileExists(atPath: Self.caCertPath)
    }

    var scheme: String { isHTTPS ? "https" : "http" }

    private static func isPortListening(_ port: Int) -> Bool {
        let fd = socket(AF_INET, SOCK_STREAM, 0)
        guard fd >= 0 else { return false }
        defer { close(fd) }

        var addr = sockaddr_in()
        addr.sin_family = sa_family_t(AF_INET)
        addr.sin_port = in_port_t(port).bigEndian
        addr.sin_addr.s_addr = inet_addr("127.0.0.1")

        var timeout = timeval(tv_sec: 0, tv_usec: 200_000)
        setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &timeout, socklen_t(MemoryLayout<timeval>.size))

        let result = withUnsafePointer(to: &addr) { ptr in
            ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockPtr in
                connect(fd, sockPtr, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        }
        return result == 0
    }
}
