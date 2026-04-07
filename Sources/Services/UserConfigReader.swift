import Foundation

/// Single reader for `~/Library/Application Support/git-treeline/config.json`.
/// Exposes typed accessors for fields the menulet cares about.
final class UserConfigReader {
    static let shared = UserConfigReader()

    private(set) var routerPort: Int = 3001
    private(set) var routerDomain: String = "prt.dev"
    private(set) var tunnelDomain: String?
    private(set) var editorName: String?

    static var configPath: String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return "\(home)/Library/Application Support/git-treeline/config.json"
    }

    private init() { reload() }

    func reload() {
        guard let data = FileManager.default.contents(atPath: Self.configPath),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            routerPort = 3001
            tunnelDomain = nil
            editorName = nil
            return
        }

        if let router = json["router"] as? [String: Any] {
            if let port = router["port"] as? Double {
                routerPort = Int(port)
            } else {
                routerPort = 3001
            }
            if let domain = router["domain"] as? String, !domain.isEmpty {
                routerDomain = domain
            } else {
                routerDomain = "prt.dev"
            }
        } else {
            routerPort = 3001
            routerDomain = "prt.dev"
        }

        // Multi-tunnel config: tunnel.tunnels.<default>.domain
        tunnelDomain = nil
        if let tunnel = json["tunnel"] as? [String: Any] {
            let defaultName = tunnel["default"] as? String ?? ""
            if !defaultName.isEmpty,
               let tunnels = tunnel["tunnels"] as? [String: Any],
               let entry = tunnels[defaultName] as? [String: Any],
               let domain = entry["domain"] as? String, !domain.isEmpty {
                tunnelDomain = domain
            }
        }

        if let editor = json["editor"] as? [String: Any],
           let name = editor["name"] as? String, !name.isEmpty {
            editorName = name
        } else {
            editorName = nil
        }
    }
}
