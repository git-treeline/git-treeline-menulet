import Foundation

final class RegistryWatcher {
    var onChange: (([AllocationEntry]) -> Void)?

    private var fileDescriptor: Int32 = -1
    private var dirDescriptor: Int32 = -1
    private var fileSource: DispatchSourceFileSystemObject?
    private var dirSource: DispatchSourceFileSystemObject?
    private var pollTimer: Timer?
    private var lastData: Data?

    static var registryPath: String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return "\(home)/Library/Application Support/git-treeline/registry.json"
    }

    init() {
        let entries = Self.load()
        DispatchQueue.main.async { [weak self] in
            self?.onChange?(entries)
        }
        startWatching()
    }

    static func load() -> [AllocationEntry] {
        guard let data = FileManager.default.contents(atPath: registryPath) else { return [] }
        guard let registry = try? JSONDecoder().decode(RegistryFile.self, from: data) else { return [] }
        return registry.allocations
    }

    func forceRead() {
        let entries = Self.load()
        onChange?(entries)
    }

    private func startWatching() {
        let path = Self.registryPath
        let dir = (path as NSString).deletingLastPathComponent
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)

        watchFile()
        watchDirectory()

        // Polling fallback — catches anything the FS events miss (e.g., atomic
        // renames that replace the file inode, NFS, etc.). Only fires onChange
        // when the file content actually changed to avoid unnecessary re-renders.
        pollTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            let data = FileManager.default.contents(atPath: Self.registryPath)
            guard data != self?.lastData else { return }
            self?.lastData = data
            let entries = Self.load()
            self?.onChange?(entries)
        }
    }

    /// Watch the registry file itself for content modifications.
    private func watchFile() {
        cancelFileWatch()

        let path = Self.registryPath
        let fd = open(path, O_EVTONLY)
        guard fd >= 0 else { return } // file may not exist yet
        fileDescriptor = fd

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .rename, .delete],
            queue: .global(qos: .utility)
        )

        source.setEventHandler { [weak self] in
            usleep(50_000)
            let entries = Self.load()
            self?.onChange?(entries)

            // If the file was replaced (rename/delete), re-watch the new inode.
            let flags = source.data
            if flags.contains(.rename) || flags.contains(.delete) {
                self?.watchFile()
            }
        }

        source.setCancelHandler { close(fd) }
        source.resume()
        fileSource = source
    }

    /// Watch the directory for new file creation (handles the case where
    /// registry.json doesn't exist yet when the menulet starts).
    private func watchDirectory() {
        let dir = (Self.registryPath as NSString).deletingLastPathComponent
        let fd = open(dir, O_EVTONLY)
        guard fd >= 0 else { return }
        dirDescriptor = fd

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: .write,
            queue: .global(qos: .utility)
        )

        source.setEventHandler { [weak self] in
            usleep(50_000)
            // A new file appeared — try to watch it and reload.
            self?.watchFile()
            let entries = Self.load()
            self?.onChange?(entries)
        }

        source.setCancelHandler { close(fd) }
        source.resume()
        dirSource = source
    }

    private func cancelFileWatch() {
        fileSource?.cancel()
        fileSource = nil
    }

    deinit {
        fileSource?.cancel()
        dirSource?.cancel()
        pollTimer?.invalidate()
    }
}
