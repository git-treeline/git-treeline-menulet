import Foundation

@Observable
final class UpdateChecker {
    static let shared = UpdateChecker()

    private(set) var latestVersion: String?
    private(set) var releaseURL: URL?
    private(set) var updateAvailable = false

    private let repoOwner = "git-treeline"
    private let repoName = "git-treeline-menulet"
    private let checkInterval: TimeInterval = 6 * 60 * 60
    private var timer: Timer?

    private init() {
        check()
        timer = Timer.scheduledTimer(withTimeInterval: checkInterval, repeats: true) { [weak self] _ in
            self?.check()
        }
    }

    func check() {
        Task.detached { [weak self] in
            guard let self else { return }
            await self.fetchLatestRelease()
        }
    }

    private var currentVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.0.0"
    }

    @MainActor
    private func fetchLatestRelease() async {
        let urlString = "https://api.github.com/repos/\(repoOwner)/\(repoName)/releases/latest"
        guard let url = URL(string: urlString) else { return }

        var request = URLRequest(url: url)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 15

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else { return }
            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }

            guard let tagName = json["tag_name"] as? String else { return }
            let version = tagName.hasPrefix("v") ? String(tagName.dropFirst()) : tagName
            let htmlURL = json["html_url"] as? String

            latestVersion = version
            releaseURL = htmlURL.flatMap { URL(string: $0) }
            updateAvailable = isNewer(version, than: currentVersion)
        } catch {
            // Silently ignore network errors — the menulet is non-critical
        }
    }

    private func isNewer(_ remote: String, than local: String) -> Bool {
        let r = remote.split(separator: ".").compactMap { Int($0) }
        let l = local.split(separator: ".").compactMap { Int($0) }
        for i in 0..<max(r.count, l.count) {
            let rv = i < r.count ? r[i] : 0
            let lv = i < l.count ? l[i] : 0
            if rv > lv { return true }
            if rv < lv { return false }
        }
        return false
    }

    deinit { timer?.invalidate() }
}
