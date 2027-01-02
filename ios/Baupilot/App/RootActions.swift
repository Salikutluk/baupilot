import Foundation
import Observation
import OSLog
import UIKit
import UserNotifications

/// What `RootActions` needs of the sync scheduler. `SyncScheduler` conforms; tests inject a fake.
protocol SyncTriggering: Sendable {
    func start() async
    func stop() async
    func requestSync() async
}

extension SyncScheduler: SyncTriggering {}

/// The live `AppActions` (D4, §5.11): turns each UI action into capture, auth, sync, push and media calls. A refusal
/// raises `alert` and returns `false` (or does nothing); it never writes and never navigates (I4). Success paths only
/// return: `AppShell` navigates after a `true`.
@MainActor
@Observable
final class RootActions: AppActions {
    private static let log = Logger(subsystem: "de.baupilot", category: "actions")

    /// The alert `RootView` shows; it clears it when the user dismisses it.
    var alert: AppAlert?
    /// The picker `RootView` shows while a photo or a document is being taken.
    private(set) var presentation: MediaRequest?
    /// Set by `RootView` after each load: the sign-off model and the trade names come from here.
    @ObservationIgnored var data: AppData?

    /// The follow-up work of the last successful login; tests await it, the UI never does.
    @ObservationIgnored private(set) var loginFollowUp: Task<Void, Never>?
    /// The confirmation mail request after „Konto erstellen“; tests await it.
    @ObservationIgnored private(set) var verificationFollowUp: Task<Void, Never>?
    /// The last draft discard; tests await it.
    @ObservationIgnored private(set) var draftDiscard: Task<Void, Never>?

    @ObservationIgnored private let auth: AuthGateway
    @ObservationIgnored private let capture: CaptureRepository
    @ObservationIgnored private let sync: SyncTriggering
    @ObservationIgnored private let push: PushRegistrar
    @ObservationIgnored private let photos: PhotoSource
    @ObservationIgnored private let documents: DocumentSource
    @ObservationIgnored private let haptics: Haptics
    @ObservationIgnored private let files: FileStore
    @ObservationIgnored private let clock: WallClock
    @ObservationIgnored private let presenter: OAuthPresenter
    @ObservationIgnored private let project: @Sendable () async throws -> Project
    @ObservationIgnored private let requeueParked: @Sendable () async throws -> Void
    @ObservationIgnored private let registerForPush: (@MainActor () async -> Void)?

    /// M9: the reads behind the actions (firms, offers, defects, prefs); set by `AppServices`.
    @ObservationIgnored var repository: LocalRepository?
    /// M9 W8: opens a URL (the mail app); `false` when nothing can open it. Tests replace it.
    @ObservationIgnored var openURL: @MainActor (URL) async -> Bool = { await UIApplication.shared.open($0) }
    /// M9 W9/W10: the PDFs of documents and protocols; set by `AppServices`.
    @ObservationIgnored var pdfs: PdfCache?
    /// M9 S3: counts the outbox and wipes every record and file after a sign-out; set by `AppServices`.
    @ObservationIgnored var outboxCount: @Sendable () async -> Int = { 0 }
    /// FB-17: reads the sync status; set by `AppServices` only with a backend.
    @ObservationIgnored var syncSource: (@Sendable () async -> SyncStatus)?
    @ObservationIgnored var requeueFailed: (@Sendable () async -> Void)?
    @ObservationIgnored var wipe: @Sendable () async throws -> Void = {}
    /// M9 W18: the reset page the recovery mail links to; `nil` in a build without it.
    @ObservationIgnored var resetURL: URL?
    /// M10 S1: the invitation page the invitation mail links to; `nil` in a build without it.
    @ObservationIgnored var inviteURL: URL?
    /// The e-mail verification page the confirmation mail links to (next to the reset page); `nil` without it.
    @ObservationIgnored var verifyURL: URL?
    /// M10 S1: project creation, invitations and members on the server; set by `AppServices`.
    @ObservationIgnored var projects: ProjectServicing = NoProjectService()
    /// M10 N3: the device's projects; set by `AppServices`.
    @ObservationIgnored var projectStore: ProjectStoring?
    /// M9 W3: plans (a date) or removes (`nil`) the yearly smoke detector reminder. Tests replace it.
    @ObservationIgnored var scheduleReminder: @MainActor (Date?, String, String) async -> Void = RootActions.systemReminder
    /// M9 W9: the system share sheet for a file. Tests replace it.
    @ObservationIgnored var share: @MainActor (URL, String) -> Void = RootActions.systemShare

    @ObservationIgnored private var inFlight: Set<String> = []
    /// Firm and price read from documents imported in this run, by document id.
    @ObservationIgnored private var suggestions: [String: DocumentSuggestion] = [:]
    /// The bytes of documents imported in this run that `readDocument` has not read yet.
    @ObservationIgnored private var unread: [String: Data] = [:]
    @ObservationIgnored private var tracker: DefectDraftTracker
    /// docs/eigene-pruefpunkte.md: the photos of the open own point (screen 59) until it is saved.
    @ObservationIgnored private var ownTracker = DefectDraftTracker.ownPoint()
    @ObservationIgnored private var defectSaved = false

    /// - Parameters:
    ///   - project: the active project of the store; its id is the `projectId` of every write.
    ///   - requeueParked: gives the ops parked by a refused session another try (`LocalStore.requeueParked`).
    ///   - registerForPush: asks for the notification permission and for the device token; `nil` in an unconfigured
    ///     build, where nothing is registered.
    init(
        auth: AuthGateway, capture: CaptureRepository, sync: SyncTriggering, push: PushRegistrar,
        photos: PhotoSource, documents: DocumentSource, haptics: Haptics, files: FileStore,
        clock: @escaping WallClock, presenter: OAuthPresenter,
        project: @escaping @Sendable () async throws -> Project,
        requeueParked: @escaping @Sendable () async throws -> Void,
        registerForPush: (@MainActor () async -> Void)?,
        tracker: DefectDraftTracker = DefectDraftTracker()
    ) {
        self.auth = auth
        self.capture = capture
        self.sync = sync
        self.push = push
        self.photos = photos
        self.documents = documents
        self.haptics = haptics
        self.files = files
        self.clock = clock
        self.presenter = presenter
        self.project = project
        self.requeueParked = requeueParked
        self.registerForPush = registerForPush
        self.tracker = tracker
    }

    // MARK: - auth

    func logIn(email: String, password: String) async -> Bool {
        await login { try await auth.logIn(email: email, password: password) }
    }

