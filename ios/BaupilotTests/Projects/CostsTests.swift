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
        XCTAssertEqual(summary.budget?.totalCents, 69_200_000, file: file, line: line)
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
        XCTAssertTrue(id.hasPrefix("payment_"))
        var payments = try await repository.costInputs().payments
        XCTAssertEqual(payments.map(\.id), [id])
        let rows = try await store.records(projectId: pid, table: .payments)
        XCTAssertEqual(rows.first?.fields["createdBy"], .string("user"))

        let edited = PaymentRecord(id: id, tradeId: "windows", title: "Anzahlung", amountCents: 500_000, paidAt: "2026-12-18")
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

    func testTheBudgetIsOneRowPerProject() async throws {
        let (store, projects, repository) = try await created()
        try await projects.saveBudget(projectId: pid, budget: BudgetRecord(ownCents: 25_000_000, loanCents: 44_200_000, otherCents: 0))
        try await projects.saveBudget(projectId: pid, budget: BudgetRecord(ownCents: 26_000_000, loanCents: 44_200_000, otherCents: 100))
        let rows = try await store.records(projectId: pid, table: .budget)
        XCTAssertEqual(rows.map(\.id), ["pnew.budget"])
        let budget = try await repository.costInputs().budget
        XCTAssertEqual(budget?.totalCents, 70_200_100)
    }
}
