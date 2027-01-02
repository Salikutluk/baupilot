#if DEBUG
import Foundation
import Observation
import UIKit

/// Forwards every `CaptureRepository` call and notes each successful write as an event, so `ProbeActions` can name
/// the record ids (`ph_…`, `dc_…`) that `RootActions` itself does not hand back.
final class ProbeCaptureTap: CaptureRepository, @unchecked Sendable {
    private let inner: CaptureRepository
    private let lock = NSLock()
    private var recorded: [String] = []

    init(inner: CaptureRepository) {
        self.inner = inner
    }

    var eventCount: Int { lock.withLock { recorded.count } }

    func events(since index: Int) -> [String] {
        lock.withLock { Array(recorded.dropFirst(index)) }
    }

    private func note(_ event: String) {
        lock.withLock { recorded.append(event) }
    }

    func recordStep(
        projectId: String, route: AppRoute, part: String?, status: StepStatus?, values: [String: WireJSON]
    ) async throws -> String {
        let id = try await inner.recordStep(
            projectId: projectId, route: route, part: part, status: status, values: values)
        note("step:\(id)")
        return id
    }

    func addStepPhoto(projectId: String, route: AppRoute, part: String?, jpeg: Data) async throws -> String {
        let id = try await inner.addStepPhoto(projectId: projectId, route: route, part: part, jpeg: jpeg)
        note("photo:\(id)")
        return id
    }

    func addDraftPhoto(projectId: String, draftId: String, jpeg: Data) async throws -> String {
        let id = try await inner.addDraftPhoto(projectId: projectId, draftId: draftId, jpeg: jpeg)
        note("draftPhoto:\(id)")
        return id
    }

    func discardDraft(draftId: String) async throws {
        try await inner.discardDraft(draftId: draftId)
    }

    func saveDefect(
        projectId: String, draftId: String, tradeId: String, stepKey: String?, values: DefectFormValues
    ) async throws -> String {
        let id = try await inner.saveDefect(
            projectId: projectId, draftId: draftId, tradeId: tradeId, stepKey: stepKey, values: values)
        note("defect:\(id)")
        return id
    }

    func importDocument(
        projectId: String, tradeId: String?, kind: String, fileName: String?, data: Data
    ) async throws -> String {
        let id = try await inner.importDocument(
            projectId: projectId, tradeId: tradeId, kind: kind, fileName: fileName, data: data)
        note("doc:\(id)")
        return id
    }

    func stageReceipt(projectId: String, tradeId: String?, title: String, data: Data) async throws -> DocumentWrite {
        try await inner.stageReceipt(projectId: projectId, tradeId: tradeId, title: title, data: data)
    }

    func discardStaged(_ document: DocumentWrite) { inner.discardStaged(document) }

    func saveSignOff(
        projectId: String, inspectionId: String, strokes: SignatureStrokes, protocol: ExportedProtocol
    ) async throws -> String {
        try await saveSignOff(projectId: projectId, inspectionId: inspectionId, strokes: strokes, craftsman: nil, protocol: `protocol`)
    }

    func saveSignOff(
        projectId: String, inspectionId: String, strokes: SignatureStrokes, craftsman: SignatureStrokes?,
        protocol: ExportedProtocol
    ) async throws -> String {
        let id = try await inner.saveSignOff(
            projectId: projectId, inspectionId: inspectionId, strokes: strokes, craftsman: craftsman, protocol: `protocol`)
        note("signoff:\(id)")
        return id
    }

    func ensureMember(projectId: String, userId: String, role: String) async throws {
        try await inner.ensureMember(projectId: projectId, userId: userId, role: role)
    }

    func deleteProject(projectId: String) async throws {
        try await inner.deleteProject(projectId: projectId)
    }

    func resolveDefect(projectId: String, defectId: String, userId: String?, at: Date?, photo: Data?) async throws {
        try await inner.resolveDefect(projectId: projectId, defectId: defectId, userId: userId, at: at, photo: photo)
        note("resolve:\(defectId)")
    }

