import Foundation

/// Derives a DNS-safe subdomain key from project + branch.
/// Port of `proxy.RouteKey` from the Go CLI (internal/proxy/router.go).
enum RouteKey {
    static func make(project: String, branch: String?) -> String? {
        let p = sanitize(project.lowercased().replacingOccurrences(of: "_", with: "-"))
        guard !p.isEmpty else { return nil }

        guard let branch, !branch.isEmpty else { return p }

        var b = branch.lowercased()
        b = b.replacingOccurrences(
            of: #"^(feature|chore|bugfix|hotfix)/"#,
            with: "",
            options: .regularExpression
        )
        b = b.replacingOccurrences(of: "/", with: "-")
        b = b.replacingOccurrences(of: "_", with: "-")
        b = sanitize(b)
        b = b.replacingOccurrences(of: #"-{2,}"#, with: "-", options: .regularExpression)
        b = b.trimmingCharacters(in: CharacterSet(charactersIn: "-"))

        if b.isEmpty { return p }
        return "\(p)-\(b)"
    }

    private static func sanitize(_ s: String) -> String {
        s.replacingOccurrences(of: #"[^a-z0-9-]"#, with: "", options: .regularExpression)
    }
}
