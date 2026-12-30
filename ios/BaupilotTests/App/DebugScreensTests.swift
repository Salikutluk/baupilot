import XCTest
@testable import Baupilot

@MainActor
final class DebugScreensTests: XCTestCase {
    /// Screen names in design/screens.md order; `m10` picks the rows 35 ff. (milestone M10, CLAUDE.md M10-D5, and the UX
    /// review's „UX-*“ rows 67 ff., like scripts/lib/screens.mjs).
    private func screensMdNames(m10: Bool = false) throws -> [String] {
        let url = ReferenceSnapshot.repoRootURL.appendingPathComponent("design/screens.md")
        let lines = try String(contentsOf: url, encoding: .utf8).split(separator: "\n").map(String.init)
            .filter { line in
                let row = line.trimmingCharacters(in: .whitespaces)
                return (row.hasSuffix("| M10 |") || row.range(of: #"\| UX-[A-Z0-9]+ \|$"#, options: .regularExpression) != nil) == m10
            }
        let regex = try NSRegularExpression(pattern: #"reference/\{ios,android\}/(\w+)_\{light,dark\}\.png"#)
        return lines.compactMap { line in
            regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line))
                .flatMap { Range($0.range(at: 1), in: line) }.map { String(line[$0]) }
        }
    }

    func testHas34NamesInScreensMdOrder() throws {
        let ordered = try screensMdNames()
        XCTAssertEqual(ordered.count, 34)
        let directory = ReferenceSnapshot.repoRootURL.appendingPathComponent("design/reference/ios")
        let stems = Set(
            try FileManager.default.contentsOfDirectory(atPath: directory.path)
                .filter { $0.hasSuffix("_light.png") }
                .map { String($0.dropLast("_light.png".count)) })
        XCTAssertEqual(stems, Set(ordered).union(try screensMdNames(m10: true)))
        XCTAssertEqual(DebugScreens.all.map(\.name), ordered)
        XCTAssertEqual(Set(DebugScreens.all.map(\.name)).count, 34)
    }

    /// The M10 rows (35 ff.: 16 from M10, „Konto erstellen“ row 51, „Plan anpassen“ row 52, the cost screens 53–56, „Geldquelle“ 64, Haus-Fragen 65/66, „Ihr Plan steht“ 67, Rechnungen 71–72) are
    /// the M10 screens, in order.
    func testM10ScreensAreScreensMdRows() throws {
        // Rows 59/60 (docs/eigene-pruefpunkte.md) are DebugScreens.extra, snapshotted by OwnPointSnapshotTests; row 68
        // (docs/ux-review-zeitplan.md) is the Zeitplan tab as „Balken“, snapshotted by ZeitplanSnapshotTests; row 69
        // (docs/ux-review-maengel.md) is DebugScreens.extra, snapshotted by ProtocolReviewSnapshotTests; row 70
        // (docs/ux-review-rollen.md) is a sheet, snapshotted by MailPreviewSnapshotTests. Rows 73–75 (UX-2) are a sheet
        // (FieldsSnapshotTests), a sheet (ScanSnapshotTests) and an inspection step (MeasureStepSnapshotTests). Row 76
        // (docs/ux-review-3.md UX3-11) is a full-screen cover over any photo tile, snapshotted by PhotoViewerSnapshotTests.
        let rows = try screensMdNames(m10: true).filter {
            !["EigenerPruefpunkt", "FotoQuelle", "ZeitplanBalken", "ProtokollPruefen", "MailVorschau", "BehobenMarkieren",
              "DokQuelle", "Messschritt", "FotoAnsicht"].contains($0)
        }
        XCTAssertEqual(rows.count, 33)
        XCTAssertEqual(M10Screen.allCases.map(\.name), rows)
    }

    func testUnknownLaunchNameIsNil() throws {
        let suite = "DebugScreensTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        XCTAssertNil(DebugScreens.launchNavigation(defaults))
        defaults.set("NoSuchScreen", forKey: "BaupilotScreen")
        XCTAssertNil(DebugScreens.launchNavigation(defaults))
        XCTAssertNil(DebugScreens.navigation(named: "NoSuchScreen"))
    }

    func testLaunchNavigationIsLoggedInExceptLogin() throws {
        let suite = "DebugScreensTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        for (name, navigation) in DebugScreens.all {
            defaults.set(name, forKey: "BaupilotScreen")
            let launched = try XCTUnwrap(DebugScreens.launchNavigation(defaults), name)
            XCTAssertEqual(launched, navigation, name)
            XCTAssertEqual(launched.isLoggedIn, name != "Login", name)
        }
    }
}
