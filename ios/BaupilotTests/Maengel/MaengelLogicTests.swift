import XCTest
@testable import Baupilot

/// docs/ux-review-maengel.md MA-21a/b, MA-22a/c, MA-16a/b: the logic behind „Heute wichtig“, the badge, the templates,
/// „Behoben am“ and „Protokoll prüfen“.
final class MaengelLogicTests: XCTestCase {
    private func defect(_ id: String, _ deadline: String, _ urgency: String) throws -> Defect {
        let json = """
        {"id":"\(id)","tradeId":"shell","trade":{"ios":"Rohbau","android":"ROHBAU"},"title":"T \(id)",
         "deadline":"\(deadline)","deadlineLabel":"","dueLabel":"","urgency":"\(urgency)","meta":""}
        """
        return try JSONDecoder().decode(Defect.self, from: Data(json.utf8))
    }

    private func row(_ id: String, _ status: InspectionStatus) -> InspectionTradeRow {
        InspectionTradeRow(tradeId: id, name: id.capitalized, subtitle: "", status: status, statusLabel: "", target: nil)
    }

    func testImportantListsOverdueDefectsOldestFirstThenTheDueInspectionAtMostThree() throws {
        let defects = [try defect("b", "2026-12-10", "late"), try defect("a", "2026-12-01", "late"), try defect("c", "2026-12-30", "soon")]
        let rows = [row("windows", .today), row("tiles", .today), row("shell", .planned)]
        let items = TodayImportant.items(defects: defects, rows: rows)
        XCTAssertEqual(items.map(\.text), ["Mangel überfällig: T a", "Mangel überfällig: T b", "Prüfung fällig: Windows"])
        XCTAssertEqual(items.map(\.target), [.defects, .defects, .push(.inspection(tradeId: "windows"))])
        let many = try (1...4).map { try defect("d\($0)", "2026-12-0\($0)", "late") }
        XCTAssertEqual(TodayImportant.items(defects: many, rows: rows).count, 3)
        XCTAssertEqual(TodayImportant.items(defects: [], rows: [row("shell", .accepted)]), [])
    }

    /// docs/ux-review-2-felder.md FE-5: unpaid installments due on or before today, oldest first, after the others.
    func testDueInstallmentsComeLastOldestFirst() {
        func pay(_ id: String, due: String?, paid: Bool = false, amount: Int64? = nil) -> PaymentRecord {
            PaymentRecord(
                id: id, tradeId: "t", title: id, percentBp: amount == nil ? 3000 : nil, amountCents: amount,
                paidAt: paid ? "2026-12-01" : nil, dueDate: due)
        }
        var windows = TradeCost(
            tradeId: "windows", name: "Fenster & Türen", kind: .open, cents: 3_680_000, offerCents: 3_680_000, offerFirm: "W",
            offerAwarded: true, pricedOffers: 1)
        windows.payments = [
            pay("late", due: "2026-12-10"), pay("paid", due: "2026-12-01", paid: true), pay("future", due: "2026-12-19"),
            pay("none", due: nil),
        ]
        var shell = TradeCost(
            tradeId: "shell", name: "Rohbau", kind: .forecast, cents: nil, offerCents: nil, offerFirm: nil, offerAwarded: false,
            pricedOffers: 0)
        shell.payments = [pay("old", due: "2026-12-02"), pay("fixed", due: "2026-12-18", amount: 50_000)]
        let items = TodayImportant.payments([windows, shell], today: "2026-12-18")
        XCTAssertEqual(items.map(\.text), [
            "Abschlag fällig: Rohbau", "Abschlag fällig: Fenster & Türen · 11.040 €", "Abschlag fällig: Rohbau · 500 €",
        ])
        XCTAssertEqual(items.first?.target, .payments(tradeId: "shell"))
        let rows = [row("windows", .today)]
        XCTAssertEqual(
            TodayImportant.items(defects: [], rows: rows, payments: items).map(\.text).first, "Prüfung fällig: Windows")
        XCTAssertEqual(TodayImportant.items(defects: [], rows: rows, payments: items).count, 3)
    }

    func testBadgeCountsOverdueDefectsAndDueInspections() throws {
        let defects = [try defect("a", "2026-12-01", "late"), try defect("c", "2026-12-30", "later")]
        XCTAssertEqual(TodayImportant.badge(defects: defects, rows: [row("w", .today), row("t", .today), row("s", .reserved)]), 3)
        XCTAssertNil(TodayImportant.badgeText(0))
        XCTAssertEqual(TodayImportant.badgeText(9), "9")
        XCTAssertEqual(TodayImportant.badgeText(10), "9+")
        XCTAssertEqual(TodayImportant.badgeLabel(3), "Prüfungen, 3 fällig")
    }