    func queueMail(projectId: String, kind: String, refId: String, firmId: String, userId: String?) async throws -> String {
        let id = try await inner.queueMail(projectId: projectId, kind: kind, refId: refId, firmId: firmId, userId: userId)
        note("mail:\(kind) \(refId) \(firmId)")
        return id
    }

    func markNotificationsRead(projectId: String, ids: [String]) async throws {
        try await inner.markNotificationsRead(projectId: projectId, ids: ids)
        note("read:\(ids.sorted().joined(separator: ","))")
    }

    func awardOffer(projectId: String, offerId: String, userId: String?) async throws {
        try await inner.awardOffer(projectId: projectId, offerId: offerId, userId: userId)
        note("award:\(offerId)")
    }

    func updateDocument(projectId: String, documentId: String, tradeId: String?, kind: String?) async throws {
        try await inner.updateDocument(projectId: projectId, documentId: documentId, tradeId: tradeId, kind: kind)
        note("change:\(documentId) \(tradeId ?? "-") \(kind ?? "-")")
    }

    func saveDocumentDetails(projectId: String, documentId: String, details: DocumentDetails, withOffer: Bool) async throws {
        try await inner.saveDocumentDetails(projectId: projectId, documentId: documentId, details: details, withOffer: withOffer)
    }

    func saveOwnPoint(
        projectId: String, tradeId: String, pointId: String, draftId: String?, title: String, text: String, status: StepStatus
    ) async throws {
        try await inner.saveOwnPoint(
            projectId: projectId, tradeId: tradeId, pointId: pointId, draftId: draftId, title: title, text: text, status: status)
    }

    func deleteOwnPoint(projectId: String, tradeId: String, pointId: String) async throws {
        try await inner.deleteOwnPoint(projectId: projectId, tradeId: tradeId, pointId: pointId)
    }
}

/// The camera of the probe mode: a tiny JPEG at once, nothing is presented.
@MainActor
struct ProbePhotoSource: PhotoSource {
    func capture() async -> Data? {
        UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).jpegData(withCompressionQuality: 0.8) { _ in }
    }
}

/// The document picker of the probe mode: a minimal PDF at once, nothing is presented.
@MainActor
struct ProbeDocumentSource: DocumentSource {
    /// One blank A4 page, so the PDF viewer (W9) has a page to show; `-BaupilotProbePdf <path>` picks that file instead
    /// (manual checks of the PDF reader, docs/rechnungen.md).
    func pick(title: String) async -> PickedDocument? {
        let arguments = ProcessInfo.processInfo.arguments
        if let flag = arguments.firstIndex(of: "-BaupilotProbePdf"), arguments.indices.contains(flag + 1),
           let data = FileManager.default.contents(atPath: arguments[flag + 1]) {
            return PickedDocument(name: (arguments[flag + 1] as NSString).lastPathComponent, data: data)
        }
        let data = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 595, height: 842)).pdfData { $0.beginPage() }
        return PickedDocument(name: "probe.pdf", data: data)
    }
}

/// DEBUG wrapper around the real `RootActions` (D14): delegates every action and appends one line per outcome to
/// `probeLog`, which the probe overlay shows as `probe.log`. Lines: `login ok`, `step <stepKey> <status>`,
/// `photo <stepKey> <photoId>`, `draftPhoto <photoId>`, `defect <tradeId> <id>`, `signoff <inspectionId> <id>`,
/// `import <documentId> <kind>`; a refused or cancelled action reads `refused` (or `none` where an id would stand).
@MainActor
@Observable
final class ProbeActions: AppActions {
    private(set) var probeLog = ""

    @ObservationIgnored private let inner: RootActions
    @ObservationIgnored private let tap: ProbeCaptureTap

