import Foundation

struct EditorInfo {
    let name: String
    let display: String
    let macApp: String
}

/// Maps `editor.name` from user config to a macOS app.
/// Mirrors the knownEditors table in the Go CLI's internal/editor/detect.go.
final class EditorConfig {
    static let shared = EditorConfig()

    private static let knownEditors: [String: EditorInfo] = [
        "cursor":   EditorInfo(name: "cursor",   display: "Cursor",         macApp: "Cursor"),
        "vscode":   EditorInfo(name: "vscode",   display: "VS Code",        macApp: "Visual Studio Code"),
        "zed":      EditorInfo(name: "zed",       display: "Zed",            macApp: "Zed"),
        "goland":   EditorInfo(name: "goland",   display: "GoLand",         macApp: "GoLand"),
        "webstorm": EditorInfo(name: "webstorm", display: "WebStorm",       macApp: "WebStorm"),
        "rubymine": EditorInfo(name: "rubymine", display: "RubyMine",       macApp: "RubyMine"),
        "idea":     EditorInfo(name: "idea",     display: "IntelliJ IDEA",  macApp: "IntelliJ IDEA"),
        "pycharm":  EditorInfo(name: "pycharm",  display: "PyCharm",        macApp: "PyCharm"),
        "phpstorm": EditorInfo(name: "phpstorm", display: "PhpStorm",       macApp: "PhpStorm"),
        "rider":    EditorInfo(name: "rider",     display: "Rider",          macApp: "Rider"),
        "fleet":    EditorInfo(name: "fleet",     display: "Fleet",          macApp: "Fleet"),
        "sublime":  EditorInfo(name: "sublime",  display: "Sublime Text",   macApp: "Sublime Text"),
        "windsurf": EditorInfo(name: "windsurf", display: "Windsurf",       macApp: "Windsurf"),
    ]

    var editor: EditorInfo? {
        guard let name = UserConfigReader.shared.editorName else { return nil }
        return Self.knownEditors[name]
    }

    private init() {}

    func open(path: String) {
        guard let app = editor?.macApp else { return }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        process.arguments = ["-a", app, path]
        try? process.run()
    }
}
