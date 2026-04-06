import CryptoKit
import Foundation

/// Derives a DNS-safe subdomain key from project + branch.
/// Port of `proxy.RouteKey` from the Go CLI (internal/proxy/router.go).
enum RouteKey {
    static func make(project: String, branch: String?) -> String? {
        let p = sanitize(project.lowercased().replacingOccurrences(of: "_", with: "-"))
        guard !p.isEmpty else { return nil }

        guard let branch, !branch.isEmpty else { return truncateDNSLabel(p) }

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

        if b.isEmpty { return truncateDNSLabel(p) }
        return truncateDNSLabel("\(p)-\(b)")
    }

    private static let maxDNSLabel = 63

    private static func truncateDNSLabel(_ label: String) -> String {
        guard label.count > maxDNSLabel else { return label }
        let hash = SHA256.hash(data: Data(label.utf8))
        let suffix = Array(hash).prefix(3).map { String(format: "%02x", $0) }.joined()
        var prefix = String(label.prefix(maxDNSLabel - 7))
        while prefix.hasSuffix("-") { prefix.removeLast() }
        return "\(prefix)-\(suffix)"
    }

    private static func sanitize(_ s: String) -> String {
        s.replacingOccurrences(of: #"[^a-z0-9-]"#, with: "", options: .regularExpression)
    }
}