    init(inner: RootActions, tap: ProbeCaptureTap) {
        self.inner = inner
        self.tap = tap
        // W9: the probe presents no share sheet; it notes the file instead.
        inner.share = { [weak self] url, _ in self?.append("share \(url.lastPathComponent)") }
        // W3: no notification is planned; the probe notes the Berlin day instead.
        inner.scheduleReminder = { [weak self] date, _, _ in
            self?.append("reminderAt \(date.map(ProbeActions.berlinDay) ?? "none")")
        }
    }

    func defectTemplates(tradeId: String, tradeName: String) async -> [(String, String)] {
        await inner.defectTemplates(tradeId: tradeId, tradeName: tradeName)
    }

    func logIn(email: String, password: String) async -> Bool {
        let ok = await inner.logIn(email: email, password: password)
        append("login \(ok ? "ok" : "refused")")
        return ok
    }

    func logInWithApple() async -> Bool {
        let ok = await inner.logInWithApple()
        append("loginApple \(ok ? "ok" : "refused")")
        return ok
    }

    func logOut() async -> Bool {
        let done = await inner.logOut()
        append("logout")
        return done
    }

    func recordStep(route: AppRoute, part: String?, status: StepStatus?, values: [String: WireJSON]) async {
        let mark = tap.eventCount
        await inner.recordStep(route: route, part: part, status: status, values: values)
        let key = StepKeys.of(route, part: part) ?? "-"
        let recorded = Self.id(of: "step", in: tap.events(since: mark)) != nil
        let keys = values.isEmpty ? "" : " " + values.keys.sorted().joined(separator: ",")
        append("step \(key) \(recorded ? (status?.rawValue ?? "-") : "refused")\(keys)")
    }

    /// M9 F4: same log line as `recordStep` with `.ok`; the real result decides the navigation.
    func passStep(route: AppRoute) async -> Bool { await passStep(route: route, values: [:]) }

    func passStep(route: AppRoute, values: [String: WireJSON]) async -> Bool {
        let mark = tap.eventCount
        let ok = await inner.passStep(route: route, values: values)
        let recorded = Self.id(of: "step", in: tap.events(since: mark)) != nil
        append("step \(StepKeys.of(route) ?? "-") \(recorded ? "ok" : "refused")")
        return ok
    }

    func capturePhoto(route: AppRoute, part: String?) async {
        let mark = tap.eventCount
        await inner.capturePhoto(route: route, part: part)
        let key = StepKeys.of(route, part: part) ?? "-"
        append("photo \(key) \(Self.id(of: "photo", in: tap.events(since: mark)) ?? "none")")
    }

    func navigationChanged(_ navigation: AppNavigation) {
        inner.navigationChanged(navigation)
    }

    func captureDraftPhoto() async -> Bool {
        await takeDraftPhoto(ownPoint: false) != nil
    }

    func takeDraftPhoto(ownPoint: Bool) async -> URL? {
        let mark = tap.eventCount
        let url = await inner.takeDraftPhoto(ownPoint: ownPoint)
        append("draftPhoto \(Self.id(of: "draftPhoto", in: tap.events(since: mark)) ?? "none")")
        return url
    }

    func saveOwnPoint(tradeId: String, pointId: String, title: String, text: String, status: StepStatus) async -> Bool {
        let ok = await inner.saveOwnPoint(tradeId: tradeId, pointId: pointId, title: title, text: text, status: status)
        append("ownPoint \(tradeId) \(status.rawValue) \(ok ? "ok" : "refused")")
        return ok
    }

    func deleteOwnPoint(tradeId: String, pointId: String) async -> Bool {
        let ok = await inner.deleteOwnPoint(tradeId: tradeId, pointId: pointId)
        append("ownPointDeleted \(tradeId) \(ok ? "ok" : "refused")")
        return ok
    }

    func saveDefect(tradeId: String, stepRoute: AppRoute?, values: DefectFormValues) async -> Bool {
        let mark = tap.eventCount
        let ok = await inner.saveDefect(tradeId: tradeId, stepRoute: stepRoute, values: values)
        append("defect \(tradeId) \(Self.id(of: "defect", in: tap.events(since: mark)) ?? "refused")")
        return ok
    }

