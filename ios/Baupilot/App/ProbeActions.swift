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

    func saveSignOff(
        projectId: String, inspectionId: String, strokes: SignatureStrokes, protocol: ExportedProtocol
    ) async throws -> String {
        let id = try await inner.saveSignOff(
            projectId: projectId, inspectionId: inspectionId, strokes: strokes, protocol: `protocol`)
        note("signoff:\(id)")
        return id
    }

    func ensureMember(projectId: String, userId: String, role: String) async throws {
        try await inner.ensureMember(projectId: projectId, userId: userId, role: role)
    }

    func deleteProject(projectId: String) async throws {
        try await inner.deleteProject(projectId: projectId)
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
    func pick() async -> PickedDocument? {
        PickedDocument(name: "probe.pdf", data: Data("%PDF-1.4\n%probe\n".utf8))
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
        append("step \(key) \(recorded ? (status?.rawValue ?? "-") : "refused")")
    }

    /// M9 F4: same log line as `recordStep` with `.ok`; the real result decides the navigation.
    func passStep(route: AppRoute) async -> Bool {
        let mark = tap.eventCount
        let ok = await inner.passStep(route: route)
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

    func captureDraftPhoto() async {
        let mark = tap.eventCount
        await inner.captureDraftPhoto()
        append("draftPhoto \(Self.id(of: "draftPhoto", in: tap.events(since: mark)) ?? "none")")
    }

    func saveDefect(tradeId: String, stepRoute: AppRoute?, values: DefectFormValues) async -> Bool {
        let mark = tap.eventCount
        let ok = await inner.saveDefect(tradeId: tradeId, stepRoute: stepRoute, values: values)
        append("defect \(tradeId) \(Self.id(of: "defect", in: tap.events(since: mark)) ?? "refused")")
        return ok
    }

    func finishSignOff(inspectionId: String, strokes: SignatureStrokes) async -> Bool {
        let mark = tap.eventCount
        let ok = await inner.finishSignOff(inspectionId: inspectionId, strokes: strokes)
        append("signoff \(inspectionId) \(Self.id(of: "signoff", in: tap.events(since: mark)) ?? "refused")")
        return ok
    }

    func importDocument(tradeId: String?, kind: String) async {
        let mark = tap.eventCount
        await inner.importDocument(tradeId: tradeId, kind: kind)
        append("import \(Self.id(of: "doc", in: tap.events(since: mark)) ?? "none") \(kind)")
    }

    private func append(_ line: String) {
        probeLog += probeLog.isEmpty ? line : "\n" + line
    }

    private static func id(of kind: String, in events: [String]) -> String? {
        events.last { $0.hasPrefix(kind + ":") }.map { String($0.dropFirst(kind.count + 1)) }
    }
}
#endif
