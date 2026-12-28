import XCTest
@testable import Baupilot

/// docs/ux-review-feedback.md FB-17, FB-18, FB-19 (iOS): field rules, failure texts, sync texts and the empty costs.
final class FeedbackTests: XCTestCase {
    // MARK: - FB-18c field rules

    func testRequiredEmailAndPassword() {
        XCTAssertEqual(FieldRules.required("  ", FieldRules.Copy.projectName), "Bitte geben Sie einen Namen ein.")
        XCTAssertNil(FieldRules.required("Haus", FieldRules.Copy.projectName))
        XCTAssertEqual(FieldRules.email(""), "Bitte geben Sie eine gültige E-Mail-Adresse ein.")
        XCTAssertEqual(FieldRules.email("max@beispiel"), FieldRules.Copy.email)
        XCTAssertNil(FieldRules.email(" max@beispiel.de "))
        XCTAssertNil(FieldRules.email("", optional: true), "Firma: the e-mail may stay empty")
        XCTAssertEqual(FieldRules.email("kein", optional: true), FieldRules.Copy.email)
        XCTAssertEqual(FieldRules.password("1234567"), "Mindestens 8 Zeichen.")
        XCTAssertNil(FieldRules.password("12345678"))
        XCTAssertEqual(FieldRules.name(first: " ", last: ""), "Bitte geben Sie Ihren Namen ein.")
        XCTAssertNil(FieldRules.name(first: "", last: "Mustermann"))
    }

    func testAmountsSharesAndDates() {
        XCTAssertEqual(FieldRules.amount(""), "Bitte geben Sie einen Betrag ein.")
        XCTAssertEqual(FieldRules.amount("12,3,4"), "Bitte geben Sie einen Betrag wie 1.250,00 ein.")
        XCTAssertNil(FieldRules.amount("1.250,00"))
        XCTAssertNil(FieldRules.amount("", optional: true), "Budget: empty is 0 €")
        XCTAssertEqual(FieldRules.amount("abc", optional: true), FieldRules.Copy.amount)
        XCTAssertEqual(FieldRules.share(""), "Bitte geben Sie einen Anteil ein.")
        XCTAssertEqual(FieldRules.share("x"), "Bitte geben Sie einen Anteil wie 30 % ein.")
        XCTAssertNil(FieldRules.share("30 %"))
        XCTAssertEqual(FieldRules.date(""), "Bitte wählen Sie ein Datum.")
        XCTAssertNil(FieldRules.date("12.12.2026"))
    }

    /// FB-18b: an error shows after the field was left or after „Sichern“; the first faulty field is named.
    @MainActor
    func testFieldChecksShowAfterLeavingOrSaving() {
        var checks = FieldChecks()
        let errors: FieldErrors = [("a", nil), ("b", "B fehlt"), ("c", "C fehlt")]
        XCTAssertNil(checks.error("b", in: errors))
        checks.leave("c")
        XCTAssertEqual(checks.error("c", in: errors), "C fehlt")
        XCTAssertNil(checks.error("b", in: errors))
        XCTAssertEqual(checks.submit(errors), "b")
        XCTAssertEqual(checks.error("b", in: errors), "B fehlt")
        XCTAssertNil(checks.error("a", in: errors))
        XCTAssertNil(checks.submit([("a", nil)]))
        var saved = false
        var focused: String?
        checks.check(errors, focus: { focused = $0 }) { saved = true }
        XCTAssertFalse(saved)
        XCTAssertEqual(focused, "b")
        checks.check([("a", nil)], focus: { focused = $0 }) { saved = true }
        XCTAssertTrue(saved)
    }

    // MARK: - FB-18d failure texts

    func testFailureTexts() {
        XCTAssertEqual(FailureTexts.of(RemoteError.offline), .offline)
        XCTAssertEqual(FailureTexts.of(URLError(.notConnectedToInternet)), .offline)
        XCTAssertEqual(FailureTexts.of(RemoteError.classify(status: 503, type: nil)), .serverDown)
        XCTAssertEqual(FailureTexts.of(RemoteError.classify(status: 408, type: nil)), .serverDown)
        XCTAssertNil(FailureTexts.of(RemoteError.classify(status: 429, type: nil)), "429 keeps its message")
        XCTAssertNil(FailureTexts.of(RemoteError.classify(status: 404, type: "table_not_found")))
        XCTAssertEqual(FailureTexts.of(RemoteError.forbidden), .forbidden)
        XCTAssertEqual(FailureTexts.of(RemoteError.classify(status: 401, type: "user_unauthorized")), .forbidden)
        XCTAssertEqual(FailureTexts.of(RemoteError.auth), .sessionExpired)
        XCTAssertNil(FailureTexts.of(RemoteError.permanent("x")))
        XCTAssertEqual(FailureTexts.of(AuthError.offline), .offline)
        XCTAssertEqual(FailureTexts.of(AuthError.serverDown), .serverDown)
        XCTAssertNil(FailureTexts.of(AuthError.invalidCredentials))
        XCTAssertEqual(FailureTexts.of(AppwriteAuth.Failure(status: nil, type: nil, offline: true)), .offline)
        XCTAssertEqual(FailureTexts.of(AppwriteAuth.Failure(status: 500, type: nil, offline: false)), .serverDown)
        XCTAssertEqual(FailureTexts.of(AppwriteAuth.Failure(status: 401, type: nil, offline: false)), .sessionExpired)
        XCTAssertNil(FailureTexts.of(AppwriteAuth.Failure(status: 400, type: nil, offline: false)))
        XCTAssertNil(FailureTexts.of(CocoaError(.fileWriteUnknown)))
    }