    func finishSignOff(inspectionId: String, strokes: SignatureStrokes) async -> Bool {
        await finishSignOff(inspectionId: inspectionId, strokes: strokes, craftsman: nil)
    }

    func finishSignOff(inspectionId: String, strokes: SignatureStrokes, craftsman: SignatureStrokes?) async -> Bool {
        let mark = tap.eventCount
        let ok = await inner.finishSignOff(inspectionId: inspectionId, strokes: strokes, craftsman: craftsman)
        append("signoff \(inspectionId) \(Self.id(of: "signoff", in: tap.events(since: mark)) ?? "refused")")
        return ok
    }

    func readDocument(_ id: String) async -> DocumentSuggestion? { await inner.readDocument(id) }

    func importDocument(tradeId: String?, kind: String) async -> String? {
        let mark = tap.eventCount
        let id = await inner.importDocument(tradeId: tradeId, kind: kind)
        append("import \(Self.id(of: "doc", in: tap.events(since: mark)) ?? "none") \(kind)")
        return id
    }

    func addStepDocument(route: AppRoute, tradeId: String, kind: String, title: String) async -> Bool {
        let mark = tap.eventCount
        let ok = await inner.addStepDocument(route: route, tradeId: tradeId, kind: kind, title: title)
        append("stepdoc \(Self.id(of: "doc", in: tap.events(since: mark)) ?? "none") \(kind) \(StepKeys.of(route) ?? "-")")
        return ok
    }

    func saveDocumentDetails(_ id: String, _ details: DocumentDetails) async {
        await inner.saveDocumentDetails(id, details)
        append("details \(id) \(details.kind) \(details.tradeId ?? "-")")
    }

    // M9: forwarded; one line per call (`resolve <id>`, `mail <kind> <ref> <firm>|none`, `read <ids>`, `award <id>`,
    // `ask <id>`, `pref <key> <on>`). Alerts of the inner actions show as usual.

    var live: Bool { true }

    func setPreference(_ key: String, _ on: Bool) async {
        await inner.setPreference(key, on)
        append("pref \(key) \(on)")
    }

    func resolveDefect(_ defectId: String, on day: Date?, photo: Data?) async {
        let mark = tap.eventCount
        await inner.resolveDefect(defectId, on: day, photo: photo)
        append("resolve \(Self.id(of: "resolve", in: tap.events(since: mark)) ?? "refused")")
    }

    func takeResolutionPhoto() async -> Data? { await inner.takeResolutionPhoto() }

    func remindDefect(_ defectId: String) async -> MailPreview? {
        let preview = await inner.remindDefect(defectId)
        append(preview.map { "preview \($0.kind) \($0.refId) \($0.firmId)" } ?? "mail none")
        return preview
    }

    func remindOffer(_ offerId: String) async -> MailPreview? {
        let preview = await inner.remindOffer(offerId)
        append(preview.map { "preview \($0.kind) \($0.refId) \($0.firmId)" } ?? "mail none")
        return preview
    }

    func awardOffer(_ offerId: String) async -> MailPreview? {
        let mark = tap.eventCount
        let preview = await inner.awardOffer(offerId)
        append(preview.map { "preview \($0.kind) \($0.refId) \($0.firmId)" }
            ?? "award \(Self.id(of: "award", in: tap.events(since: mark)) ?? "refused")")
        return preview
    }

    func sendMail(_ preview: MailPreview) async {
        let mark = tap.eventCount
        await inner.sendMail(preview)
        let events = tap.events(since: mark)
        append(preview.kind == FirmMail.award
            ? "award \(Self.id(of: "award", in: events) ?? "refused")"
            : "mail \(Self.id(of: "mail", in: events) ?? "none")")
    }

    func knownRole() async -> Role? { await inner.knownRole() }

