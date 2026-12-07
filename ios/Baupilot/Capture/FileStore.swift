import CryptoKit
import Foundation

enum FileStoreError: Error, Equatable {
    case invalidPath
}

/// App-private storage for every photo, document and protocol file.
/// Layout: `<root>/projects/<projectId>/{photos,documents,protocols}/<id>.<ext>`.
struct FileStore {
    enum Kind: String, CaseIterable {
        case photos
        case documents
        case protocols

        var fileExtension: String {
            switch self {
            case .photos: return "jpg"
            case .documents, .protocols: return "pdf"
            }
        }
    }

    let root: URL

    init(root: URL) {
        self.root = root
    }

    /// `Application Support/Baupilot`, excluded from backup (D27).
    static func live() throws -> FileStore {
        let support = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let store = FileStore(root: support.appendingPathComponent("Baupilot", isDirectory: true))
        try store.prepareRoot()
        return store
    }

    /// Creates the root with data protection and excludes it from backup.
    func prepareRoot() throws {
        try FileManager.default.createDirectory(
            at: root, withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        var url = root
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try url.setResourceValues(values)
    }

    func url(projectId: String, kind: Kind, id: String) throws -> URL {
        guard Self.isValidSegment(projectId), Self.isValidSegment(id) else { throw FileStoreError.invalidPath }
        return projectsDir
            .appendingPathComponent(projectId, isDirectory: true)
            .appendingPathComponent(kind.rawValue, isDirectory: true)
            .appendingPathComponent("\(id).\(kind.fileExtension)", isDirectory: false)
    }

    /// Resolves an outbox `path` (relative to the root, `/` separated). Throws when it is absolute or leaves the root.
    func resolve(relative: String) throws -> URL {
        guard !relative.isEmpty, !relative.hasPrefix("/") else { throw FileStoreError.invalidPath }
        let resolved = root.appendingPathComponent(relative).standardizedFileURL.resolvingSymlinksInPath()
        let base = root.standardizedFileURL.resolvingSymlinksInPath().path
        guard resolved.path.hasPrefix(base + "/") else { throw FileStoreError.invalidPath }
        return resolved
    }

    /// Writes atomically with file protection and returns the lowercase hex SHA-256 and the byte count.
    @discardableResult
    func write(_ data: Data, to url: URL) throws -> (sha256: String, bytes: Int64) {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        return (digest, Int64(data.count))
    }

    /// M9 S3: every project's files (photos, documents, protocols), the profile photo and exports.
    func deleteAll() {
        try? FileManager.default.removeItem(at: projectsDir)
        try? FileManager.default.removeItem(at: avatarURL)
        try? FileManager.default.removeItem(at: exportsDir)
    }

    /// M10 „Foto ändern“: the user's profile photo (JPEG or PNG), outside every project.
    var avatarURL: URL { root.appendingPathComponent("avatar", isDirectory: false) }

    /// M10 „Daten exportieren“: an empty folder for the next export; earlier exports are removed first.
    func freshExportsDir() throws -> URL {
        try? FileManager.default.removeItem(at: exportsDir)
        try FileManager.default.createDirectory(at: exportsDir, withIntermediateDirectories: true)
        return exportsDir
    }

    private var exportsDir: URL { root.appendingPathComponent("exports", isDirectory: true) }

    func projectDir(_ pid: String) -> URL { projectsDir.appendingPathComponent(pid, isDirectory: true) }

    func deleteProject(_ pid: String) {
        guard Self.isValidSegment(pid) else { return }
        try? FileManager.default.removeItem(at: projectsDir.appendingPathComponent(pid, isDirectory: true))
    }

    /// Removes what no record points to and returns the number of deleted entries.
    /// Folders of projects not in `knownProjects` go as a whole; inside known projects, files whose id is not in
    /// `referenced` and that were last modified more than `olderThan` seconds before `now` go. Fresh files survive,
    /// so a photo still being captured is never swept.
    @discardableResult
    func sweepOrphans(
        knownProjects: Set<String>, referenced: Set<String>, olderThan: TimeInterval = 86_400, now: Date
    ) -> Int {
        let fm = FileManager.default
        guard let projects = try? fm.contentsOfDirectory(
            at: projectsDir, includingPropertiesForKeys: [.isDirectoryKey]) else { return 0 }
        var deleted = 0
        for dir in projects {
            guard (try? dir.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true else { continue }
            if !knownProjects.contains(dir.lastPathComponent) {
                if (try? fm.removeItem(at: dir)) != nil { deleted += 1 }
                continue
            }
            guard let files = fm.enumerator(
                at: dir, includingPropertiesForKeys: [.isRegularFileKey, .contentModificationDateKey]) else { continue }
            for case let file as URL in files {
                let values = try? file.resourceValues(forKeys: [.isRegularFileKey, .contentModificationDateKey])
                guard values?.isRegularFile == true, let modified = values?.contentModificationDate else { continue }
                let stale = now.timeIntervalSince(modified) > olderThan
                let fileId = file.deletingPathExtension().lastPathComponent
                if stale, !referenced.contains(fileId), (try? fm.removeItem(at: file)) != nil { deleted += 1 }
            }
        }
        return deleted
    }

    private var projectsDir: URL { root.appendingPathComponent("projects", isDirectory: true) }

    private static func isValidSegment(_ value: String) -> Bool {
        value.range(of: #"^[A-Za-z0-9][A-Za-z0-9_-]*$"#, options: .regularExpression) != nil
    }
}
