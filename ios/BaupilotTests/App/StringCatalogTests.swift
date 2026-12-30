import XCTest
@testable import Baupilot

/// P9 (docs/ux-review-2-strings.md): the texts moved to Localizable.xcstrings resolve to the exact German text.
final class StringCatalogTests: XCTestCase {
    func testTheAppIsGermanWithACatalog() {
        XCTAssertEqual(Bundle.main.developmentLocalization, "de")
        XCTAssertTrue(Bundle.main.localizations.contains("de"), "\(Bundle.main.localizations)")
    }

    func testMovedStringsResolveToTheExactGermanText() {
        let cases: [(String, String)] = [
            (ScreenCopy.Mail.title, "E-Mail-Vorschau"),
            (ScreenCopy.Home.nextNeeded, "Als Nächstes benötigt"),
            // `%` without arguments stays a plain percent sign.
            (FieldRules.Copy.share, "Bitte geben Sie einen Anteil wie 30 % ein."),
            // Argument (`%lld`) and the singular/plural the code already chooses.
            (PlanShift.duration(1), "1 Tag"),
            (PlanShift.duration(3), "3 Tage"),
            (DueLabels.dueLabel(days: -2), "2 Tage überfällig"),
            // A raw-value lookup with €.
            (AppAlert.amountInvalid.text, "Bitte einen Betrag eingeben, z. B. 86,40 €."),
            (AppAlert.percentInvalid.text, "Bitte einen Anteil eingeben, z. B. 30 %."),
            // A format the code fills later with String(format:) stays unformatted.
            (ScreenCopy.AbnGewerke.defectsViewFormat, "Offene Mängel (%d)"),
            (ListStatus.running.label, "Läuft"),
            (HausProtection.offers.hint, "bleibt, weil bereits Angebote vorliegen"),
        ]
        for (actual, expected) in cases {
            XCTAssertEqual(Array(actual.unicodeScalars), Array(expected.unicodeScalars), expected)
        }
    }

    /// The keys are in the compiled catalog, not only the fallback to the key.
    func testTheCatalogCarriesTheKeys() {
        for key in ["E-Mail-Vorschau", "%lld Tage", "Läuft", "Bitte einen Betrag eingeben, z. B. 86,40 €."] {
            XCTAssertEqual(Bundle.main.localizedString(forKey: key, value: "<missing>", table: nil), key)
        }
    }
}