    func mayInvite(_ members: [ProjectMember]) async -> Bool { await inner.mayInvite(members) }

    func loadMembers() async -> [ProjectMember] { await inner.loadMembers() }

    func askOffer(_ offerId: String) async {
        await inner.askOffer(offerId)
        append("ask \(offerId)")
    }

    func markNotificationRead(_ id: String) async {
        let mark = tap.eventCount
        await inner.markNotificationRead(id)
        append("read \(Self.id(of: "read", in: tap.events(since: mark)) ?? "none")")
    }

    func markAllNotificationsRead(_ ids: [String]) async {
        let mark = tap.eventCount
        await inner.markAllNotificationsRead(ids)
        append("read \(Self.id(of: "read", in: tap.events(since: mark)) ?? "none")")
    }

    func pdfFile(_ source: PdfSource, _ id: String) async -> URL? {
        await inner.pdfFile(source, id)
    }

    func sharePdf(_ source: PdfSource, _ id: String, title: String) async {
        let before = probeLog
        await inner.sharePdf(source, id, title: title)
        if probeLog == before { append("share none") }
    }

    func resolvedReportTrades() async -> [String] { await inner.resolvedReportTrades() }

    func openProtocol(_ tradeId: String) async -> Bool {
        let ok = await inner.openProtocol(tradeId)
        append("protocol \(tradeId) \(ok ? "ok" : "none")")
        return ok
    }

    func changeDocument(_ id: String, tradeId: String?, kind: String?) async {
        let mark = tap.eventCount
        await inner.changeDocument(id, tradeId: tradeId, kind: kind)
        append("change \(Self.id(of: "change", in: tap.events(since: mark)) ?? "refused")")
    }

    func setReminder(route: AppRoute, on: Bool, title: String, text: String) async {
        let mark = tap.eventCount
        let before = probeLog
        await inner.setReminder(route: route, on: on, title: title, text: text)
        // The step line goes before the `reminderAt` line the inner call noted.
        let recorded = Self.id(of: "step", in: tap.events(since: mark)) != nil
        let added = String(probeLog.dropFirst(before.count))
        probeLog = before
        append("step \(StepKeys.of(route) ?? "-") \(recorded ? "-" : "refused") reminder")
        for line in added.split(separator: "\n") { append(String(line)) }
    }

    func pendingCaptures() async -> Int {
        let count = await inner.pendingCaptures()
        append("pending \(count)")
        return count
    }

    func register(firstName: String, lastName: String, email: String, password: String) async -> Bool {
        let ok = await inner.register(firstName: firstName, lastName: lastName, email: email, password: password)
        append("register \(ok ? "ok" : "refused")")
        return ok
    }

    func requestPasswordReset(email: String) async -> Bool {
        let ok = await inner.requestPasswordReset(email: email)
        append("reset \(ok ? "ok" : "refused")")
        return ok
    }

    func pickReceipt() async -> PickedDocument? { await inner.pickReceipt() }
    func showsCosts() async -> Bool { await inner.showsCosts() }
    func syncStatus() async -> SyncStatus? { await inner.syncStatus() }
    func retrySync() async { await inner.retrySync() }
    func emailVerified() async -> Bool? { await inner.emailVerified() }
    func resendVerification() async { await inner.resendVerification() }

    func setFinalPrice(tradeId: String, text: String) async -> Bool {
        let ok = await inner.setFinalPrice(tradeId: tradeId, text: text)
        append("finalPrice \(tradeId) \(ok ? "ok" : "refused")")
        return ok
    }

    func saveExpense(
        id: String?, title: String, vendor: String, amount: String, date: String, tradeId: String?, receipt: ReceiptChange
    ) async -> Bool {
        let ok = await inner.saveExpense(
            id: id, title: title, vendor: vendor, amount: amount, date: date, tradeId: tradeId, receipt: receipt)
        append("expense \(ok ? "ok" : "refused")")
        return ok
    }