    /// „Passwort ändern“: 401 is the wrong current password there.
    func testPasswordChangeOnlyNamesNetworkAndServer() {
        XCTAssertNil(FailureTexts.network(AppwriteAuth.Failure(status: 401, type: nil, offline: false)))
        XCTAssertNil(FailureTexts.network(AppwriteAuth.Failure(status: 403, type: nil, offline: false)))
        XCTAssertEqual(FailureTexts.network(AppwriteAuth.Failure(status: nil, type: nil, offline: true)), .offline)
        XCTAssertEqual(FailureTexts.network(AppwriteAuth.Failure(status: 502, type: nil, offline: false)), .serverDown)
    }

    // MARK: - FB-17 sync texts

    func testBannerTexts() {
        XCTAssertEqual(
            SyncText.banner(offline: true, pending: 3), "Offline. 3 Änderungen werden gesendet, sobald Sie wieder Netz haben.")
        XCTAssertEqual(
            SyncText.banner(offline: true, pending: 1), "Offline. 1 Änderung wird gesendet, sobald Sie wieder Netz haben.")
        XCTAssertEqual(SyncText.banner(offline: true, pending: 0), "Offline. Änderungen werden gesendet, sobald Sie wieder Netz haben.")
        // docs/ux-review-2-erster-start.md ES-8: failed changes only online and when nothing waits.
        XCTAssertEqual(SyncText.banner(offline: false, pending: 0, failed: 2), "2 Änderungen konnten nicht gesendet werden.")
        XCTAssertEqual(SyncText.banner(offline: false, pending: 0, failed: 1), "1 Änderung konnte nicht gesendet werden.")
        XCTAssertEqual(SyncText.banner(offline: false, pending: 1, failed: 2), "1 Änderung wird gesendet …")
        XCTAssertEqual(
            SyncText.banner(offline: true, pending: 0, failed: 2), "Offline. Änderungen werden gesendet, sobald Sie wieder Netz haben.")
        XCTAssertNil(SyncText.banner(offline: false, pending: 0, failed: 0))
        XCTAssertTrue(SyncStatus(offline: false, pending: 0, lastSyncAt: nil, failed: 1).showsFailed)
        XCTAssertFalse(SyncStatus(offline: false, pending: 1, lastSyncAt: nil, failed: 1).showsFailed)
        XCTAssertEqual(SyncText.banner(offline: false, pending: 3), "3 Änderungen werden gesendet …")
        XCTAssertEqual(SyncText.banner(offline: false, pending: 1), "1 Änderung wird gesendet …")
        XCTAssertNil(SyncText.banner(offline: false, pending: 0))
    }

    func testLastSyncThresholds() throws {
        let berlin = try XCTUnwrap(TimeZone(identifier: "Europe/Berlin"))
        let at = Date(timeIntervalSince1970: 1_798_133_400)  // 24.12.2026 18:30 Berlin
        func text(_ seconds: TimeInterval) -> String { SyncText.lastSync(at, now: at.addingTimeInterval(seconds), timeZone: berlin) }
        XCTAssertEqual(SyncText.lastSync(nil, now: at), "Noch nicht synchronisiert")
        XCTAssertEqual(text(0), "Zuletzt synchronisiert gerade eben")
        XCTAssertEqual(text(59), "Zuletzt synchronisiert gerade eben")
        XCTAssertEqual(text(-30), "Zuletzt synchronisiert gerade eben", "a clock running backwards")
        XCTAssertEqual(text(60), "Zuletzt synchronisiert vor 1 Min.")
        XCTAssertEqual(text(5 * 60 + 30), "Zuletzt synchronisiert vor 5 Min.")
        XCTAssertEqual(text(3599), "Zuletzt synchronisiert vor 59 Min.")
        XCTAssertEqual(text(3600), "Zuletzt synchronisiert vor 1 Std.")
        XCTAssertEqual(text(2 * 3600 + 59 * 60), "Zuletzt synchronisiert vor 2 Std.")
        XCTAssertEqual(text(86_399), "Zuletzt synchronisiert vor 23 Std.")
        XCTAssertEqual(text(86_400), "Zuletzt synchronisiert am 24.12. um 18:30")
    }

    // MARK: - FB-19e

    func testCostsAreEmptyOnlyWithoutAnything() {
        let missing = TradeCost(
            tradeId: "t", name: "Rohbau", kind: .missing, cents: nil, offerCents: nil, offerFirm: nil, offerAwarded: false,
            pricedOffers: 0)
        let priced = TradeCost(
            tradeId: "t", name: "Rohbau", kind: .forecast, cents: 100, offerCents: 100, offerFirm: "F", offerAwarded: false,
            pricedOffers: 1)
        func summary(_ trades: [TradeCost], budget: BudgetRecord? = nil) -> CostSummary {
            CostSummary(trades: trades, expenses: [], paidCents: 0, openCents: 0, cheapestCents: 0, budget: budget, extraCents: 0)
        }
        XCTAssertTrue(summary([missing]).isEmpty)
        XCTAssertTrue(summary([missing], budget: BudgetRecord(ownCents: 0, loanCents: 0, otherCents: 0)).isEmpty)
        XCTAssertFalse(summary([missing], budget: BudgetRecord(ownCents: 1, loanCents: 0, otherCents: 0)).isEmpty)
        XCTAssertFalse(summary([priced]).isEmpty)
    }
}