    /// „Konto erstellen“: name, e-mail and password (≥ 8) are checked here; the server refuses a taken e-mail or a
    /// rejected password with an alert. Success signs in like a login.
    func register(firstName: String, lastName: String, email: String, password: String) async -> Bool {
        let name = [firstName, lastName].map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
            .joined(separator: " ")
        let address = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            alert = .projectNameMissing
            return false
        }
        guard address.wholeMatch(of: FieldRules.emailPattern) != nil else {
            alert = .inviteEmailInvalid
            return false
        }
        guard password.count >= 8 else {
            alert = .registerPasswordShort
            return false
        }
        let created = await login { try await auth.register(email: address, password: password, name: name) }
        if created { verificationFollowUp = Task { await self.requestVerification() } }
        return created
    }

    /// After „Konto erstellen“ Appwrite mails a confirmation link to the new address (backend/appwrite/sites/verify);
    /// the welcome mail comes from the server (function welcome-mail). Best effort: a failure never blocks the sign-in.
    private func requestVerification() async {
        guard let verifyURL else { return }
        await guarded("verification") { try await auth.createVerification(url: verifyURL) }
    }

    func emailVerified() async -> Bool? {
        await auth.emailVerified()
    }

    /// WB-3 „Erneut senden“ in the reminder strip.
    func resendVerification() async {
        guard let verifyURL else {
            alert = .loginNotConfigured
            return
        }
        do {
            try await auth.createVerification(url: verifyURL)
            alert = .verifySent
        } catch {
            Self.log.warning("verification failed: \(String(describing: error), privacy: .public)")
            alert = Self.verifyFailure(error)
        }
    }

    /// WB-3: 429 asks to wait; otherwise the usual failure texts, else „Der Link konnte nicht angefordert werden.“
    static func verifyFailure(_ error: Error) -> AppAlert {
        if let failure = error as? AppwriteAuth.Failure, failure.status == 429 { return .verifyLater }
        if case .rateLimited? = error as? AuthError { return .verifyLater }
        return FailureTexts.of(error) ?? .resetFailed
    }

    func logInWithApple() async -> Bool {
        await login { try await auth.logInWithApple(presenter: presenter) }
    }

    private func login(_ attempt: () async throws -> AuthUser) async -> Bool {
        guard begin("login") else { return false }
        defer { finish("login") }
        do {
            let user = try await attempt()
            loginFollowUp = Task { await self.afterLogin(user) }
            return true
        } catch let error as AuthError {
            if let refusal = AppAlert.login(error) { alert = refusal }
            return false
        } catch {
            alert = .loginUnknown
            return false
        }
    }

    /// Port of Android `RootActions.kt:177-185`: each step is guarded and only logged, so one failing step never
    /// blocks the next and navigation never waits for any of them.
    private func afterLogin(_ user: AuthUser) async {
        await guarded("requeueParked") { try await requeueParked() }
        if let role = user.role {
            await guarded("ensureMember") {
                let projectId = try await project().id
                try await capture.ensureMember(projectId: projectId, userId: user.id, role: role.rawValue)
            }
        }
        await startSession()
    }

    /// A relaunch with a cached user (D17): the same push registration and sync start as after a login, without the
    /// requeue and member steps, which belong to a fresh session.
    func resumeSession() async {
        await startSession()
    }

    private func startSession() async {
        if let registerForPush { await registerForPush() }
        await sync.start()
        await sync.requestSync()
    }

    /// Order of Android `RootActions.kt:188-205`: push target, session, then the scheduler. Local records and the
    /// outbox stay (D24); the draft goes with the navigation change that follows.
    func logOut() async -> Bool {
        guard begin("logout") else { return false }
        defer { finish("logout") }
        await push.unregister()
        await auth.logOut()
        await sync.stop()
        // S3 (R25): the local data, the outbox and the files go with the session; the fixture is seeded again.
        do { try await wipe() } catch { Self.log.warning("wipe failed: \(String(describing: error), privacy: .public)") }
        return true
    }

    func pendingCaptures() async -> Int {
        await outboxCount()
    }

    func syncStatus() async -> SyncStatus? {
        await syncSource?()
    }

    /// docs/ux-review-2-erster-start.md ES-9 „Erneut senden“.
    func retrySync() async {
        guard let requeueFailed else { return }
        await requeueFailed()
        await sync.requestSync()
    }

    // MARK: - steps and photos

    func recordStep(route: AppRoute, part: String?, status: StepStatus?, values: [String: WireJSON]) async {
        guard StepKeys.of(route, part: part) != nil else { return }
        do {
            let projectId = try await project().id
            _ = try await capture.recordStep(
                projectId: projectId, route: route, part: part, status: status, values: values)
            await sync.requestSync()
        } catch {
            fail("recordStep", error)
        }
    }

    /// M9 F4: like `recordStep` with `.ok`, but reports whether the capture was stored.
    func passStep(route: AppRoute) async -> Bool { await passStep(route: route, values: [:]) }

    func passStep(route: AppRoute, values: [String: WireJSON]) async -> Bool {
        guard StepKeys.of(route) != nil else { return false }
        do {
            let projectId = try await project().id
            _ = try await capture.recordStep(projectId: projectId, route: route, part: nil, status: .ok, values: values)
            await sync.requestSync()
            return true
        } catch {
            fail("recordStep", error)
            return false
        }
    }

    func capturePhoto(route: AppRoute, part: String?) async {
        guard StepKeys.of(route, part: part) != nil, begin("photo") else { return }
        defer { finish("photo") }
        guard let jpeg = await takePhoto() else { return }
        do {
            let projectId = try await project().id
            _ = try await capture.addStepPhoto(projectId: projectId, route: route, part: part, jpeg: jpeg)
            haptics.success()
            await sync.requestSync()
        } catch {
            fail("capturePhoto", error)
        }
    }

    @discardableResult
    func captureDraftPhoto() async -> Bool {
        await takeDraftPhoto(ownPoint: false) != nil
    }

    /// A photo of the open defect form or (docs/eigene-pruefpunkte.md) the open own point; returns its file.
    func takeDraftPhoto(ownPoint: Bool) async -> URL? {
        guard let draftId = ownPoint ? ownTracker.draftId : tracker.draftId, begin("draftPhoto") else { return nil }
        defer { finish("draftPhoto") }
        guard let jpeg = await takePhoto() else { return nil }
        do {
            let projectId = try await project().id
            let photoId = try await capture.addDraftPhoto(projectId: projectId, draftId: draftId, jpeg: jpeg)
            haptics.success()
            return try files.url(projectId: projectId, kind: .photos, id: photoId)
        } catch {
            fail("captureDraftPhoto", error)
            return nil
        }
    }

    /// docs/eigene-pruefpunkte.md: „In Ordnung“ / „Mangel“ on screen 59 save the point with the photos taken there.
    func saveOwnPoint(tradeId: String, pointId: String, title: String, text: String, status: StepStatus) async -> Bool {
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else {
            alert = .ownPointTitleMissing
            return false
        }
        guard begin("ownPoint") else { return false }
        defer { finish("ownPoint") }
        do {
            let projectId = try await project().id
            try await capture.saveOwnPoint(
                projectId: projectId, tradeId: tradeId, pointId: pointId, draftId: ownTracker.draftId, title: title,
                text: text.trimmingCharacters(in: .whitespacesAndNewlines), status: status)
            await sync.requestSync()
            return true
        } catch {
            fail("saveOwnPoint", error)
            return false
        }
    }

    func deleteOwnPoint(tradeId: String, pointId: String) async -> Bool {
        guard begin("ownPoint") else { return false }
        defer { finish("ownPoint") }
        do {
            let projectId = try await project().id
            try await capture.deleteOwnPoint(projectId: projectId, tradeId: tradeId, pointId: pointId)
            await sync.requestSync()
            return true
        } catch {
            fail("deleteOwnPoint", error)
            return false
        }
    }

    private func takePhoto() async -> Data? {
        presentation = .camera
        defer { presentation = nil }
        return await photos.capture()
    }

    // MARK: - defects

    func navigationChanged(_ navigation: AppNavigation) {
        let saved = defectSaved
        defectSaved = false
        switch tracker.update(paths: navigation.paths, saved: saved) {
        case let .discarded(draftId):
            let capture = capture
            draftDiscard = Task {
                do { try await capture.discardDraft(draftId: draftId) } catch {
                    Self.log.warning("discardDraft failed: \(String(describing: error), privacy: .public)")
                }
            }
        case .started, .none:
            break
        }
        // An own point left without „In Ordnung“ / „Mangel“ drops the photos taken there (a saved one owns them already).
        if case let .discarded(draftId) = ownTracker.update(paths: navigation.paths, saved: false) {
            let capture = capture
            draftDiscard = Task {
                do { try await capture.discardDraft(draftId: draftId) } catch {
                    Self.log.warning("discardDraft failed: \(String(describing: error), privacy: .public)")
                }
            }
        }
    }

    func saveDefect(tradeId: String, stepRoute: AppRoute?, values: DefectFormValues) async -> Bool {
        guard begin("saveDefect") else { return false }
        defer { finish("saveDefect") }
        do {
            let projectId = try await project().id
            let draftId = tracker.draftId ?? DefectDraftTracker.randomId()
            let stepKey = stepRoute.flatMap { StepKeys.of($0) }
            _ = try await capture.saveDefect(
                projectId: projectId, draftId: draftId, tradeId: tradeId, stepKey: stepKey, values: values)
            defectSaved = true
            await sync.requestSync()
            return true
        } catch {
            fail("saveDefect", error)
            return false
        }
    }

    // MARK: - sign-off

    func finishSignOff(inspectionId: String, strokes: SignatureStrokes) async -> Bool {
        await finishSignOff(inspectionId: inspectionId, strokes: strokes, craftsman: nil)
    }

    func finishSignOff(inspectionId: String, strokes: SignatureStrokes, craftsman: SignatureStrokes?) async -> Bool {
        if strokes.isEmpty {
            alert = .signOffNeedsSignature
            return false
        }
        guard begin("signOff") else { return false }
        defer { finish("signOff") }
        guard let data, let model = data.signOffs[inspectionId] else {
            alert = .saveFailed
            return false
        }
        do {
            let project = try await project()
            let exported = try ProtocolExporter.export(
                signOff: model, project: project, tradeName: data.tradeNames[inspectionId] ?? inspectionId,
                strokes: strokes, clock: clock, files: files, ownPoints: data.ownPoints[inspectionId] ?? [],
                craftsman: craftsman)
            _ = try await capture.saveSignOff(
                projectId: project.id, inspectionId: inspectionId, strokes: strokes, craftsman: craftsman, protocol: exported)
            await sync.requestSync()
            return true
        } catch {
            fail("finishSignOff", error)
            return false
        }
    }

    // MARK: - documents

    @discardableResult
    func importDocument(tradeId: String?, kind: String) async -> String? {
        guard begin("import") else { return nil }
        defer { finish("import") }
        presentation = .documentPicker(tradeId: tradeId, kind: kind)
        let picked = await documents.pick(title: DocumentSourceCopy.title)
        presentation = nil
        guard let picked else { return nil }
        do {
            let projectId = try await project().id
            let id = try await capture.importDocument(
                projectId: projectId, tradeId: tradeId, kind: kind, fileName: picked.name, data: picked.data)
            await sync.requestSync()
            // docs/angebot-auslesen.md: read by `readDocument` while „Zuordnen“ is open.
            unread[id] = picked.data
            return id
        } catch let error as CaptureError {
            alert = Self.alert(for: error)
            Self.log.info("importDocument refused: \(String(describing: error), privacy: .public)")
        } catch {
            fail("importDocument", error)
        }
        return nil
    }

    func addStepDocument(route: AppRoute, tradeId: String, kind: String, title: String) async -> Bool {
        guard StepKeys.of(route) != nil, begin("import") else { return false }
        defer { finish("import") }
        presentation = .documentPicker(tradeId: tradeId, kind: kind)
        let picked = await documents.pick(title: DocumentSourceCopy.title)
        presentation = nil
        guard let picked else { return false }
        do {
            let projectId = try await project().id
            // The file's name becomes the title: „Heizplan“ (docs/ux-review-3.md UX3-5).
            let id = try await capture.importDocument(
                projectId: projectId, tradeId: tradeId, kind: kind, fileName: title, data: picked.data)
            _ = try await capture.recordStep(
                projectId: projectId, route: route, part: nil, status: nil, values: ["documentId": .string(id)])
            await sync.requestSync()
            return true
        } catch let error as CaptureError {
            alert = Self.alert(for: error)
            Self.log.info("addStepDocument refused: \(String(describing: error), privacy: .public)")
        } catch {
            fail("addStepDocument", error)
        }
        return false
    }

    func pickReceipt() async -> PickedDocument? {
        guard begin("import") else { return nil }
        defer { finish("import") }
        guard let picked = await documents.pick(title: DocumentSourceCopy.receiptTitle) else { return nil }
        guard picked.data.prefix(5) == Data("%PDF-".utf8) else {
            alert = .importNotPDF
            return nil
        }
        guard picked.data.count <= LocalCaptureRepository.maxImportBytes else {
            alert = .importTooLarge
            return nil
        }
        return picked
    }

    func readDocument(_ id: String) async -> DocumentSuggestion? {
        if let known = suggestions[id] { return known }
        guard let data = unread.removeValue(forKey: id) else { return nil }
        let suggestion = OfferTextReader.suggestion(from: await DocumentTextExtractor.text(of: data))
        guard !suggestion.isEmpty else { return nil }
        suggestions[id] = suggestion
        return suggestion
    }

    /// Only bauherr and architekt write offers (`lead` table); another known role still files the document.
    func saveDocumentDetails(_ id: String, _ details: DocumentDetails) async {
        let role = await auth.cachedUser()?.role
        let mayOffer = role.map { [Role.bauherr, .architekt].contains($0) } ?? true
        do {
            try await capture.saveDocumentDetails(
                projectId: project().id, documentId: id, details: details, withOffer: mayOffer)
            await sync.requestSync()
            if !mayOffer, details.kind == DocumentKind.offer.rawValue, details.tradeId != nil { alert = .offerForbidden }
        } catch {
            fail("saveDocumentDetails", error)
        }
    }

    // MARK: - helpers

    /// Refusals of an import have their own texts; every other failure is a storage failure.
    private static func alert(for error: CaptureError) -> AppAlert {
        switch error {
        case .notPDF: .importNotPDF
        case .tooLarge: .importTooLarge
        default: .saveFailed
        }
    }

    // MARK: - M9 actions

    var live: Bool { true }

    func setPreference(_ key: String, _ on: Bool) async {
        guard let repository else { return }
        do {
            try await repository.setPreference(key, on)
        } catch {
            fail("setPreference", error)
            return
        }
        // Only the notification switches matter to the backend (deadline-reminders reads notifyDeadlines).
        do { try await auth.updatePrefs(await repository.preferences()) } catch {
            Self.log.warning("updatePrefs failed: \(String(describing: error), privacy: .public)")
        }
    }

    func resolveDefect(_ defectId: String, on day: Date?, photo: Data?) async {
        do {
            let projectId = try await project().id
            try await capture.resolveDefect(
                projectId: projectId, defectId: defectId, userId: await auth.cachedUser()?.id,
                at: day.flatMap { DefectResolve.time(day: $0, now: clock()) }, photo: photo)
            await sync.requestSync()
        } catch {
            fail("resolveDefect", error)
        }
    }

    func takeResolutionPhoto() async -> Data? {
        guard begin("resolutionPhoto") else { return nil }
        defer { finish("resolutionPhoto") }
        return await takePhoto()
    }

    func remindDefect(_ defectId: String) async -> MailPreview? {
        guard let repository,
              let defect = try? await repository.defects().first(where: { $0.id == defectId }) else { return nil }
        let firm = try? await repository.firms().first { $0.name == defect.responsible }
        return await preview(
            to: firm, kind: FirmMail.defectReminder, refId: defectId, title: defect.title, deadlineLabel: defect.deadlineLabel)
    }

    func remindOffer(_ offerId: String) async -> MailPreview? {
        guard let repository, let offer = try? await repository.offers(tradeId: nil).first(where: { $0.id == offerId })
        else { return nil }
        let firm = try? await repository.firms().first { $0.id == offer.firmId }
        return await preview(to: firm, kind: FirmMail.offerReminder, refId: offerId)
    }

    /// W5/MA-23a: a firm with an address gets „E-Mail-Vorschau“ (the text of `composeMail`, `FirmMail`); one without
    /// it the hint as before (MA-23d). Nothing is written here: only `sendMail` writes the `outgoing` row.
    private func preview(
        to firm: Firm?, kind: String, refId: String, title: String? = nil, deadlineLabel: String? = nil, price: String? = nil
    ) async -> MailPreview? {
        guard let firm, let email = firm.email, !email.isEmpty else {
            alert = .noFirmEmail
            return nil
        }
        let address = try? await project().address
        guard let mail = FirmMail.compose(
            kind: kind, firmName: firm.name, address: address, title: title, deadlineLabel: deadlineLabel, price: price)
        else { return nil }
        return MailPreview(kind: kind, refId: refId, firmId: firm.id, firmName: firm.name, email: email, mail: mail)
    }

    func sendMail(_ preview: MailPreview) async {
        if preview.kind == FirmMail.award {
            if await award(preview.refId) { alert = .awardQueued }
            return
        }
        do {
            let projectId = try await project().id
            _ = try await capture.queueMail(
                projectId: projectId, kind: preview.kind, refId: preview.refId, firmId: preview.firmId,
                userId: await auth.cachedUser()?.id)
            await sync.requestSync()
            alert = .reminderQueued
        } catch {
            fail("queueMail", error)
        }
    }

    /// W7, after the system confirmation: with a firm address the preview comes first (MA-23a, the award waits for
    /// „Senden“); without one the award goes ahead and says so, as before (MA-23d).
    func awardOffer(_ offerId: String) async -> MailPreview? {
        guard let repository, let offer = try? await repository.offers(tradeId: nil).first(where: { $0.id == offerId })
        else { return nil }
        let firm = try? await repository.firms().first { $0.id == offer.firmId }
        if let firm, !(firm.email ?? "").isEmpty {
            return await preview(to: firm, kind: FirmMail.award, refId: offerId, price: offer.price)
        }
        if await award(offerId) { alert = .noFirmEmail }
        return nil
    }

    private func award(_ offerId: String) async -> Bool {
        do {
            let projectId = try await project().id
            try await capture.awardOffer(projectId: projectId, offerId: offerId, userId: await auth.cachedUser()?.id)
            await sync.requestSync()
            return true
        } catch {
            fail("awardOffer", error)
            return false
        }
    }

    func askOffer(_ offerId: String) async {
        guard let repository, let offer = try? await repository.offers(tradeId: nil).first(where: { $0.id == offerId })
        else { return }
        let firm = try? await repository.firms().first { $0.id == offer.firmId }
        guard let email = firm?.email, !email.isEmpty else {
            alert = .noFirmEmail
            return
        }
        var parts = URLComponents()
        parts.scheme = "mailto"
        parts.path = email
        parts.queryItems = [URLQueryItem(name: "subject", value: String(localized: "Rückfrage zu Ihrem Angebot (\(offer.firm), \(offer.price))"))]
        guard let url = parts.url, await openURL(url) else {
            alert = .noMailApp
            return
        }
    }

    func markNotificationRead(_ id: String) async {
        await markAllNotificationsRead([id])
    }

    func markAllNotificationsRead(_ ids: [String]) async {
        guard !ids.isEmpty else { return }
        do {
            let projectId = try await project().id
            try await capture.markNotificationsRead(projectId: projectId, ids: ids)
            await sync.requestSync()
        } catch {
            fail("markNotificationsRead", error)
        }
    }

    func pdfFile(_ source: PdfSource, _ id: String) async -> URL? {
        if source == .resolvedReport { return await resolvedReportFile(id) }
        guard let pdfs else { return nil }
        do {
            return try await pdfs.file(source, id)
        } catch {
            Self.log.warning("PDF failed: \(String(describing: error), privacy: .public)")
            alert = FailureTexts.of(error) ?? .downloadFailed
            return nil
        }
    }

    func sharePdf(_ source: PdfSource, _ id: String, title: String) async {
        if source == .resolvedReport {
            if let url = await resolvedReportFile(id) { share(url, title) }
            return
        }
        guard let pdfs, await pdfs.hasFile(source, id) else {
            alert = .noFile
            return
        }
        guard let url = await pdfFile(source, id) else { return }
        share(url, title)
    }

    /// docs/ux-review-3.md UX3-2: the trades with resolved defects, by phase.
    func resolvedReportTrades() async -> [String] {
        guard let projectId = try? await project().id, let rows = try? await reportRows(projectId) else { return [] }
        return ResolvedReport.trades(rows, tradeOrder: data?.tradeOrder ?? [])
    }

    /// UX3-2: the defects resolved in the app plus, in the demo, the prototype rows screen 44 shows for the count.
    private func reportRows(_ projectId: String) async throws -> [ResolvedDefectRow] {
        guard let projectStore else { return [] }
        let live = try await projectStore.resolvedDefects(projectId: projectId)
        let total = Int((try? await repository?.resolvedDefects().count) ?? "") ?? live.count
        return ResolvedReport.entries(live: live, total: total)
    }

    /// UX3-2: the report „Behobene Mängel“ of `tradeId`, made now from the device's data into a temporary file; neither
    /// stored as a document nor synced. Signed protocols are not touched.
    private func resolvedReportFile(_ tradeId: String) async -> URL? {
        guard projectStore != nil else { return nil }
        do {
            let project = try await project()
            let rows = try await reportRows(project.id)
            let files = files
            func photo(_ id: String) -> URL? {
                (try? files.url(projectId: project.id, kind: .photos, id: id)).flatMap {
                    FileManager.default.fileExists(atPath: $0.path) ? $0 : nil
                }
            }
            let report = ResolvedReport.make(
                tradeId: tradeId, tradeName: data?.tradeNames[tradeId] ?? tradeId, address: project.address, rows: rows,
                now: clock(), hasPhoto: { photo($0) != nil })
            var images: [String: ProtocolImage] = [:]
            for id in report.items.compactMap(\.photo) {
                if let url = photo(id), let bytes = try? Data(contentsOf: url), let image = ProtocolImage.thumbnail(of: bytes) {
                    images[id] = image
                }
            }
            let directory = FileManager.default.temporaryDirectory.appendingPathComponent("reports", isDirectory: true)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let name = "\(report.title) \(report.tradeName)".replacingOccurrences(of: "/", with: "-")
            let url = directory.appendingPathComponent("\(name).pdf")
            try ProtocolPDFWriter.resolvedReport(report, images: images).write(to: url, options: .atomic)
            return url
        } catch {
            fail("resolvedReport", error)
            return nil
        }
    }

    func openProtocol(_ tradeId: String) async -> Bool {
        if let pdfs, await pdfs.hasFile(.signedProtocol, tradeId) { return true }
        alert = .noProtocol
        return false
    }

    func changeDocument(_ id: String, tradeId: String?, kind: String?) async {
        do {
            let projectId = try await project().id
            try await capture.updateDocument(projectId: projectId, documentId: id, tradeId: tradeId, kind: kind)
            await sync.requestSync()
        } catch {
            fail("updateDocument", error)
        }
    }

    func setReminder(route: AppRoute, on: Bool, title: String, text: String) async {
        await recordStep(route: route, part: nil, status: nil, values: ["reminder": .bool(on)])
        await scheduleReminder(on ? Self.reminderDate(after: clock()) : nil, title, text)
    }

    /// W3: one year after today (F1), 09:00 in Berlin.
    static func reminderDate(after now: Date) -> Date? {
        var berlin = Calendar(identifier: .gregorian)
        berlin.timeZone = TimeZone(identifier: "Europe/Berlin") ?? .gmt
        guard let nextYear = berlin.date(byAdding: .year, value: 1, to: now) else { return nil }
        return berlin.date(bySettingHour: 9, minute: 0, second: 0, of: nextYear)
    }

    static let reminderId = "smoke-reminder"

    /// The local notification; asks for the permission first when it was never asked.
    private static func systemReminder(_ date: Date?, _ title: String, _ text: String) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [reminderId])
        guard let date else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = text
        var berlin = Calendar(identifier: .gregorian)
        berlin.timeZone = TimeZone(identifier: "Europe/Berlin") ?? .gmt
        let parts = berlin.dateComponents(in: berlin.timeZone, from: date)
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: DateComponents(
                calendar: berlin, timeZone: berlin.timeZone, year: parts.year, month: parts.month, day: parts.day,
                hour: parts.hour, minute: parts.minute),
            repeats: false)
        try? await center.add(UNNotificationRequest(identifier: reminderId, content: content, trigger: trigger))
    }

    func requestPasswordReset(email: String) async -> Bool {
        guard let resetURL else {
            alert = .loginNotConfigured
            return false
        }
        do {
            try await auth.createRecovery(email: email, url: resetURL)
            // The answer never says whether there is an account for the address.
            alert = .resetSent
            return true
        } catch AuthError.notConfigured {
            alert = .loginNotConfigured
        } catch {
            Self.log.warning("recovery failed: \(String(describing: error), privacy: .public)")
            alert = FailureTexts.of(error) ?? .resetFailed
        }
        return false
    }

    /// The share sheet over the top-most view controller of the key window.
    private static func systemShare(_ url: URL, _ title: String) {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard var top = scenes.compactMap(\.keyWindow).first?.rootViewController else { return }
        while let presented = top.presentedViewController { top = presented }
        let sheet = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        sheet.title = title
        sheet.popoverPresentationController?.sourceView = top.view
        top.present(sheet, animated: true)
    }

    private func fail(_ what: String, _ error: Error) {
        Self.log.warning("\(what, privacy: .public) failed: \(String(describing: error), privacy: .public)")
        alert = .saveFailed
    }

    /// `false` while the same action is running: a second tap is ignored.
    // MARK: - M10 A-P2/A-P6 writes

    /// Stored on the device at once (the screens reload); the account name and phone follow when online.
    func saveProfile(firstName: String, lastName: String, phone: String) async -> Bool {
        guard let projectStore else { return false }
        let name = [firstName, lastName].map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
            .joined(separator: " ")
        guard !name.isEmpty else {
            alert = .projectNameMissing
            return false
        }
        let number = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try await projectStore.saveProfile(name: name, phone: number)
        } catch {
            alert = .saveFailed
            return false
        }
        Task { await guarded("updateProfile") { try await auth.updateProfile(name: name, phone: number) } }
        alert = .profileSaved
        return true
    }

    /// Only bauherr and architekt write trades (`lead` table); a known other role is told so, no role (no backend)
    /// goes ahead and the server decides. In the demo the trade of the current phase is never deleted (it would come
    /// back, I17); a real project recalculates its phase and moves the following trades up (docs/gewerke-verwalten.md).
    func deleteTrade(_ tradeId: String) async -> Bool {
        guard let projectStore, let repository else { return false }
        if let role = await auth.cachedUser()?.role, ![Role.bauherr, .architekt].contains(role) {
            alert = .tradeDeleteForbidden
            return false
        }
        do {
            let current = try await project()
            let demo = await repository.isDemoProject()
            if demo, tradeId == current.phase.tradeId || tradeId == projectStore.fixturePhaseTradeId {
                alert = .tradeDeletePhase
                return false
            }
            guard try await projectStore.deleteTrade(projectId: current.id, tradeId: tradeId, renumber: !demo) else {
                alert = .saveFailed
                return false
            }
        } catch {
            alert = .saveFailed
            return false
        }
        await sync.requestSync()
        return true
    }

    func loadTradeSuggestions() async -> [String] {
        guard let projectStore, let id = try? await project().id else { return TradeNewCopy.extra }
        return (try? await projectStore.tradeSuggestions(projectId: id)) ?? TradeNewCopy.extra
    }

    /// docs/gewerke-verwalten.md (GV-A3): lead roles only, like „Gewerk löschen“; real projects only; an empty name, a
    /// bad date or a name the project has is told.
    func addTrade(name: String, after: String?, start: String, end: String) async -> Bool {
        guard let projectStore, let repository, !(await repository.isDemoProject()) else { return false }
        if let role = await auth.cachedUser()?.role, ![Role.bauherr, .architekt].contains(role) {
            alert = .tradeAddForbidden
            return false
        }
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            alert = .projectNameMissing
            return false
        }
        let dates = [start, end].map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        let iso = dates.map { $0.isEmpty ? nil : Self.isoDate($0) }
        guard zip(dates, iso).allSatisfy({ $0.isEmpty || $1 != nil }) else {
            alert = .datesInvalid
            return false
        }
        do {
            switch try await projectStore.addTrade(projectId: project().id, name: name, after: after, start: iso[0], end: iso[1]) {
            case .added: alert = .tradeAdded
            case .restored: alert = .tradeRestored
            case .duplicate:
                alert = .tradeDuplicate
                return false
            case .unknownProject:
                alert = .saveFailed
                return false
            }
        } catch {
            alert = .saveFailed
            return false
        }
        await sync.requestSync()
        return true
    }

    /// docs/haus-fragen.md screen 66: the plan of the answers; `nil` outside a real project.
    func hausPlan(_ answers: HausAnswers) async -> HausPlan? {
        guard let projectStore, let repository, !(await repository.isDemoProject()), let id = try? await project().id else { return nil }
        return try? await projectStore.hausPlan(projectId: id, answers: answers)
    }

    /// docs/haus-fragen.md „Zeitplan übernehmen“: real projects only; `nil` when not stored. OB-35b/e: the Zeitplan card is
    /// settled and the draft forgotten; OB-41a: the result names the trade „Ihr Plan steht“ offers.
    func applyHausPlan(_ answers: HausAnswers) async -> HausApplied? {
        guard let projectStore, let repository, !(await repository.isDemoProject()), let id = try? await project().id else { return nil }
        // UX-33: the flow shows its own message with „Erneut versuchen“, so no alert here.
        guard let applied = try? await projectStore.applyHausPlan(projectId: id, answers: answers) else { return nil }
        repository.hausPrefs.settle(id)
        repository.hausPrefs.save(nil, projectId: id)
        await sync.requestSync()
        return applied
    }

    /// OB-35a „Nicht mehr anzeigen“: the card stays away in this project (device only); the Zeitplan reloads.
    func dismissHausCard() async {
        guard let projectStore, let repository, let id = try? await project().id else { return }
        repository.hausPrefs.settle(id)
        try? await projectStore.touch()
    }

    /// docs/ux-review-2-erster-start.md ES-3 „Ausblenden“: „Erste Schritte“ stay away in this project (device only).
    func hideFirstSteps() async {
        guard let projectStore, let repository, let id = try? await project().id else { return }
        repository.hausPrefs.setFirstSteps(.hidden, projectId: id)
        try? await projectStore.touch()
    }

    /// OB-35e: the draft of the active project's questions.
    func hausDraft() async -> HausDraft? {
        guard let repository, let id = try? await project().id else { return nil }
        return repository.hausPrefs.draft(id)
    }

    func saveHausDraft(_ draft: HausDraft?) async {
        guard let repository, let id = try? await project().id else { return }
        repository.hausPrefs.save(draft, projectId: id)
    }

    /// docs/haus-fragen.md Gewerk-Menü „Als optional markieren“ / „Fest einplanen“: lead roles in a real project only.
    func setTradeOptional(_ tradeId: String, optional: Bool) async -> Bool {
        guard let projectStore, let repository, !(await repository.isDemoProject()) else { return false }
        if let role = await auth.cachedUser()?.role, ![Role.bauherr, .architekt].contains(role) {
            alert = .tradeOptionalForbidden
            return false
        }
        do {
            guard try await projectStore.setTradeOptional(projectId: project().id, tradeId: tradeId, optional: optional) else {
                alert = .saveFailed
                return false
            }
        } catch {
            alert = .saveFailed
            return false
        }
        await sync.requestSync()
        alert = optional ? .tradeOptional : .tradeFixed
        return true
    }

    func addFirm(name: String, email: String, phone: String, contact: String, tradeId: String) async -> Bool {
        guard let projectStore else { return false }
        let firm = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let address = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !firm.isEmpty else {
            alert = .projectNameMissing
            return false
        }
        if !address.isEmpty, address.wholeMatch(of: FieldRules.emailPattern) == nil {
            alert = .inviteEmailInvalid
            return false
        }
        do {
            try await projectStore.addFirm(
                projectId: project().id, name: firm, email: address, phone: phone.trimmingCharacters(in: .whitespacesAndNewlines),
                contact: contact.trimmingCharacters(in: .whitespacesAndNewlines), tradeId: tradeId)
        } catch {
            alert = .saveFailed
            return false
        }
        await sync.requestSync()
        alert = .firmSaved
        return true
    }

    /// docs/ux-review-4.md UX4-A: real projects only (the demo is Massiv).
    func hausPrefab() async -> Bool {
        guard let projectStore, let repository, !(await repository.isDemoProject()), let id = try? await project().id else { return false }
        return (try? await projectStore.isPrefab(projectId: id)) ?? false
    }

    func houseProvider(_ tradeId: String) async -> HouseProvider? {
        guard let projectStore, let repository, !(await repository.isDemoProject()), let id = try? await project().id else { return nil }
        return try? await projectStore.houseProvider(projectId: id, tradeId: tradeId)
    }

    /// „Hausanbieter bearbeiten“ → „Sichern“: the name is required, the e-mail checked like „Firma hinzufügen“.
    func saveHouseProvider(_ provider: HouseProvider) async -> Bool {
        guard let projectStore else { return false }
        var provider = provider
        provider.name = provider.name.trimmingCharacters(in: .whitespacesAndNewlines)
        provider.email = provider.email.trimmingCharacters(in: .whitespacesAndNewlines)
        provider.phone = provider.phone.trimmingCharacters(in: .whitespacesAndNewlines)
        provider.contact = provider.contact.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !provider.name.isEmpty else {
            alert = .projectNameMissing
            return false
        }
        if !provider.email.isEmpty, provider.email.wholeMatch(of: FieldRules.emailPattern) == nil {
            alert = .inviteEmailInvalid
            return false
        }
        do {
            guard try await projectStore.saveHouseProvider(projectId: project().id, provider: provider) else {
                alert = .saveFailed
                return false
            }
        } catch {
            alert = .saveFailed
            return false
        }
        await sync.requestSync()
        alert = .firmSaved
        return true
    }

    // MARK: - M10 data (decision 2, 6)

    private static let germanDay: DateFormatter = {
        let format = DateFormatter()
        format.locale = Locale(identifier: "de_DE")
        format.calendar = Calendar(identifier: .gregorian)
        format.timeZone = TimeZone(identifier: "UTC")
        format.dateFormat = "dd.MM.yyyy"
        format.isLenient = false
        return format
    }()

    private static let isoDay: DateFormatter = {
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.calendar = Calendar(identifier: .gregorian)
        format.timeZone = TimeZone(identifier: "UTC")
        format.dateFormat = "yyyy-MM-dd"
        return format
    }()

    /// „11.01.2027“ → „2027-01-11“; `nil` for anything else (also „31.02.2027“: the round trip must match).
    static func isoDate(_ text: String) -> String? {
        guard text.wholeMatch(of: /\d{2}\.\d{2}\.\d{4}/) != nil, let date = germanDay.date(from: text),
              germanDay.string(from: date) == text else { return nil }
        return isoDay.string(from: date)
    }

    static func germanDate(_ iso: String) -> String? { isoDay.date(from: iso).map(germanDay.string(from:)) }

    func loadTradeDates(_ tradeId: String) async -> (dates: [String], schedule: Bool, remind: Bool)? {
        guard let projectStore, let dates = try? await projectStore.tradeDates(projectId: project().id, tradeId: tradeId) else {
            return nil
        }
        let texts = [dates.start, dates.end, dates.acceptance].map { $0.flatMap(Self.germanDate) ?? "" }
        return (texts, dates.showInSchedule, dates.remind)
    }

    func saveTradeDates(_ tradeId: String, dates: [String], schedule: Bool, remind: Bool) async -> PlanStep {
        guard let projectStore else { return PlanStep() }
        let trimmed = dates.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        let iso = trimmed.map { $0.isEmpty ? nil : Self.isoDate($0) }
        guard trimmed.count == 3, zip(trimmed, iso).allSatisfy({ $0.isEmpty || $1 != nil }) else {
            alert = .datesInvalid
            return PlanStep()
        }
        let result: PlanResult
        do {
            result = try await projectStore.saveTradeDates(
                projectId: project().id, tradeId: tradeId,
                dates: TradeDates(start: iso[0], end: iso[1], acceptance: iso[2], showInSchedule: schedule, remind: remind))
            guard result.stored else {
                alert = .saveFailed
                return PlanStep()
            }
        } catch {
            alert = .saveFailed
            return PlanStep()
        }
        await sync.requestSync()
        alert = .datesSaved
        return PlanStep(stored: true, replan: await replan(tradeId, result))
    }

    /// docs/gewerk-erledigt.md: lead roles only, like „Gewerk löschen“; the demo project stays as it is.
    func markTradeDone(_ tradeId: String) async -> PlanStep {
        guard let projectStore, await mayPlan(), let repository, !(await repository.isDemoProject()) else { return PlanStep() }
        let result: PlanResult
        do {
            result = try await projectStore.markTradeDone(projectId: project().id, tradeId: tradeId, today: today())
            guard result.stored else {
                alert = .saveFailed
                return PlanStep()
            }
        } catch {
            alert = .saveFailed
            return PlanStep()
        }
        await sync.requestSync()
        let replan = await replan(tradeId, result)
        if replan == nil { alert = .tradeDone }
        return PlanStep(stored: true, replan: replan)
    }

    func reopenTrade(_ tradeId: String) async -> Bool {
        guard let projectStore, await mayPlan() else { return false }
        do {
            guard try await projectStore.reopenTrade(projectId: project().id, tradeId: tradeId, today: today()) else {
                alert = .saveFailed
                return false
            }
        } catch {
            alert = .saveFailed
            return false
        }
        await sync.requestSync()
        return true
    }

    func shiftFollowing(_ tradeId: String, days: Int) async -> Bool {
        guard let projectStore, let repository, await mayPlan() else { return false }
        do {
            let followers = Set(PlanShift.followers(try await repository.trades(), of: tradeId).map(\.id))
            guard !followers.isEmpty, try await projectStore.shiftTrades(projectId: project().id, tradeIds: followers, days: days) else {
                alert = .saveFailed
                return false
            }
        } catch {
            alert = .saveFailed
            return false
        }
        await sync.requestSync()
        alert = .planShifted
        return true
    }

    // MARK: - docs/kosten-endpreis.md

    func showsCosts() async -> Bool {
        guard live, let role = await auth.cachedUser()?.role else { return live }
        return [Role.bauherr, .architekt].contains(role)
    }

    /// KO-A7: Handwerker get an alert; the demo project writes locally too.
    private func mayEditCosts() async -> Bool {
        if await showsCosts() { return true }
        alert = .costsForbidden
        return false
    }

    /// Runs one cost write; `false` (with „Speichern fehlgeschlagen.“) when it was not stored.
    private func writeCosts(_ saved: AppAlert, _ write: (ProjectStoring, String) async throws -> Bool) async -> Bool {
        guard let projectStore else { return false }
        do {
            guard try await write(projectStore, project().id) else {
                alert = .saveFailed
                return false
            }
        } catch {
            alert = .saveFailed
            return false
        }
        await sync.requestSync()
        alert = saved
        return true
    }

    func setFinalPrice(tradeId: String, text: String) async -> Bool {
        guard await mayEditCosts() else { return false }
        guard let cents = CostModel.parseInput(text) else {
            alert = .amountInvalid
            return false
        }
        let today = Self.isoDay(clock())
        return await writeCosts(.finalPriceSaved) { store, projectId in
            try await store.setFinalPrice(projectId: projectId, tradeId: tradeId, cents: cents, today: today)
        }
    }

    func saveExpense(
        id: String?, title: String, vendor: String, amount: String, date: String, tradeId: String?, receipt: ReceiptChange
    ) async -> Bool {
        guard await mayEditCosts() else { return false }
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else {
            alert = .expenseTitleMissing
            return false
        }
        guard let cents = CostModel.parseInput(amount) else {
            alert = .amountInvalid
            return false
        }
        guard let iso = CostModel.isoDate(date) else {
            alert = .expenseDateInvalid
            return false
        }
        let vendor = vendor.trimmingCharacters(in: .whitespacesAndNewlines)
        let expense = ExpenseRecord(
            id: id ?? "", title: title, vendor: vendor.isEmpty ? nil : vendor, amountCents: cents, date: iso, tradeId: tradeId,
            documentId: receipt == .remove ? "" : nil)
        let userId = await auth.cachedUser()?.id
        let capture = capture
        return await writeCosts(.expenseSaved) { store, projectId in
            // SC-5: the receipt's file first, then its row, its upload and the expense in one transaction.
            guard case let .add(picked) = receipt else {
                return try await store.saveExpense(projectId: projectId, expense: expense, userId: userId) != nil
            }
            let staged = try await capture.stageReceipt(
                projectId: projectId, tradeId: tradeId, title: DocumentSourceCopy.receiptName(title), data: picked.data)
            do {
                let saved = try await store.saveExpense(projectId: projectId, expense: expense, userId: userId, receipt: staged)
                if saved == nil { capture.discardStaged(staged) }
                return saved != nil
            } catch {
                capture.discardStaged(staged)
                throw error
            }
        }
    }

    func deleteExpense(_ id: String) async -> Bool {
        guard await mayEditCosts() else { return false }
        return await writeCosts(.expenseDeleted) { store, projectId in
            try await store.deleteExpense(projectId: projectId, expenseId: id)
        }
    }

    func saveFunding(id: String?, draft: FundingDraft) async -> Bool {
        guard await mayEditCosts() else { return false }
        let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else {
            alert = .fundingTitleMissing
            return false
        }
        guard let cents = CostModel.parseInput(draft.amount) else {
            alert = .amountInvalid
            return false
        }
        var funding = FundingRecord(id: id ?? "", kind: draft.kind.rawValue, title: title, amountCents: cents, committed: draft.committed)
        // The loan fields are optional; entered ones must be readable. Other kinds drop them.
        if draft.kind.isLoan {
            guard let drawn = CostModel.optionalAmount(draft.drawn) else {
                alert = .amountInvalid
                return false
            }
            funding.drawnCents = drawn
            let interest = draft.interest.trimmingCharacters(in: .whitespacesAndNewlines)
            if !interest.isEmpty {
                guard let bp = CostModel.parsePercent(interest) else {
                    alert = .interestInvalid
                    return false
                }
                funding.interestBp = bp
            }
            let free = draft.freeUntil.trimmingCharacters(in: .whitespacesAndNewlines)
            if !free.isEmpty {
                guard let iso = CostModel.isoDate(free) else {
                    alert = .expenseDateInvalid
                    return false
                }
                funding.freeUntil = iso
            }
        }
        let userId = await auth.cachedUser()?.id
        return await writeCosts(.fundingSaved) { store, projectId in
            try await store.saveFunding(projectId: projectId, funding: funding, userId: userId) != nil
        }
    }

    func deleteFunding(_ id: String) async -> Bool {
        guard await mayEditCosts() else { return false }
        let userId = await auth.cachedUser()?.id
        return await writeCosts(.fundingDeleted) { store, projectId in
            try await store.deleteFunding(projectId: projectId, fundingId: id, userId: userId)
        }
    }

    func saveSelfPerformed(tradeId: String, selfPerformed: Bool, estimate: String) async -> Bool {
        guard await mayEditCosts() else { return false }
        // The estimate is optional; an entered one must be an amount.
        var cents: Int64?
        if selfPerformed, !estimate.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            guard let parsed = CostModel.parseInput(estimate) else {
                alert = .amountInvalid
                return false
            }
            cents = parsed
        }
        return await writeCosts(selfPerformed ? .selfSaved : .selfRemoved) { store, projectId in
            try await store.setSelfPerformed(projectId: projectId, tradeId: tradeId, selfPerformed: selfPerformed, estimateCents: cents)
        }
    }

    func savePayment(tradeId: String, id: String?, draft: PaymentDraft) async -> Bool {
        guard await mayEditCosts() else { return false }
        let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else {
            alert = .paymentTitleMissing
            return false
        }
        var payment = PaymentRecord(id: id ?? "", tradeId: tradeId, title: title)
        if draft.fixed {
            guard let cents = CostModel.parseInput(draft.value) else {
                alert = .amountInvalid
                return false
            }
            payment.amountCents = cents
        } else {
            guard let bp = CostModel.parsePercent(draft.value) else {
                alert = .percentInvalid
                return false
            }
            payment.percentBp = bp
        }
        if draft.paid {
            guard let iso = CostModel.isoDate(draft.paidAt) else {
                alert = .expenseDateInvalid
                return false
            }
            payment.paidAt = iso
        }
        // FE-4: optional; the switch „Bezahlt“ leaves it alone.
        if !draft.dueDate.isEmpty {
            guard let iso = CostModel.isoDate(draft.dueDate) else {
                alert = .expenseDateInvalid
                return false
            }
            payment.dueDate = iso
        }
        let userId = await auth.cachedUser()?.id
        return await writeCosts(.paymentSaved) { store, projectId in
            try await store.savePayment(projectId: projectId, payment: payment, userId: userId) != nil
        }
    }

    func deletePayment(_ id: String) async -> Bool {
        guard await mayEditCosts() else { return false }
        return await writeCosts(.paymentDeleted) { store, projectId in
            try await store.deletePayment(projectId: projectId, paymentId: id)
        }
    }

    // MARK: - docs/rechnungen.md

    /// The split of „Bezahlt sichern“: every amount readable (empty = 0) and Σ = `cents`; `nil` (with an alert) else.
    private func splits(_ amounts: [(fundingId: String, text: String)], cents: Int64) -> [PaymentSplit]?? {
        var parts: [PaymentSplit] = []
        for (id, text) in amounts {
            guard let value = CostModel.optionalAmount(text) else {
                alert = .amountInvalid
                return nil
            }
            if let value, value > 0 { parts.append(PaymentSplit(fundingId: id, cents: value)) }
        }
        guard amounts.isEmpty || parts.reduce(0, { $0 + $1.cents }) == cents else {
            alert = .payUnbalanced
            return nil
        }
        return .some(parts.isEmpty ? nil : parts)
    }

    func saveInvoice(_ submission: InvoiceSubmission) async -> Bool {
        guard await mayEditCosts() else { return false }
        guard let cents = CostModel.parseInput(submission.draft.amount) else {
            alert = .invoiceAmountInvalid
            return false
        }
        guard let trade = submission.trade else {
            alert = .invoiceNoTrade
            return false
        }
        let target = submission.draft.target
        let award = trade.awardCents
        let linked = trade.payments.first { $0.documentId == submission.documentId }
        var payment: PaymentRecord
        var finalPrice: Int64?
        switch target {
        case let .payment(id):
            payment = trade.payments.first { $0.id == id } ?? PaymentRecord(id: id, tradeId: trade.tradeId, title: submission.title)
            payment.invoiceCents = cents
        case .new:
            payment = linked.flatMap { $0.title == submission.title ? $0 : nil }
                ?? PaymentRecord(id: "", tradeId: trade.tradeId, title: submission.title)
            payment.percentBp = nil
            payment.amountCents = cents
            payment.invoiceCents = cents
        case .final:
            let rest = InvoiceModel.payCents(trade: trade, target: .final, invoiceCents: cents)
            payment = linked.flatMap { $0.title == CostCopy.finalPayment ? $0 : nil }
                ?? PaymentRecord(id: "", tradeId: trade.tradeId, title: CostCopy.finalPayment)
            payment.percentBp = nil
            payment.amountCents = rest
            payment.invoiceCents = rest
        }
        payment.documentId = submission.documentId
        if let paidAt = submission.paidAt {
            guard let iso = CostModel.isoDate(paidAt) else {
                alert = .expenseDateInvalid
                return false
            }
            guard let split = splits(submission.amounts, cents: payment.paidCents(award)) else { return false }
            payment.paidAt = iso
            payment.splits = split
            if target == .final { finalPrice = cents }
        }
        var read = suggestions[submission.documentId]
        if target == .final { read = read ?? DocumentSuggestion(); read?.invoiceFinal = true }
        let today = Self.isoDay(clock())
        let userId = await auth.cachedUser()?.id
        let status = payment.paid ? CostCopy.statusPaid : CostCopy.statusOpen
        let record = payment
        return await writeCosts(submission.paidAt == nil ? .invoiceSaved : .paySaved) { store, projectId in
            try await store.saveInvoice(
                projectId: projectId, documentId: submission.documentId, payment: record, status: status, read: read,
                finalPriceCents: finalPrice, today: today, userId: userId) != nil
        }
    }

    func savePaymentSplit(paymentId: String, paidAt: String, amounts: [(fundingId: String, text: String)], cents: Int64, reopen: Bool) async -> Bool {
        guard await mayEditCosts() else { return false }
        if reopen {
            return await writeCosts(.paySaved) { store, projectId in
                try await store.setPaymentSplit(projectId: projectId, paymentId: paymentId, paidAt: nil, splits: nil)
            }
        }
        guard let iso = CostModel.isoDate(paidAt) else {
            alert = .expenseDateInvalid
            return false
        }
        guard let split = splits(amounts, cents: cents) else { return false }
        return await writeCosts(.paySaved) { store, projectId in
            try await store.setPaymentSplit(projectId: projectId, paymentId: paymentId, paidAt: iso, splits: split)
        }
    }

    /// Today in Europe/Berlin as ISO `yyyy-MM-dd`.
    nonisolated static func isoDay(_ date: Date) -> String {
        var berlin = Calendar(identifier: .gregorian)
        berlin.timeZone = TimeZone(identifier: "Europe/Berlin") ?? .current
        let p = berlin.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", p.year ?? 2000, p.month ?? 1, p.day ?? 1)
    }

    /// Only bauherr and architekt write trades; no role (no backend) goes ahead and the server decides.
    private func mayPlan() async -> Bool {
        if let role = await auth.cachedUser()?.role, ![Role.bauherr, .architekt].contains(role) {
            alert = .tradeEditForbidden
            return false
        }
        return true
    }

    /// „Plan anpassen“ asks when the end moved and following open trades exist.
    private func replan(_ tradeId: String, _ result: PlanResult) async -> PlanStep.Replan? {
        guard result.days != 0, let end = result.end, let trades = try? await repository?.trades(),
              !PlanShift.followers(trades, of: tradeId).isEmpty else { return nil }
        return PlanStep.Replan(tradeId: tradeId, days: result.days, end: end)
    }

    /// Today in Europe/Berlin as a day of `PlanShift`.
    private func today() -> Date {
        var berlin = Calendar(identifier: .gregorian)
        berlin.timeZone = TimeZone(identifier: "Europe/Berlin") ?? .current
        let p = berlin.dateComponents([.year, .month, .day], from: clock())
        return PlanShift.day(p.year ?? 2000, p.month ?? 1, p.day ?? 1)
    }

    func loadTemplates() async -> [(String, String)] {
        guard let projectStore, let own = try? await projectStore.templates(projectId: project().id) else { return [] }
        return own.map { ($0.title, $0.text) }
    }

    func defectTemplates(tradeId: String, tradeName: String) async -> [(String, String)] {
        let own = (try? await projectStore?.templates(projectId: project().id)) ?? []
        return TemplateOrder.of(own: own, tradeId: tradeId, tradeName: tradeName)
    }

    func addTemplate(title: String, text: String) async -> Bool {
        guard let projectStore else { return false }
        let name = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let body = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !body.isEmpty else {
            alert = .projectNameMissing
            return false
        }
        do {
            try await projectStore.addTemplate(projectId: project().id, title: name, text: body)
        } catch {
            alert = .saveFailed
            return false
        }
        await sync.requestSync()
        alert = .templateSaved
        return true
    }

    /// The server deletes the account (and the projects the user manages alone); then the device is signed out and
    /// wiped like a sign-out. Offline nothing happens but a hint.
    func deleteAccount() async -> Bool {
        do {
            try await projects.deleteAccount()
        } catch {
            Self.log.warning("Account deletion failed: \(String(describing: error), privacy: .public)")
            alert = FailureTexts.of(error) ?? .accountDeleteFailed
            return false
        }
        return await logOut()
    }

    static let avatarMaxBytes = 5 * 1024 * 1024

    /// JPEG or PNG by its first bytes; `nil` for anything else.
    static func avatarMime(_ bytes: Data) -> String? {
        if bytes.starts(with: [0xFF, 0xD8, 0xFF]) { return "image/jpeg" }
        if bytes.starts(with: [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]) { return "image/png" }
        return nil
    }

    /// Kept on the device first (the profile shows it at once), then uploaded under the user id. A failed upload keeps
    /// the local photo with a hint.
    func changePhoto(_ bytes: Data) async {
        guard let mime = Self.avatarMime(bytes), bytes.count <= Self.avatarMaxBytes else {
            alert = .photoInvalid
            return
        }
        do {
            try files.write(bytes, to: files.avatarURL)
            try await projectStore?.touch()
        } catch {
            alert = .saveFailed
            return
        }
        do {
            try await projects.uploadAvatar(bytes, mime: mime)
            alert = .photoSaved
        } catch {
            Self.log.warning("Avatar upload failed: \(String(describing: error), privacy: .public)")
            alert = .photoUploadFailed
        }
    }

    func exportProject() async {
        guard let projectStore else { return }
        do {
            let projectId = try await project().id
            let tables = try await projectStore.exportTables(projectId: projectId)
            let files = files
            let zip = try await Task.detached {
                try ProjectExport.write(
                    name: "baupilot-\(projectId)", tables: tables, projectDir: files.projectDir(projectId),
                    into: files.freshExportsDir())
            }.value
            share(zip, String(localized: "Daten exportieren"))
        } catch {
            Self.log.warning("Export failed: \(String(describing: error), privacy: .public)")
            alert = .exportFailed
        }
    }

    func setAppearance(_ value: String) async {
        await guarded("setAppearance") { try await projectStore?.setAppearance(value) }
    }

    func changePassword(old: String, new: String) async {
        guard new.count >= 8 else {
            alert = .passwordTooShort
            return
        }
        do {
            try await auth.updatePassword(new, old: old)
            alert = .passwordChanged
        } catch {
            // FB-18d: a 401 here is the wrong current password, so only network and server get their own text.
            alert = FailureTexts.network(error) ?? .passwordFailed
        }
    }

    func loadResolved() async -> (rows: [ResolvedRow], total: Int)? {
        guard let projectStore else { return nil }
        do {
            let projectId = try await project().id
            let live = try await projectStore.resolvedDefects(projectId: projectId)
            let day = DateFormatter()
            day.locale = Locale(identifier: "de_DE")
            day.timeZone = TimeZone(identifier: "Europe/Berlin")
            day.dateFormat = "dd.MM."
            let files = files
            let rows: [ResolvedRow] = live.map { defect in
                // FE-8: the photo's file when it is on this device, else the placeholder.
                let photo: URL?? = defect.photoId.map { id in
                    (try? files.url(projectId: projectId, kind: .photos, id: id)).flatMap {
                        FileManager.default.fileExists(atPath: $0.path) ? $0 : nil
                    }
                }
                return (
                    defect.title, defect.meta, defect.resolvedAt.map { String(localized: "behoben ") + day.string(from: $0) } ?? "",
                    photo: photo, trade: data?.tradeNames[defect.tradeId] ?? "")
            }
            let total = Int((try? await repository?.resolvedDefects().count) ?? "") ?? rows.count
            return (rows, total)
        } catch {
            return nil
        }
    }

    // MARK: - M10 S1 projects

    func loadProjects() async -> [ProjectSummary] {
        guard let projectStore else { return [] }
        let userId = await auth.cachedUser()?.id
        do { return try await projectStore.summaries(userId: userId) } catch {
            Self.log.warning("projects failed: \(String(describing: error), privacy: .public)")
            return []
        }
    }

    func switchProject(_ projectId: String) async -> Bool {
        guard let projectStore else { return false }
        await guarded("switchProject") { try await projectStore.setActive(projectId) }
        return true
    }

    /// S1: the server first (team and project row, only bauherr), then the device: a project that exists only here
    /// could never sync. Offline the creation is refused with an alert.
    func createProject(_ project: NewProject) async -> Bool {
        guard let projectStore else { return false }
        let name = project.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            alert = .projectNameMissing
            return false
        }
        guard begin("project") else { return false }
        defer { finish("project") }
        let projectId = "p" + String(UUID().uuidString.lowercased().replacingOccurrences(of: "-", with: "").prefix(16))
        do {
            try await projects.create(projectId: projectId, name: name)
        } catch RemoteError.forbidden {
            alert = .projectCreateForbidden
            return false
        } catch {
            Self.log.warning("project create failed: \(String(describing: error), privacy: .public)")
            // FB-18d: the role refusal above keeps its precise text; network and server failures say what happened.
            alert = FailureTexts.of(error) ?? .projectCreateFailed
            return false
        }
        do {
            let user = await auth.cachedUser()
            try await projectStore.create(
                projectId: projectId, project: project, userId: user?.id, role: ProjectRole.bauherr.rawValue,
                owner: await auth.account())
        } catch {
            Self.log.warning("project store failed: \(String(describing: error), privacy: .public)")
            alert = .saveFailed
            return false
        }
        // ES-3: a project created on this device shows „Erste Schritte“.
        repository?.hausPrefs.setFirstSteps(.open, projectId: projectId)
        await sync.requestSync()
        return true
    }

    func knownRole() async -> Role? { await auth.cachedUser()?.role }

    /// RO-24d: only the team `owner` (who created the project) invites; an unknown own membership keeps the form.
    func mayInvite(_ members: [ProjectMember]) async -> Bool {
        guard let id = await auth.cachedUser()?.id else { return true }
        return members.first { $0.userId == id }?.owner != false
    }

    func loadMembers() async -> [ProjectMember] {
        do {
            return try await projects.members(projectId: project().id)
        } catch {
            Self.log.warning("members failed: \(String(describing: error), privacy: .public)")
            return []
        }
    }

    func invite(email: String, role: ProjectRole, replacing: String?) async -> Bool {
        let address = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard address.wholeMatch(of: FieldRules.emailPattern) != nil else {
            alert = .inviteEmailInvalid
            return false
        }
        guard let inviteURL else {
            alert = .loginNotConfigured
            return false
        }
        guard begin("invite") else { return false }
        defer { finish("invite") }
        do {
            let projectId = try await project().id
            // A changed invitation: Appwrite keeps one membership per address, so the old one goes first.
            if let replacing { try await projects.cancelInvitation(projectId: projectId, membershipId: replacing) }
            try await projects.invite(projectId: projectId, email: address, role: role, url: inviteURL.absoluteString)
            // ES-2 step 3: pending invitations are not visible offline, so this device remembers the invitation.
            repository?.hausPrefs.markInvited(projectId)
            try? await projectStore?.touch()
            alert = .inviteSent
            return true
        } catch RemoteError.forbidden {
            alert = .inviteForbidden
        } catch {
            Self.log.warning("invite failed: \(String(describing: error), privacy: .public)")
            alert = FailureTexts.of(error) ?? .inviteFailed
        }
        return false
    }

    func cancelInvitation(_ membershipId: String) async -> Bool {
        guard begin("invite") else { return false }
        defer { finish("invite") }
        do {
            try await projects.cancelInvitation(projectId: project().id, membershipId: membershipId)
            alert = .inviteCancelled
            return true
        } catch RemoteError.forbidden {
            alert = .inviteForbidden
        } catch {
            Self.log.warning("cancel invitation failed: \(String(describing: error), privacy: .public)")
            alert = FailureTexts.of(error) ?? .inviteCancelFailed
        }
        return false
    }

    /// S1: accepting signs the app in as the invited user (Appwrite sets the session), so a different signed-in account
    /// is refused first. The project arrives with the next sync and becomes the active one.
    func acceptInvitation(_ invitation: Invitation) async -> Bool {
        if let current = await auth.cachedUser()?.id, current != invitation.userId {
            alert = .inviteOtherAccount
            return false
        }
        guard begin("invite") else { return false }
        defer { finish("invite") }
        do {
            try await projects.accept(invitation)
            let user = try await auth.adoptSession()
            try? await projectStore?.preselect(invitation.projectId)
            loginFollowUp = Task { await self.afterLogin(user) }
            alert = .inviteAccepted
            return true
        } catch {
            Self.log.warning("accept failed: \(String(describing: error), privacy: .public)")
            alert = FailureTexts.of(error) ?? .inviteAcceptFailed
            return false
        }
    }

    private func begin(_ key: String) -> Bool {
        inFlight.insert(key).inserted
    }

    private func finish(_ key: String) {
        inFlight.remove(key)
    }

    private func guarded(_ what: String, _ step: () async throws -> Void) async {
        do { try await step() } catch {
            Self.log.warning("\(what, privacy: .public) failed: \(String(describing: error), privacy: .public)")
        }
    }
}
