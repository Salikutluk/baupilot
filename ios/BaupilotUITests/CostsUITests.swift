import XCTest

/// docs/kosten-endpreis.md: in a created project the sign-off asks for the final price, and Kosten takes expenses and the
/// budget (through the real `RootActions`; Android: CostsUiTest).
@MainActor
final class CostsUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func element(_ identifier: String) -> XCUIElement { app.descendants(matching: .any)[identifier].firstMatch }

    private func labelled(_ identifier: String, _ label: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier == %@ AND label == %@", identifier, label)).firstMatch
    }

    /// A save shows its toast at once; the screens show the new numbers with the next reload (M9 F3, up to about a
    /// second later, longer on a busy machine). Wait for the value instead of reading the label right after the toast.
    private func shows(_ identifier: String, _ text: String, line: UInt = #line) {
        let match = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ AND label CONTAINS %@", identifier, text)).firstMatch
        XCTAssertTrue(
            match.waitForExistence(timeout: 10), "\(identifier): \(element(identifier).label), expected \(text)", line: line)
    }

    private func tap(_ identifier: String, line: UInt = #line) {
        XCTAssertTrue(element(identifier).waitForExistence(timeout: 10), identifier, line: line)
        element(identifier).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    private func type(_ identifier: String, _ text: String, line: UInt = #line) {
        tap(identifier, line: line)
        element(identifier).typeText(text)
    }

    private func label(_ text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    /// docs/ux-review-2-scannen.md SC-4/SC-5: a receipt (the probe's PDF) is saved with its expense, opens without
    /// „Rechnung prüfen“, and „Beleg entfernen“ only unlinks it: the document stays under Dokumente.
    func testAReceiptIsSavedWithItsExpenseAndRemovingItKeepsTheDocument() {
        app.launchArguments = ["-BaupilotProbe", "-BaupilotOwnProject", "-BaupilotScreen", "Home"]
        app.launch()
        tap("home.costs")
        tap("costs.add")
        // The receipt first: the keyboard of the amount field covers its row.
        tap("expense.receipt.add")
        XCTAssertTrue(labelled("expense.receipt.open", "Beleg ansehen, probe.pdf").waitForExistence(timeout: 10))
        type("costs.expense.field.0", "Silikon")
        type("costs.expense.field.2", "42,15")
        tap("costs.expense.save")
        XCTAssertTrue(app.staticTexts["Ausgabe gesichert."].waitForExistence(timeout: 10))

        let row = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'costs.expense.expense_'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        XCTAssertTrue(labelled("expense.receipt.open", "Beleg ansehen, Beleg · Silikon").waitForExistence(timeout: 10))
        tap("expense.receipt.open")
        XCTAssertTrue(element("nav.back").waitForExistence(timeout: 10))
        XCTAssertFalse(element("pdf.invoice").exists)
        tap("nav.back")
        tap("expense.receipt.remove")
        XCTAssertTrue(element("expense.receipt.add").waitForExistence(timeout: 10))
        tap("costs.expense.save")
        XCTAssertTrue(app.staticTexts["Ausgabe gesichert."].waitForExistence(timeout: 10))
        row.tap()
        XCTAssertTrue(element("expense.receipt.add").waitForExistence(timeout: 10))
        tap("m10.cancel")

        for _ in 0..<5 where !element("tab.documents").exists { tap("nav.back") }
        tap("tab.documents")
        XCTAssertTrue(label("Beleg · Silikon").waitForExistence(timeout: 10))
    }

    func testFinalPriceExpenseAndBudget() {
        app.launchArguments = ["-BaupilotProbe", "-BaupilotOwnProject", "-BaupilotScreen", "AbnGewerke"]
        app.launch()

        // Sign off Erdarbeiten, then enter its final price.
        tap("inspections.trade.earthworks")
        tap("project.inspection.pit")
        tap("ph.AbnPruefung.ok")
        tap("step.defect")
        tap("defect.save")
        tap("project.inspection.sign")
        let owner = element("sign.owner")
        XCTAssertTrue(owner.waitForExistence(timeout: 10))
        owner.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.5))
            .press(forDuration: 0.1, thenDragTo: owner.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.6)))
        tap("sign.finish")
        tap("review.finish")
        type("costs.finalPrice.field", "15.380,00 €")
        tap("costs.finalPrice.save")
        XCTAssertTrue(app.staticTexts["Endpreis gesichert."].waitForExistence(timeout: 10))

        // Übersicht → Kosten: the final price counts as paid; an expense adds to it.
        for _ in 0..<5 where !element("tab.home").exists { tap("nav.back") }
        tap("tab.home")
        tap("home.costs")
        XCTAssertTrue(element("costs.trade.earthworks").waitForExistence(timeout: 10))
        XCTAssertTrue(element("costs.trade.earthworks").label.contains("15.380 €"))
        tap("costs.add")
        type("costs.expense.field.0", "Silikon")
        type("costs.expense.field.1", "OBI")
        type("costs.expense.field.2", "42,15")
        // UX-5: the date opens the system picker; the date is required, so there is no „Entfernen“.
        tap("costs.expense.field.3")
        XCTAssertTrue(element("date.ok").waitForExistence(timeout: 10))
        XCTAssertFalse(element("date.remove").exists)
        tap("date.ok")
        XCTAssertTrue(element("costs.expense.field.3").waitForExistence(timeout: 10))
        tap("costs.expense.save")
        XCTAssertTrue(app.staticTexts["Ausgabe gesichert."].waitForExistence(timeout: 10))
        XCTAssertTrue(label("15.422 €").waitForExistence(timeout: 10))

        // docs/finanzierung.md: „Finanzierung eintragen“, two Geldquellen: 250.000 + 442.000 = 692.000 €.
        tap("costs.budget")
        addFunding(kind: 0, amount: "250.000")
        addFunding(kind: nil, amount: "442.000")
        shows("funding.committed", "692.000 €")
        XCTAssertTrue(label("Eigenkapital 250.000 € · Darlehen 442.000 €").waitForExistence(timeout: 10))
        // A coordinate tap like `tap(_:)`: the probe log overlay lies over the back button and makes it „not hittable“.
        tap("nav.back")
        XCTAssertTrue(label("676.578 €").waitForExistence(timeout: 10))
    }

    /// Screen 64: `kind` the index of an „Art“ chip (`nil`: the default Bankdarlehen), the first suggestion as title.
    private func addFunding(kind: Int?, amount: String, line: UInt = #line) {
        tap("funding.add", line: line)
        if let kind { tap("funding.kind.\(kind)", line: line) }
        tap("funding.chip.0", line: line)
        type("funding.amount", amount, line: line)
        tap("funding.save", line: line)
        XCTAssertTrue(app.staticTexts["Geldquelle gesichert."].waitForExistence(timeout: 10), line: line)
    }

    /// docs/finanzierung.md: in the demo a second loan raises „Zugesagt“ and „Noch nicht abgerufen“; deleting it
    /// restores both. „Noch nicht abgerufen“ is 442.000 € of loans less the 7.360 € the demo's „Material geliefert“
    /// took from the Sparkasse (docs/rechnungen.md RE-D7): 434.640 €, with 50.000 € more 484.640 €.
    func testFundingSourceIsAddedAndDeleted() {
        app.launchArguments = ["-BaupilotProbe", "-BaupilotScreen", "Home"]
        app.launch()

        tap("home.costs")
        XCTAssertTrue(element("costs.buffer").waitForExistence(timeout: 10))
        XCTAssertTrue(element("costs.buffer").label.contains("405.052 €"))
        XCTAssertTrue(element("costs.withPlanned").label.contains("425.052 €"))
        tap("costs.budget")
        XCTAssertTrue(element("funding.notDrawn").label.contains("434.640 €"))
        tap("funding.add")
        tap("funding.chip.1")
        type("funding.amount", "50.000")
        tap("funding.save")
        XCTAssertTrue(app.staticTexts["Geldquelle gesichert."].waitForExistence(timeout: 10))
        shows("funding.committed", "742.000 €")
        shows("funding.notDrawn", "484.640 €")

        let row = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", "funding.row.funding_")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        tap("funding.delete")
        XCTAssertTrue(app.staticTexts["Geldquelle gelöscht."].waitForExistence(timeout: 10))
        shows("funding.committed", "692.000 €")
        shows("funding.notDrawn", "434.640 €")
    }

    /// docs/eigenleistung.md: the menu marks the trade as Eigenleistung; its material counts in Kosten.
    func testSelfPerformedTradeCountsItsMaterial() {
        app.launchArguments = ["-BaupilotProbe", "-BaupilotOwnProject", "-BaupilotScreen", "Gewerk"]
        app.launch()

        tap("ph.Gewerk.more")
        tap("trade.menu.eigenleistung")
        type("self.estimate", "5.000")
        tap("self.save")
        XCTAssertTrue(app.staticTexts["Eigenleistung gesichert."].waitForExistence(timeout: 10))

        // Screen 58: „Material hinzufügen“ opens „Ausgabe“ with the trade set.
        tap("self.material.add")
        type("costs.expense.field.0", "Kies")
        type("costs.expense.field.2", "120,00")
        XCTAssertTrue(element("costs.expense.trade").label.contains("Estrich"))
        tap("costs.expense.save")
        XCTAssertTrue(app.staticTexts["Ausgabe gesichert."].waitForExistence(timeout: 10))
        XCTAssertTrue(label("120,00 €").waitForExistence(timeout: 10))
        XCTAssertTrue(label("2 % von 5.000 €").exists)

        tap("ph.Gewerk.more")
        XCTAssertTrue(app.buttons["Eigenleistung bearbeiten"].waitForExistence(timeout: 10))
    }

    /// docs/abschlagszahlungen.md: a paid installment moves money from „Noch offen“ to „Bezahlt“ (Android: CostsUiTest).
    func testPaidInstallmentMovesMoneyFromOpenToPaid() {
        app.launchArguments = ["-BaupilotProbe", "-BaupilotScreen", "Home"]
        app.launch()

        tap("home.costs")
        // Fenster & Türen sits below the fold.
        XCTAssertTrue(element("costs.trade.earthworks").waitForExistence(timeout: 10))
        app.swipeUp()
        tap("costs.trade.windows")
        XCTAssertTrue(labelled("payments.paid", "25.760 €").waitForExistence(timeout: 10))
        tap("payments.add")
        tap("payment.chip.2")
        type("payment.value", "10")
        XCTAssertTrue(element("payment.converted").label.contains("3.680 €"))
        XCTAssertTrue(element("payment.over").label.contains("110 %"))
        // Since „Fällig am“ (docs/ux-review-2-felder.md FE-4) the switch sits under the keyboard: dragging the form
        // puts the keyboard away.
        let paid = app.switches["payment.paid"]
        if !paid.isHittable { app.swipeDown() }
        paid.tap()
        tap("payment.save")
        XCTAssertTrue(app.staticTexts["Abschlag gesichert."].waitForExistence(timeout: 10))
        // The toast does not wait for a tap, so wait for the list to show the new sum.
        XCTAssertTrue(labelled("payments.paid", "29.440 €").waitForExistence(timeout: 10))
        XCTAssertEqual(element("payments.open").label, "7.360 €")
        XCTAssertTrue(element("payments.planned").label.contains("110 %"))

        // Edit it again and delete it.
        let row = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", "payments.row.payment_")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        tap("payment.delete")
        // UX-8: deleting asks first.
        XCTAssertTrue(app.alerts.staticTexts["Abschlag löschen?"].waitForExistence(timeout: 10))
        app.alerts.buttons["Löschen"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Abschlag gelöscht."].waitForExistence(timeout: 10))
        XCTAssertTrue(labelled("payments.paid", "25.760 €").waitForExistence(timeout: 10))
    }
}
