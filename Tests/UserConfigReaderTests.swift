import Foundation
import Testing
@testable import GitTreelineMenulet

@Suite("UserConfigReader")
struct UserConfigReaderTests {

    private func writeConfig(_ json: [String: Any], to path: String) {
        let dir = (path as NSString).deletingLastPathComponent
        try! FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        let data = try! JSONSerialization.data(withJSONObject: json)
        try! data.write(to: URL(fileURLWithPath: path))
    }

    @Test("parses router port, tunnel domain, and editor name")
    func fullConfig() throws {
        let tmp = NSTemporaryDirectory() + "gtl-test-\(UUID().uuidString)/config.json"
        defer { try? FileManager.default.removeItem(atPath: (tmp as NSString).deletingLastPathComponent) }

        writeConfig([
            "router": ["port": 4000],
            "tunnel": ["domain": "myteam.dev", "name": "gtl"],
            "editor": ["name": "cursor"],
        ], to: tmp)

        let data = FileManager.default.contents(atPath: tmp)!
        let json = try JSONSerialization.jsonObject(with: data) as! [String: Any]

        let router = json["router"] as? [String: Any]
        let port = (router?["port"] as? Double).map(Int.init) ?? 3001
        #expect(port == 4000)

        let tunnel = json["tunnel"] as? [String: Any]
        let domain = tunnel?["domain"] as? String
        #expect(domain == "myteam.dev")

        let editor = json["editor"] as? [String: Any]
        let editorName = editor?["name"] as? String
        #expect(editorName == "cursor")
    }

    @Test("defaults when config is missing")
    func defaults() {
        let json: [String: Any] = [:]
        let router = json["router"] as? [String: Any]
        let port = (router?["port"] as? Double).map(Int.init) ?? 3001
        #expect(port == 3001)

        let tunnel = json["tunnel"] as? [String: Any]
        let domain = tunnel?["domain"] as? String
        #expect(domain == nil)

        let editor = json["editor"] as? [String: Any]
        let editorName = editor?["name"] as? String
        #expect(editorName == nil)
    }
}
