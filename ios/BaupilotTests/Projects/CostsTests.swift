import XCTest
@testable import Baupilot

/// docs/kosten-endpreis.md: the cost rules, the demo's numbers and the writes (Android: CostModelTest, CostWritesTest).
@MainActor
final class CostsTests: XCTestCase {
    private let pid = "pnew"
    private let now = Date(timeIntervalSince1970: 1_797_584_400)

    private func seeded() async throws -> (LocalStore, LocalProjects, LocalRepository) {
        let data = try Data(contentsOf: XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json")))
        let store = try LocalStore.make(inMemory: true, url: nil)
        try await store.seedIfNeeded(fixture: data)
        let stamps = StampClock(deviceId: "device", now: { [now] in now }, maxSeen: 0, last: 0)
        let repository = LocalRepository(store: store, fixture: data, clock: { [now] in now })
        return (store, LocalProjects(store: store, stamps: stamps, fixture: data), repository)
    }

    private func created() async throws -> (LocalStore, LocalProjects, LocalRepository) {
        let (store, projects, repository) = try await seeded()
        try await projects.create(
            projectId: pid, project: NewProject(name: "Haus", address: "Weg 1", constructionStart: "März 2026", construction: "Massiv"),
            userId: "user", role: "bauherr", owner: nil)
        return (store, projects, repository)
    }

    /// IosKosten.dc.html (docs/abschlagszahlungen.md): 202.520 / 32.640 / 48.700 / 3.087 €, forecast 286.948 €, buffer 405.052 €,
    /// 3.230 € more.
    private func assertDemo(_ summary: CostSummary, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(CostModel.sum(summary.paidCents), "202.520 €", file: file, line: line)
        XCTAssertEqual(CostModel.sum(summary.openCents), "32.640 €", file: file, line: line)
        XCTAssertEqual(CostModel.sum(summary.cheapestCents), "48.700 €", file: file, line: line)
        XCTAssertEqual(CostModel.sum(summary.selfOpenCents), "3.087 €", file: file, line: line)
        XCTAssertEqual(CostModel.sum(summary.forecastCents), "286.948 €", file: file, line: line)
        XCTAssertEqual(summary.committedCents, 69_200_000, file: file, line: line)
        XCTAssertEqual(summary.bufferCents.map(CostModel.sum), "405.052 €", file: file, line: line)
        XCTAssertEqual(CostModel.sum(summary.extraCents), "3.230 €", file: file, line: line)
        XCTAssertEqual(summary.missing, ["Fliesen", "Außenanlagen"], file: file, line: line)
        XCTAssertEqual(summary.expenses.map(\.title).first, "Wandfarbe weiß, 30 l", file: file, line: line)
    }

    func testDemoNumbersFromTheFixtureAndFromTheSeededStore() async throws {
        assertDemo(CostModel.summary(try await MockRepository.bundled().costInputs()))
        let (_, _, repository) = try await seeded()
        assertDemo(CostModel.summary(try await repository.costInputs()))
        let data = try await AppData.load(from: MockRepository.bundled())
        // KO-A4: the Übersicht label is computed and equals the fixture's text.
        XCTAssertEqual(CostCopy.paidLabel(data.costs.paidCents), "202.520 € bezahlt")
        XCTAssertFalse(data.realProject)
    }

    func testKindsOfTheDemoTrades() async throws {
        let summary = CostModel.summary(try await MockRepository.bundled().costInputs())
        let byId = Dictionary(uniqueKeysWithValues: summary.trades.map { ($0.tradeId, $0) })
        XCTAssertEqual(byId["earthworks"]?.kind, .paid)
        XCTAssertEqual(byId["earthworks"]?.deltaCents.map(CostModel.delta), "+1.180 €")
        XCTAssertEqual(byId["windows"]?.kind, .open)
        XCTAssertEqual(byId["windows"].map(FinalPriceModel.of)?.from, "Vorbefüllt aus dem Auftrag: 36.800 €")
        // docs/abschlagszahlungen.md: 2 of 3 installments paid (70 %), Rohbau's five with its final price.
        XCTAssertEqual(byId["windows"]?.paidInstallmentsCents, 2_576_000)
        XCTAssertEqual(byId["windows"]?.openRestCents, 1_104_000)
        XCTAssertEqual(byId["windows"].map { wholePercent($0.paidBp) }, "70 %")
        XCTAssertEqual(byId["windows"].map { wholePercent($0.plannedBp) }, "100 %")
        XCTAssertEqual(byId["windows"].map(FinalPriceModel.of)?.paidInstallments, 2)
        XCTAssertEqual(byId["shell"]?.payments.count, 5)
        XCTAssertEqual(byId["shell"]?.openRestCents, 0)
        XCTAssertEqual(byId["plumbing"]?.kind, .forecast)
        XCTAssertEqual(byId["plumbing"]?.pricedOffers, 2)
        XCTAssertEqual(byId["tiles"]?.kind, .missing)
        // docs/eigenleistung.md: Maler is an Eigenleistung, 412,80 € of 3.500 € bought.
        XCTAssertEqual(byId["painting"]?.kind, .selfPerformed)
        XCTAssertEqual(byId["painting"]?.materialCents, 41_280)
        XCTAssertEqual(byId["painting"]?.cents, 350_000)
        XCTAssertEqual(byId["painting"].map { CostCopy.subSelf(CostModel.exact($0.materialCents), $0.estimateCents.map(CostCopy.estimate)) },
                       "Material 412,80 € von geschätzt 3.500 €")
    }

    /// docs/eigenleistung.md: only the material counts; above the estimate the material is the value, nothing stays open.
    func testSelfTradeCountsOnlyItsMaterial() async throws {
        let trades = try await MockRepository.bundled().trades()
        let trade = try XCTUnwrap(trades.first { $0.id == "painting" })
        func summary(estimate: Int64?, material: Int64) -> CostSummary {
            CostModel.summary(CostInputs(
                trades: [trade], offers: [], awardedOfferIds: [], finalPrices: [:],
                expenses: material == 0 ? [] : [ExpenseRecord(id: "e", title: "Farbe", vendor: nil, amountCents: material, date: "2026-12-01", tradeId: "painting")],
                budget: nil, selfTrades: ["painting": estimate]))
        }
        let open = summary(estimate: 100_000, material: 30_000)
        XCTAssertEqual(open.selfOpenCents, 70_000)
        XCTAssertEqual(open.paidCents, 30_000)
        XCTAssertEqual(open.forecastCents, 100_000)
        XCTAssertTrue(open.missing.isEmpty)
        let over = summary(estimate: 100_000, material: 120_000)
        XCTAssertEqual(over.selfOpenCents, 0)
        XCTAssertEqual(over.trades.first?.cents, 120_000)
        let none = summary(estimate: nil, material: 0)
        XCTAssertEqual(none.trades.first?.kind, .selfPerformed)
        XCTAssertEqual(none.forecastCents, 0)
    }

    func testSelfPerformedIsStoredAndCanBeUndone() async throws {
        let (store, projects, repository) = try await created()
        let stored = try await projects.setSelfPerformed(projectId: pid, tradeId: "painting", selfPerformed: true, estimateCents: 350_000)
        XCTAssertTrue(stored)
        var record = try await store.tradeRecord(projectId: pid, tradeId: "painting")
        var fields = try XCTUnwrap(record).fields
        XCTAssertEqual(fields["selfPerformed"], .bool(true))
        XCTAssertEqual(fields["materialEstimateCents"], .int(350_000))
        var inputs = try await repository.costInputs()
        XCTAssertEqual(inputs.selfTrades["painting"], .some(350_000))
        let ops = try await store.outbox()
        XCTAssertTrue(ops.contains { $0.table == "trades" && $0.rowId == "pnew.painting" })

        let undone = try await projects.setSelfPerformed(projectId: pid, tradeId: "painting", selfPerformed: false, estimateCents: 1)
        XCTAssertTrue(undone)
        record = try await store.tradeRecord(projectId: pid, tradeId: "painting")
        fields = try XCTUnwrap(record).fields
        XCTAssertEqual(fields["selfPerformed"], .bool(false))
        XCTAssertEqual(fields["materialEstimateCents"], .null)
        inputs = try await repository.costInputs()
        XCTAssertNil(inputs.selfTrades["painting"])
        let unknown = try await projects.setSelfPerformed(projectId: pid, tradeId: "nope", selfPerformed: true, estimateCents: nil)
        XCTAssertFalse(unknown)
    }

    func testParsingAndFormatting() {
        XCTAssertEqual(CostModel.parseInput("86,40 €"), 8640)
        XCTAssertEqual(CostModel.parseInput(" 1.234,5 "), 123_450)
        XCTAssertEqual(CostModel.parseInput("15.380,00 €"), 1_538_000)
        XCTAssertNil(CostModel.parseInput("viel"))
        XCTAssertEqual(CostModel.exact(8640), "86,40 €")
        XCTAssertEqual(CostModel.sum(-35_000), "−350 €")
        XCTAssertEqual(CostModel.delta(0), "±0 €")
        XCTAssertEqual(CostModel.isoDate("1.2.2026"), "2026-02-01")
        XCTAssertNil(CostModel.isoDate("31.02.2026"))
        XCTAssertEqual(CostModel.date("2026-12-12"), "12.12.2026")
        XCTAssertEqual(RootActions.isoDay(now), "2026-12-18")
    }

    func testANewProjectHasNoCostsAndTakesAFinalPrice() async throws {
        let (store, projects, repository) = try await created()
        let empty = CostModel.summary(try await repository.costInputs())
        XCTAssertEqual(empty.paidCents, 0)
        XCTAssertNil(empty.budget)
        XCTAssertTrue(empty.trades.allSatisfy { $0.kind == .missing })

        let stored = try await projects.setFinalPrice(projectId: pid, tradeId: "windows", cents: 3_745_000, today: "2026-12-18")
        XCTAssertTrue(stored)
        let record = try await store.tradeRecord(projectId: pid, tradeId: "windows")
        let fields = try XCTUnwrap(record).fields
        XCTAssertEqual(fields["finalPriceCents"], .int(3_745_000))
        XCTAssertEqual(fields["finalPriceAt"], .string("2026-12-18"))
        let summary = CostModel.summary(try await repository.costInputs())
        XCTAssertEqual(summary.paidCents, 3_745_000)
        XCTAssertEqual(summary.trades.first { $0.tradeId == "windows" }?.kind, .paid)
        let ops = try await store.outbox()
        XCTAssertTrue(ops.contains { $0.table == "trades" && $0.rowId == "pnew.windows" })

        let cleared = try await projects.setFinalPrice(projectId: pid, tradeId: "windows", cents: nil, today: "2026-12-18")
        XCTAssertTrue(cleared)
        let afterClear = try await repository.costInputs()
        XCTAssertEqual(CostModel.summary(afterClear).paidCents, 0)
        let unknown = try await projects.setFinalPrice(projectId: pid, tradeId: "nope", cents: 1, today: "2026-12-18")
        XCTAssertFalse(unknown)
    }

    func testExpensesAreAddedEditedAndDeleted() async throws {
        let (store, projects, repository) = try await created()
        let new = ExpenseRecord(id: "", title: "Silikon", vendor: "OBI", amountCents: 4215, date: "2026-12-12", tradeId: "tiles")
        let added = try await projects.saveExpense(projectId: pid, expense: new, userId: "user")
        let id = try XCTUnwrap(added)
        var expenses = try await repository.costInputs().expenses
        XCTAssertEqual(expenses.map(\.id), [id])
        XCTAssertEqual(expenses.first?.vendor, "OBI")

        let edited = ExpenseRecord(id: id, title: "Silikon", vendor: nil, amountCents: 5000, date: "2026-12-13", tradeId: nil)
        let saved = try await projects.saveExpense(projectId: pid, expense: edited, userId: "user")
        XCTAssertEqual(saved, id)
        expenses = try await repository.costInputs().expenses
        XCTAssertEqual(expenses, [edited])

        let deleted = try await projects.deleteExpense(projectId: pid, expenseId: id)
        XCTAssertTrue(deleted)
        let left = try await repository.costInputs().expenses
        XCTAssertTrue(left.isEmpty)
        let tombstone = try await store.records(projectId: pid, table: .expenses)
        XCTAssertEqual(tombstone.map(\.deleted), [true])
        let gone = try await projects.deleteExpense(projectId: pid, expenseId: id)
        XCTAssertFalse(gone)
    }

    func testInstallmentsMovePaidMoneyOutOfOpen() async throws {
        // The demo's Fenster & Türen alone: awarded 36.800 €.
        var inputs = try await MockRepository.bundled().costInputs()
        inputs.trades = inputs.trades.filter { $0.id == "windows" }
        inputs.payments = []
        let before = CostModel.summary(inputs)
        XCTAssertEqual(before.openCents, 3_680_000)
        inputs.payments = [
            PaymentRecord(id: "a", tradeId: "windows", title: "A", percentBp: 3000, paidAt: "2026-10-02"),
            PaymentRecord(id: "b", tradeId: "windows", title: "B", amountCents: 368_000, paidAt: "2026-11-02"),
            PaymentRecord(id: "c", tradeId: "windows", title: "C", percentBp: 6000),
        ]
        let after = CostModel.summary(inputs)
        XCTAssertEqual(after.paidCents - before.paidCents, 1_472_000)
        XCTAssertEqual(after.openCents, 2_208_000)
        XCTAssertEqual(after.forecastCents, before.forecastCents)
        XCTAssertEqual(after.trades.first?.plannedBp, 10_000)
        // With a final price only the final price counts.
        inputs.finalPrices = ["windows": 3_745_000]
        XCTAssertEqual(CostModel.summary(inputs).paidCents - before.paidCents, 3_745_000)
        XCTAssertEqual(CostModel.summary(inputs).openCents, 0)
        // Without an award the installments do not count (AZ-A10).
        inputs.finalPrices = [:]
        inputs.awardedOfferIds = []
        XCTAssertEqual(CostModel.summary(inputs).paidCents, before.paidCents)
        XCTAssertEqual(CostModel.summary(inputs).trades.first?.payments.isEmpty, true)
    }

    func testPercentTextsRoundTrip() {
        XCTAssertEqual(CostModel.percent(4000), "40 %")
        XCTAssertEqual(CostModel.percent(1250), "12,5 %")
        XCTAssertEqual(CostModel.parsePercent("40 %"), 4000)
        XCTAssertEqual(CostModel.parsePercent(" 12,5"), 1250)
        XCTAssertNil(CostModel.parsePercent("0"))
        XCTAssertNil(CostModel.parsePercent("viel"))
        XCTAssertEqual(wholePercent(6950), "70 %")
        XCTAssertEqual(PaymentRecord(id: "", tradeId: "", title: "", percentBp: 3333).cents(1_000_001), 333_300)
    }

    func testPaymentsAreAddedEditedAndDeleted() async throws {
        let (store, projects, repository) = try await created()
        let new = PaymentRecord(id: "", tradeId: "windows", title: "Anzahlung", percentBp: 3000)
        let added = try await projects.savePayment(projectId: pid, payment: new, userId: "user")
        let id = try XCTUnwrap(added)
        XCTAssertTrue(id.hasPrefix("pm_") && id.count <= 36)
        var payments = try await repository.costInputs().payments
        XCTAssertEqual(payments.map(\.id), [id])
        let rows = try await store.records(projectId: pid, table: .payments)
        XCTAssertEqual(rows.first?.fields["createdBy"], .string("user"))

        // FE-4: the due date is stored with the installment.
        let edited = PaymentRecord(
            id: id, tradeId: "windows", title: "Anzahlung", amountCents: 500_000, paidAt: "2026-12-18", dueDate: "2026-12-20")
        let saved = try await projects.savePayment(projectId: pid, payment: edited, userId: "user")
        XCTAssertEqual(saved, id)
        payments = try await repository.costInputs().payments
        XCTAssertEqual(payments, [edited])
        let ops = try await store.outbox()
        XCTAssertTrue(ops.contains { $0.table == "payments" && $0.rowId == id })

        let deleted = try await projects.deletePayment(projectId: pid, paymentId: id)
        XCTAssertTrue(deleted)
        let left = try await repository.costInputs().payments
        XCTAssertTrue(left.isEmpty)
        let gone = try await projects.deletePayment(projectId: pid, paymentId: id)
        XCTAssertFalse(gone)
    }

    /// FE-4/FE-5: „fällig am“ in the list for an open installment with a due date; due only when unpaid and not later.
    func testTheDueDateNamesItselfInTheListAndMakesAnInstallmentDue() {
        XCTAssertEqual(CostCopy.paymentSub("30 %", nil, due: "18.12.2026"), "30 % · fällig am 18.12.2026")
        XCTAssertEqual(CostCopy.paymentSub("30 %", "01.12.2026", due: "18.12.2026"), "30 % · bezahlt am 01.12.2026")
        XCTAssertEqual(CostCopy.paymentSub("30 %", nil), "30 % · noch offen")
        let open = PaymentRecord(id: "p", tradeId: "t", title: "", percentBp: 3000, dueDate: "2026-12-18")
        XCTAssertTrue(open.isDue(today: "2026-12-18"))
        XCTAssertFalse(open.isDue(today: "2026-12-17"))
        var paid = open
        paid.paidAt = "2026-12-18"
        XCTAssertFalse(paid.isDue(today: "2026-12-19"))
        XCTAssertFalse(PaymentRecord(id: "p", tradeId: "t", title: "", percentBp: 3000).isDue(today: "2026-12-19"))
    }

    /// RE-I14: an invoice moved to another installment leaves the old one open, without link and split.
    func testMovingAnInvoiceOpensTheInstallmentItLeaves() async throws {
        let (_, projects, repository) = try await created()
        let first = PaymentRecord(
            id: "", tradeId: "windows", title: "Anzahlung", percentBp: 3000, paidAt: "2026-12-18", documentId: "doc1",
            invoiceCents: 1_000_000, splits: [PaymentSplit(fundingId: "own", cents: 500_000), PaymentSplit(fundingId: "bank", cents: 500_000)])
        let firstSaved = try await projects.saveInvoice(
            projectId: pid, documentId: "doc1", payment: first, status: CostCopy.statusPaid, read: nil, finalPriceCents: nil,
            today: "2026-12-18", userId: "user")
        let firstId = try XCTUnwrap(firstSaved)
        let moved = PaymentRecord(id: "", tradeId: "windows", title: "Nachtrag", amountCents: 1_000_000, documentId: "doc1", invoiceCents: 1_000_000)
        let movedSaved = try await projects.saveInvoice(
            projectId: pid, documentId: "doc1", payment: moved, status: CostCopy.statusOpen, read: nil, finalPriceCents: nil,
            today: "2026-12-18", userId: "user")
        let movedId = try XCTUnwrap(movedSaved)
        let payments = try await repository.costInputs().payments
        let left = try XCTUnwrap(payments.first { $0.id == firstId })
        XCTAssertNil(left.paidAt)
        XCTAssertNil(left.documentId)
        XCTAssertNil(left.invoiceCents)
        XCTAssertFalse(left.isSplit)
        XCTAssertEqual(payments.first { $0.id == movedId }?.documentId, "doc1")
    }

    /// RE-I15: the Dokumente meta of an assigned invoice ends in its status.
    func testInvoiceMetaShowsTheStatus() {
        XCTAssertEqual(AppShell.invoiceMeta("Fenster & Türen · 08.12. · offen", paid: true), "Fenster & Türen · 08.12. · bezahlt")
        XCTAssertEqual(AppShell.invoiceMeta("PDF · 18.12.2026", paid: false), "PDF · 18.12.2026 · offen")
        XCTAssertEqual(AppShell.invoiceMeta("", paid: true), "bezahlt")
    }

    // MARK: - docs/finanzierung.md

    private func source(
        _ kind: FundingKind, _ cents: Int64, committed: Bool = true, drawn: Int64? = nil, free: String? = nil, title: String = "Quelle"
    ) -> FundingRecord {
        FundingRecord(id: title, kind: kind.rawValue, title: title, amountCents: cents, committed: committed, drawnCents: drawn, freeUntil: free)
    }

    /// IosKosten / IosBudget: 692.000 € zugesagt, 20.000 € geplant, 434.640 € not drawn, 54.840 € own money left (RE-D7).
    func testFundingOfTheDemo() async throws {
        let (_, _, repository) = try await seeded()
        for inputs in [try await MockRepository.bundled().costInputs(), try await repository.costInputs()] {
            var summary = CostModel.summary(inputs)
            summary.today = "2026-12-23"
            XCTAssertEqual(summary.sources.map(\.id), ["fund-own", "fund-sparkasse", "fund-kfw", "fund-parents"])
            XCTAssertEqual(CostModel.sum(summary.committedCents), "692.000 €")
            XCTAssertEqual(summary.groups, "Eigenkapital 250.000 € · Darlehen 442.000 €")
            XCTAssertEqual(summary.bufferCents.map(CostModel.sum), "405.052 €")
            XCTAssertEqual(summary.withPlannedCents.map(CostModel.sum), "425.052 €")
            XCTAssertEqual(CostModel.sum(summary.plannedCents), "20.000 €")
            XCTAssertEqual(CostModel.sum(summary.notDrawnCents), "434.640 €")
            XCTAssertEqual(CostModel.sum(summary.ownLeftCents), "54.840 €")
            XCTAssertEqual(summary.interestWarnings, ["Ab 15.02.2027 Bereitstellungszinsen für Sparkasse Baudarlehen"])
            XCTAssertFalse(summary.reserveLow)
            XCTAssertFalse(summary.loanNext)
            XCTAssertEqual(summary.sources.map { CostCopy.sourceSub($0) }, ["Zugesagt", "Zugesagt · 3,45 %", "Zugesagt · 1,1 %", "Geplant"])
        }
    }

    func testFundingRules() {
        var summary = CostSummary(trades: [], expenses: [], paidCents: 100_000, openCents: 0, cheapestCents: 0, budget: nil, extraCents: 0)
        summary.today = "2026-12-23"
        XCTAssertNil(summary.bufferCents)
        XCTAssertFalse(summary.loanNext)
        // Below the forecast: a gap; planned money only in „Mit geplanten Mitteln“.
        summary.sources = [source(.own, 60_000), source(.private, 50_000, committed: false)]
        XCTAssertEqual(summary.bufferCents, -40_000)
        XCTAssertEqual(summary.withPlannedCents, 10_000)
        XCTAssertFalse(summary.reserveLow)
        XCTAssertEqual(summary.groups, "Eigenkapital 600 €")
        // 0 ≤ buffer < 10 %: the reserve hint.
        summary.sources = [source(.own, 105_000)]
        XCTAssertTrue(summary.reserveLow)
        XCTAssertNil(summary.withPlannedCents)
        summary.sources = [source(.own, 110_000)]
        XCTAssertFalse(summary.reserveLow)
        // Own money used up, a loan still to draw.
        summary.sources = [source(.own, 80_000), source(.grant, 10_000), source(.loan, 50_000, drawn: 20_000)]
        XCTAssertEqual(summary.ownLeftCents, 0)
        XCTAssertEqual(summary.notDrawnCents, 30_000)
        XCTAssertTrue(summary.loanNext)
        XCTAssertEqual(summary.groups, "Eigenkapital 800 € · Darlehen 500 € · Weitere 100 €")
        summary.sources = [source(.own, 80_000), source(.loan, 50_000, drawn: 60_000)]
        XCTAssertEqual(summary.notDrawnCents, 0)
        XCTAssertFalse(summary.loanNext)
        // Bereitstellungszinsen: within 60 days or past, only for a committed loan with an undrawn rest.
        summary.sources = [
            source(.loan, 50_000, free: "2027-02-21", title: "A"), source(.kfw, 50_000, free: "2027-02-22", title: "B"),
            source(.kfw, 50_000, free: "2026-12-01", title: "C"), source(.loan, 50_000, drawn: 50_000, free: "2026-12-01", title: "D"),
            source(.loan, 50_000, committed: false, free: "2026-12-01", title: "E"), source(.loan, 50_000, title: "F"),
        ]
        XCTAssertEqual(summary.interestWarnings, [
            "Ab 21.02.2027 Bereitstellungszinsen für A", "Seit 01.12.2026 Bereitstellungszinsen für C",
        ])
        var drawn = source(.loan, 50_000, drawn: 12_000_000)
        drawn.interestBp = 345
        XCTAssertEqual(CostCopy.sourceSub(drawn), "Zugesagt · 3,45 % · 120.000 € ausgezahlt")
        XCTAssertEqual(CostCopy.sourceSub(source(.own, 1, drawn: 5)), "Zugesagt")
        XCTAssertEqual(CostModel.optionalAmount("0 €"), .some(0))
        XCTAssertEqual(CostModel.optionalAmount(" "), .some(nil))
        XCTAssertNil(CostModel.optionalAmount("viel"))
    }

    /// Legacy: the budget row stands in until the first save, which turns it into rows; the row itself stays (FI-D3).
    func testFundingWritesTurnTheBudgetIntoSources() async throws {
        let (store, projects, repository) = try await created()
        let stamps = StampClock(deviceId: "device", now: { [now] in now }, maxSeen: 0, last: 0)
        try await store.saveBudget(
            projectId: pid, budget: BudgetRecord(ownCents: 25_000_000, loanCents: 44_200_000, otherCents: 0), stamp: await stamps.next())
        var summary = CostModel.summary(try await repository.costInputs())
        XCTAssertEqual(summary.sources.map(\.id), ["pnew.funding-own", "pnew.funding-loan"])
        XCTAssertEqual(summary.sources.map(\.title), ["Eigenkapital", "Bankdarlehen"])
        XCTAssertEqual(summary.committedCents, 69_200_000)

        let new = FundingRecord(
            id: "", kind: "loan", title: "Nachfinanzierung", amountCents: 5_000_000, committed: true, interestBp: 410, drawnCents: 0,
            freeUntil: "2027-06-30")
        let added = try await projects.saveFunding(projectId: pid, funding: new, userId: "user")
        let id = try XCTUnwrap(added)
        XCTAssertTrue(id.hasPrefix("fu_") && id.count <= 36)
        summary = CostModel.summary(try await repository.costInputs())
        XCTAssertEqual(summary.sources.map(\.id), ["pnew.funding-own", "pnew.funding-loan", id])
        XCTAssertEqual(summary.committedCents, 74_200_000)
        let budget = try await repository.costInputs().budget
        XCTAssertNil(budget)
        let budgetRow = try await store.records(projectId: pid, table: .budget).first
        XCTAssertEqual(budgetRow?.fields["ownCents"], .int(25_000_000))
        var ops = try await store.outbox()
        XCTAssertEqual(Set(ops.filter { $0.table == "funding" }.map(\.rowId)), ["pnew.funding-own", "pnew.funding-loan", id])
        let rows = try await store.records(projectId: pid, table: .funding)
        XCTAssertEqual(rows.first { $0.id == id }?.fields["createdBy"], .string("user"))
        XCTAssertEqual(rows.first { $0.id == id }?.fields["committed"], .bool(true))

        // An edit to a non-loan kind drops the loan fields.
        var edited = new
        edited.id = id
        edited.kind = "private"
        edited.committed = false
        let saved = try await projects.saveFunding(projectId: pid, funding: edited, userId: "user")
        XCTAssertEqual(saved, id)
        let stored = try await repository.costInputs().funding.first { $0.id == id }
        XCTAssertEqual(stored, FundingRecord(id: id, kind: "private", title: "Nachfinanzierung", amountCents: 5_000_000, committed: false))

        let deleted = try await projects.deleteFunding(projectId: pid, fundingId: "pnew.funding-own", userId: "user")
        XCTAssertTrue(deleted)
        summary = CostModel.summary(try await repository.costInputs())
        XCTAssertEqual(summary.sources.map(\.id), ["pnew.funding-loan", id])
        let gone = try await projects.deleteFunding(projectId: pid, fundingId: "pnew.funding-own", userId: "user")
        XCTAssertFalse(gone)
        // Deleting every source does not bring the old budget back.
        _ = try await projects.deleteFunding(projectId: pid, fundingId: "pnew.funding-loan", userId: "user")
        _ = try await projects.deleteFunding(projectId: pid, fundingId: id, userId: "user")
        let none = try await repository.costInputs()
        XCTAssertTrue(CostModel.summary(none).sources.isEmpty)
        ops = try await store.outbox()
        XCTAssertEqual(Set(ops.filter { $0.table == "funding" }.map(\.rowId)), ["pnew.funding-own", "pnew.funding-loan", id])
    }
}