    func testTemplatesOfTheTradeComeFirstOwnBeforePrototype() {
        let own = [(title: "Eigen fremd", text: "x", tradeId: "tiles"), (title: "Eigen Fenster", text: "y", tradeId: "windows")]
        let order = TemplateOrder.of(own: own, tradeId: "windows", tradeName: "Fenster & Türen").map(\.0)
        XCTAssertEqual(Array(order.prefix(3)), ["Eigen Fenster", "Flügel schließt nicht dicht", "Eigen fremd"])
        XCTAssertEqual(order.count, 2 + M10Copy.templates.count)
    }

    func testATemplateFillsAnEmptyDescriptionElseANewLine() {
        XCTAssertEqual(TemplateOrder.insert("  \n", "Text"), "Text")
        XCTAssertEqual(TemplateOrder.insert("Erste Zeile  \n", "Text"), "Erste Zeile\nText")
    }

    func testResolvedTodayIsNowEarlierIsNoonBerlinAndTheFutureIsRefused() throws {
        let now = Date(timeIntervalSince1970: 1_797_584_400) // 18.12.2026 10:00 Berlin
        XCTAssertNil(DefectResolve.time(day: Date(timeIntervalSince1970: 1_797_548_400), now: now)) // 18.12. 00:00
        XCTAssertEqual(
            DefectResolve.time(day: Date(timeIntervalSince1970: 1_797_206_400), now: now),
            Date(timeIntervalSince1970: 1_797_246_000)) // 14.12. 12:00 Berlin
        XCTAssertTrue(DefectResolve.isFuture(Date(timeIntervalSince1970: 1_797_634_800), now: now)) // 19.12. 00:00
        XCTAssertFalse(DefectResolve.isFuture(Date(timeIntervalSince1970: 1_797_634_799), now: now)) // 18.12. 23:59:59
    }

    func testReviewOfTheDemoAndOfARealProject() async throws {
        let data = try await AppData.load(from: MockRepository.bundled())
        let demo = try XCTUnwrap(data.signOffs["windows"])
        let review = ProtocolReviewModel(signOff: demo, tradeName: "Fenster & Türen", today: "25.12.2026", owner: false, craftsman: false)
        XCTAssertEqual(review.subtitle, "Fenster & Türen · 18.12.2026")
        XCTAssertEqual(review.checked, "13 geprüft")
        XCTAssertEqual(review.result, "12 in Ordnung · 1 Mangel")
        XCTAssertEqual(review.signatures.map(\.present), [true, false])

        var real = demo
        real.craftsmanSample = false
        real.checkedTotal = 14
        let signed = ProtocolReviewModel(signOff: real, tradeName: "Fenster & Türen", today: "25.12.2026", owner: true, craftsman: false)
        XCTAssertEqual(signed.checked, "13 von 14 geprüft")
        XCTAssertEqual(signed.signatures.map(\.present), [false, true])
    }

    func testTheProtocolCarriesTheCraftsmansStrokesWhenCaptured() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("ma-pdf-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let files = FileStore(root: root)
        try files.prepareRoot()
        var strokes = SignatureStrokes(bounds: CGRect(x: 0, y: 0, width: 100, height: 40))
        strokes.begin(at: CGPoint(x: 1, y: 1))
        strokes.extend(to: CGPoint(x: 50, y: 20))
        strokes.end()
        let model = SignOffModel(
            inspectionId: "windows", title: "Abnahme abschließen", subtitle: "", stats: [], defects: [], reservation: "",
            craftsmanLabel: "Handwerker", craftsmanName: "A", craftsmanStatus: "", ownerLabel: "Bauherr", ownerName: "B",
            ownerPending: "", signHereLabel: "", signatureLabel: "", finishLabel: "", note: "")
        let project = Project(
            id: "pr1", buildingType: "", address: "Musterweg 12", constructionStart: "", moveIn: "",
            phase: Project.Phase(current: 1, total: 1, tradeId: "windows", progressPercent: 0), unreadNotifications: 0,
            owner: Project.Owner(name: "B", initials: "B", email: "", role: ""))
        func craftsman(_ craftsman: SignatureStrokes?) throws -> SignatureBlock? {
            try ProtocolExporter.export(
                signOff: model, project: project, tradeName: "Fenster & Türen", strokes: strokes,
                clock: FakeWallClock(millis: 1_797_584_400_000).wallClock, files: files, craftsman: craftsman
            ).doc.signatures.first { $0.role == "craftsman" }
        }
        let signed = try XCTUnwrap(try craftsman(strokes))
        XCTAssertNotNil(signed.strokes)
        XCTAssertNotNil(signed.signedAt)
        XCTAssertNil(try craftsman(nil)?.strokes)
        XCTAssertNil(try craftsman(SignatureStrokes(bounds: .zero))?.signedAt)
    }
}