    func deleteExpense(_ id: String) async -> Bool {
        let ok = await inner.deleteExpense(id)
        append("expenseDelete \(ok ? "ok" : "refused")")
        return ok
    }

    func saveFunding(id: String?, draft: FundingDraft) async -> Bool {
        let ok = await inner.saveFunding(id: id, draft: draft)
        append("funding \(ok ? "ok" : "refused")")
        return ok
    }

    func deleteFunding(_ id: String) async -> Bool {
        let ok = await inner.deleteFunding(id)
        append("fundingDelete \(ok ? "ok" : "refused")")
        return ok
    }

    func saveSelfPerformed(tradeId: String, selfPerformed: Bool, estimate: String) async -> Bool {
        let ok = await inner.saveSelfPerformed(tradeId: tradeId, selfPerformed: selfPerformed, estimate: estimate)
        append("selfPerformed \(tradeId) \(ok ? "ok" : "refused")")
        return ok
    }

    func savePayment(tradeId: String, id: String?, draft: PaymentDraft) async -> Bool {
        let ok = await inner.savePayment(tradeId: tradeId, id: id, draft: draft)
        append("payment \(tradeId) \(ok ? "ok" : "refused")")
        return ok
    }

    func deletePayment(_ id: String) async -> Bool {
        let ok = await inner.deletePayment(id)
        append("paymentDelete \(ok ? "ok" : "refused")")
        return ok
    }

    func saveInvoice(_ submission: InvoiceSubmission) async -> Bool {
        let ok = await inner.saveInvoice(submission)
        append("invoice \(submission.documentId) \(ok ? "ok" : "refused")")
        return ok
    }

    func savePaymentSplit(paymentId: String, paidAt: String, amounts: [(fundingId: String, text: String)], cents: Int64, reopen: Bool) async -> Bool {
        let ok = await inner.savePaymentSplit(paymentId: paymentId, paidAt: paidAt, amounts: amounts, cents: cents, reopen: reopen)
        append("paySplit \(paymentId) \(ok ? "ok" : "refused")")
        return ok
    }
    // docs/ux-review-onboarding.md: the questions in the created project of the UI tests (`-BaupilotOwnProject`).
    func hausPlan(_ answers: HausAnswers) async -> HausPlan? { await inner.hausPlan(answers) }

    func applyHausPlan(_ answers: HausAnswers) async -> HausApplied? {
        let applied = await inner.applyHausPlan(answers)
        append("hausPlan \(applied == nil ? "refused" : applied?.firstOpen?.id ?? "none")")
        return applied
    }

    func dismissHausCard() async { await inner.dismissHausCard() }
    func hausPrefab() async -> Bool { await inner.hausPrefab() }
    func houseProvider(_ tradeId: String) async -> HouseProvider? { await inner.houseProvider(tradeId) }
    func saveHouseProvider(_ provider: HouseProvider) async -> Bool {
        let ok = await inner.saveHouseProvider(provider)
        append("houseProvider \(ok ? "ok" : "refused")")
        return ok
    }
    func hideFirstSteps() async { await inner.hideFirstSteps() }
    func hausDraft() async -> HausDraft? { await inner.hausDraft() }
    func saveHausDraft(_ draft: HausDraft?) async { await inner.saveHausDraft(draft) }
    func loadTradeSuggestions() async -> [String] { await inner.loadTradeSuggestions() }

    nonisolated static func berlinDay(_ date: Date) -> String {
        let format = DateFormatter()
        format.timeZone = TimeZone(identifier: "Europe/Berlin")
        format.dateFormat = "yyyy-MM-dd HH:mm"
        return format.string(from: date)
    }

    private func append(_ line: String) {
        probeLog += probeLog.isEmpty ? line : "\n" + line
    }

    private static func id(of kind: String, in events: [String]) -> String? {
        events.last { $0.hasPrefix(kind + ":") }.map { String($0.dropFirst(kind.count + 1)) }
    }
}
#endif
