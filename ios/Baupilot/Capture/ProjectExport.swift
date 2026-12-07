import Foundation

/// M10 „Daten exportieren“ (I-D: Android M10A-D41): one ZIP with everything of a project on this device, captures not
/// yet uploaded included. `daten/<table>.json` holds the rows of each table, `maengel.csv` the defects, and `fotos/`,
/// `dokumente/`, `protokolle/` the files of the project folder. The system zips the staged folder
/// (`NSFileCoordinator` `.forUploading`), so no ZIP code of our own.
enum ProjectExport {
    private static let folders = ["photos": "fotos", "documents": "dokumente", "protocols": "protokolle"]

    /// Writes `<dir>/<name>.zip` and returns it.
    static func write(name: String, tables: [String: [[String: WireJSON]]], projectDir: URL, into dir: URL) throws -> URL {
        let manager = FileManager.default
        let staging = dir.appendingPathComponent(name, isDirectory: true)
        try manager.createDirectory(at: staging.appendingPathComponent("daten"), withIntermediateDirectories: true)
        for (table, rows) in tables {
            try WireJSON.array(rows.map(WireJSON.object)).data()
                .write(to: staging.appendingPathComponent("daten/\(table).json"))
        }
        if let defects = tables["defects"] {
            try Data(csv(defects).utf8).write(to: staging.appendingPathComponent("maengel.csv"))
        }
        for (source, target) in folders {
            let from = projectDir.appendingPathComponent(source, isDirectory: true)
            if manager.fileExists(atPath: from.path) {
                try manager.copyItem(at: from, to: staging.appendingPathComponent(target, isDirectory: true))
            }
        }
        let zip = dir.appendingPathComponent("\(name).zip")
        var coordination: NSError?
        var failure: Error?
        NSFileCoordinator().coordinate(readingItemAt: staging, options: .forUploading, error: &coordination) { zipped in
            do { try manager.moveItem(at: zipped, to: zip) } catch { failure = error }
        }
        try? manager.removeItem(at: staging)
        if let error = coordination ?? failure { throw error }
        return zip
    }

    /// All keys of `rows` as columns (sorted, `id` first), `;` separated; text as it is, anything else as JSON.
    static func csv(_ rows: [[String: WireJSON]]) -> String {
        let keys = Set(rows.flatMap(\.keys)).sorted { a, b in a == "id" ? b != "id" : b == "id" ? false : a < b }
        func cell(_ value: WireJSON?) -> String {
            let text: String
            switch value {
            case nil, .null?: text = ""
            case let .string(v)?: text = v
            case let other?: text = String(data: other.data(), encoding: .utf8) ?? ""
            }
            guard text.contains(where: { $0 == ";" || $0 == "\"" || $0 == "\n" || $0 == "\r" }) else { return text }
            return "\"" + text.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        let lines = [keys.joined(separator: ";")] + rows.map { row in keys.map { cell(row[$0]) }.joined(separator: ";") }
        return lines.map { $0 + "\r\n" }.joined()
    }
}
