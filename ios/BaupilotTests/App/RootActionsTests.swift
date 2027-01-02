import UIKit
import XCTest
@testable import Baupilot

/// A `CaptureRepository` that records its calls and fails on demand.
private final class RecordingCapture: CaptureRepository, @unchecked Sendable {
    private let lock = NSLock()
    private var calls: [String] = []
    private var failure: CaptureError?

    var log: [String] { lock.withLock { calls } }

    func fail(with error: CaptureError?) { lock.withLock { failure = error } }

    private func record(_ call: String) throws {
        try lock.withLock {
            calls.append(call)
            if let failure { throw failure }
        }
    }

    func recordStep(
        projectId: String, route: AppRoute, part: String?, status: StepStatus?, values: [String: WireJSON]
    ) async throws -> String {
        try record("recordStep \(projectId) \(StepKeys.of(route, part: part) ?? "-") \(status?.rawValue ?? "-")")
        return "st_1"
    }

    func addStepPhoto(projectId: String, route: AppRoute, part: String?, jpeg: Data) async throws -> String {
        try record("addStepPhoto \(projectId) \(StepKeys.of(route, part: part) ?? "-") \(jpeg.count)")
        return "ph_1"
    }

    func addDraftPhoto(projectId: String, draftId: String, jpeg: Data) async throws -> String {
        try record("addDraftPhoto \(projectId) \(draftId) \(jpeg.count)")
        return "ph_2"
    }

    func discardDraft(draftId: String) async throws {
        try record("discardDraft \(draftId)")
    }

    func saveDefect(
        projectId: String, draftId: String, tradeId: String, stepKey: String?, values: DefectFormValues
    ) async throws -> String {
        try record("saveDefect \(projectId) \(draftId) \(tradeId) \(stepKey ?? "-") \(values.description)")
        return draftId
    }

    func importDocument(
        projectId: String, tradeId: String?, kind: String, fileName: String?, data: Data
    ) async throws -> String {
        try record("importDocument \(projectId) \(tradeId ?? "-") \(kind) \(fileName ?? "-") \(data.count)")
        return "dc_1"
    }

    func stageReceipt(projectId: String, tradeId: String?, title: String, data: Data) async throws -> DocumentWrite {
        try record("stageReceipt \(projectId) \(tradeId ?? "-") \(title) \(data.count)")
        return DocumentWrite(
            projectId: projectId, id: "dc_r", kind: "invoice", tradeId: tradeId, title: title, meta: "PDF · 28.12.2026",
            sha256: "", sizeBytes: Int64(data.count), path: "documents/dc_r.pdf", importedAt: "2026-12-28T10:00:00Z",
            stamp: .zero)
    }

    func discardStaged(_ document: DocumentWrite) {
        try? record("discardStaged \(document.id)")
    }

    func saveSignOff(
        projectId: String, inspectionId: String, strokes: SignatureStrokes, protocol: ExportedProtocol
    ) async throws -> String {
        try record("saveSignOff \(projectId) \(inspectionId)")
        return `protocol`.doc.protocolId
    }

    func ensureMember(projectId: String, userId: String, role: String) async throws {
        try record("ensureMember \(projectId) \(userId) \(role)")
    }

    func deleteProject(projectId: String) async throws {
        try record("deleteProject \(projectId)")
    }
}

@MainActor
private struct NoPresenter: OAuthPresenter {
    func authenticate(url: URL, callbackScheme: String) async throws -> URL { url }
}

@MainActor
final class RootActionsTests: XCTestCase {
    private let step = AppRoute.inspectionStep(tradeId: "shell", elementId: "W1", step: 2)
    private let projectId = "musterweg-12"
    private let jpeg = Data([0xFF, 0xD8, 1, 2])
    private var roots: [URL] = []

    override func tearDown() async throws {
        for root in roots { try? FileManager.default.removeItem(at: root) }
        roots = []
    }

    // MARK: - harness

    private struct Harness {
        let actions: RootActions
        let capture: RecordingCapture
        let auth: FakeAuth
        let log: CallLog
        let push: FakePushRegistrar
        let photos: FakePhotoSource
        let documents: FakeDocumentSource
        let haptics: FakeHaptics
        let files: FileStore
    }

    private func tempFiles() throws -> FileStore {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("rootactions-\(UUID().uuidString)")
        roots.append(root)
        let files = FileStore(root: root)
        try files.prepareRoot()
        return files
    }

    private func harness(
        outcome: Result<AuthUser, AuthError> = .success(AuthUser(id: "u1", role: .bauherr)),
        photo: Data? = Data([0xFF, 0xD8, 1, 2]), document: PickedDocument? = nil, push: Bool = true,
        repository: CaptureRepository? = nil, files shared: FileStore? = nil, requeue: (@Sendable () async throws -> Void)? = nil
    ) async throws -> Harness {
        let log = CallLog()
        let capture = RecordingCapture()
        let auth = FakeAuth(outcome, shared: log)
        let photos = FakePhotoSource(result: photo)
        let documents = FakeDocumentSource(result: document)
        let haptics = FakeHaptics()
        let files = try shared ?? tempFiles()
        let project = try await MockRepository.bundled().project()
        var register: (@MainActor () async -> Void)?
        if push { register = { log.add("push.register") } }
        let pushRegistrar = FakePushRegistrar(log: log)
        let actions = RootActions(
            auth: auth, capture: repository ?? capture, sync: FakeScheduler(log: log),
            push: pushRegistrar, photos: photos, documents: documents, haptics: haptics,
            files: files, clock: { Date(timeIntervalSince1970: 1_797_588_000) }, presenter: NoPresenter(),
            project: { project },
            requeueParked: requeue ?? { log.add("requeue") },
            registerForPush: register,
            tracker: DefectDraftTracker(makeId: { "df_fixed" }))
        actions.data = try await AppData.load(from: MockRepository.bundled())
        return Harness(
            actions: actions, capture: capture, auth: auth, log: log, push: pushRegistrar, photos: photos, documents: documents,
            haptics: haptics, files: files)
    }

    private func navigation(_ paths: [AppTab: [AppRoute]], tab: AppTab = .inspections) -> AppNavigation {
        var navigation = AppNavigation()
        navigation.logIn()
        navigation.selectedTab = tab
        navigation.paths = paths
        return navigation
    }

    private func strokes() -> SignatureStrokes {
        var strokes = SignatureStrokes(bounds: CGRect(x: 0, y: 0, width: 300, height: 100))
        strokes.begin(at: CGPoint(x: 10, y: 10))
        strokes.extend(to: CGPoint(x: 100, y: 50))
        strokes.end()
        return strokes
    }

    private let form = DefectFormValues(
        severity: 1, deadlineIndex: 0, deadlineText: "Fr, 15.01.2027", notify: true, description: "Riss")

    // MARK: - login

    func testLoginSuccessSequence() async throws {
        let h = try await harness()
        let ok = await h.actions.logIn(email: "a@b.c", password: "pw")
        XCTAssertTrue(ok)
        XCTAssertNil(h.actions.alert)
        await h.actions.loginFollowUp?.value
        XCTAssertEqual(h.auth.calls, ["logIn a@b.c"])
        XCTAssertEqual(h.log.all, ["requeue", "push.register", "sync.start", "sync.request"])
        XCTAssertEqual(h.capture.log, ["ensureMember \(projectId) u1 bauherr"])
    }

    func testLoginWithoutRoleOrPushConfigurationSkipsThoseSteps() async throws {
        let h = try await harness(outcome: .success(AuthUser(id: "u1", role: nil)), push: false)
        _ = await h.actions.logIn(email: "a@b.c", password: "pw")
        await h.actions.loginFollowUp?.value
        XCTAssertEqual(h.log.all, ["requeue", "sync.start", "sync.request"])
        XCTAssertEqual(h.capture.log, [])
    }

    func testFailingFollowUpStepDoesNotBlockTheNext() async throws {
        struct Boom: Error {}
        let h = try await harness(requeue: { throw Boom() })
        let ok = await h.actions.logIn(email: "a@b.c", password: "pw")
        XCTAssertTrue(ok)
        await h.actions.loginFollowUp?.value
        XCTAssertEqual(h.log.all, ["push.register", "sync.start", "sync.request"])
        XCTAssertEqual(h.capture.log, ["ensureMember \(projectId) u1 bauherr"])
    }

    /// docs/ux-review-rollen.md RO-24a/d: the role is the cached user's; only the team `owner` invites, an unknown own
    /// membership (no members, no user) keeps the form.
    func testKnownRoleAndMayInvite() async throws {
        let h = try await harness()
        let creator = ProjectMember(name: "A", email: "a@b.de", role: .bauherr, pending: false, owner: true, userId: "u0")
        let member = ProjectMember(name: "B", email: "b@b.de", role: .handwerker, pending: false, owner: false, userId: "u1")
        let owner = ProjectMember(name: "B", email: "b@b.de", role: .bauherr, pending: false, owner: true, userId: "u1")
        let noUser = (await h.actions.knownRole(), await h.actions.mayInvite([creator, member]))
        XCTAssertNil(noUser.0)
        XCTAssertTrue(noUser.1)
        h.auth.setCached(AuthUser(id: "u1", role: .handwerker))
        let role = await h.actions.knownRole()
        let empty = await h.actions.mayInvite([])
        let unknown = await h.actions.mayInvite([creator])
        let notOwner = await h.actions.mayInvite([creator, member])
        let isOwner = await h.actions.mayInvite([owner])
        XCTAssertEqual(role, .handwerker)
        XCTAssertTrue(empty)
        XCTAssertTrue(unknown)
        XCTAssertFalse(notOwner)
        XCTAssertTrue(isOwner)
    }

    /// „Einladung ändern“ / „Erneut senden“ withdraw the open invitation before the new one goes out; a failed
    /// withdrawal sends nothing. „Einladung zurückziehen“ deletes the membership.
    func testChangingAndWithdrawingAnInvitation() async throws {
        let h = try await harness()
        let projects = RecordingProjects()
        h.actions.projects = projects
        h.actions.inviteURL = URL(string: "https://invite.example/")
        let projectId = try await MockRepository.bundled().project().id

        let changed = await h.actions.invite(email: " neu@example.com ", role: .architekt, replacing: "m1")
        XCTAssertTrue(changed)
        XCTAssertEqual(projects.log, ["cancel \(projectId) m1", "invite \(projectId) neu@example.com architekt"])
        XCTAssertEqual(h.actions.alert, .inviteSent)

        let withdrawn = await h.actions.cancelInvitation("m2")
        XCTAssertTrue(withdrawn)
        XCTAssertEqual(projects.log.last, "cancel \(projectId) m2")
        XCTAssertEqual(h.actions.alert, .inviteCancelled)

        projects.failCancel = .permanent("membership_not_found")
        let failedChange = await h.actions.invite(email: "neu@example.com", role: .architekt, replacing: "m3")
        XCTAssertFalse(failedChange)
        XCTAssertEqual(projects.log.last, "cancel \(projectId) m3")
        XCTAssertEqual(h.actions.alert, .inviteFailed)
        let failedCancel = await h.actions.cancelInvitation("m4")
        XCTAssertFalse(failedCancel)
        XCTAssertEqual(h.actions.alert, .inviteCancelFailed)
        projects.failCancel = .forbidden
        _ = await h.actions.cancelInvitation("m5")
        XCTAssertEqual(h.actions.alert, .inviteForbidden)
    }

    /// MA-23a: without the store nothing is shown and nothing is written.
    func testMailWithoutAStoreShowsNoPreview() async throws {
        let h = try await harness()
        let reminder = await h.actions.remindDefect("defect-window-f2")
        let award = await h.actions.awardOffer("offer-wagner")
        XCTAssertNil(reminder)
        XCTAssertNil(award)
    }

    func testLoginRefusalsShowTheirAlertAndStartNothing() async throws {
        let cases: [(AuthError, String?)] = [
            (.invalidCredentials, "Anmeldung fehlgeschlagen. E-Mail und Passwort prüfen."),
            (.offline, "Keine Internetverbindung. Prüfen Sie Ihr Netz und versuchen Sie es erneut."),
            (.serverDown, "Der Server antwortet gerade nicht. Versuchen Sie es in ein paar Minuten erneut."),
            (.rateLimited, "Zu viele Versuche. Bitte später erneut versuchen."),
            (.notConfigured, "Backend nicht eingerichtet."),
            (.unknown, "Anmeldung fehlgeschlagen."),
            (.cancelled, nil),
        ]
        for (error, text) in cases {
            let h = try await harness(outcome: .failure(error))
            let ok = await h.actions.logIn(email: "a@b.c", password: "pw")
            XCTAssertFalse(ok, "\(error)")
            XCTAssertEqual(h.actions.alert?.text, text, "\(error)")
            XCTAssertNil(h.actions.loginFollowUp)
            XCTAssertEqual(h.log.all, [])
        }
    }

    // MARK: - Konto erstellen (screen 51)

    func testRegistrationChecksBeforeTheServerThenSignsIn() async throws {
        let cases: [(String, String, String, String)] = [
            ("", "", "a@b.de", "lang-genug", "Bitte einen Namen eingeben."),
            ("Erika", "Muster", "keine-mail", "lang-genug", "Bitte eine gültige E-Mail-Adresse eingeben."),
            ("Erika", "Muster", "a@b.de", "kurz", "Das Passwort braucht mindestens 8 Zeichen."),
        ].map { ($0.0, $0.2, $0.3, $0.4) }
        for (first, email, password, text) in cases {
            let h = try await harness()
            let ok = await h.actions.register(firstName: first, lastName: first.isEmpty ? "" : "Muster", email: email, password: password)
            XCTAssertFalse(ok, text)
            XCTAssertEqual(h.actions.alert?.text, text)
            XCTAssertEqual(h.auth.calls, [])
        }
        let h = try await harness()
        let ok = await h.actions.register(firstName: " Erika ", lastName: "Muster", email: " erika@b.de ", password: "lang-genug")
        XCTAssertTrue(ok)
        await h.actions.loginFollowUp?.value
        await h.actions.verificationFollowUp?.value
        // Without a verify page (no reset URL configured) no confirmation mail is asked for.
        XCTAssertEqual(h.auth.calls, ["register erika@b.de Erika Muster"])
        XCTAssertEqual(h.log.all, ["requeue", "push.register", "sync.start", "sync.request"])
    }

    func testRegistrationAsksForTheConfirmationMail() async throws {
        let h = try await harness()
        h.actions.verifyURL = URL(string: "https://links.mybaupilot.app/verify/")
        let ok = await h.actions.register(firstName: "Erika", lastName: "Muster", email: "erika@b.de", password: "lang-genug")
        XCTAssertTrue(ok)
        await h.actions.verificationFollowUp?.value
        XCTAssertEqual(h.auth.calls, ["register erika@b.de Erika Muster", "createVerification https://links.mybaupilot.app/verify/"])
    }

    /// docs/willkommen-und-bestaetigung.md WB-3: „Erneut senden“ in the reminder and what the alert says.
    func testResendingTheConfirmationMailSaysHowItWent() async throws {
        let h = try await harness()
        h.actions.verifyURL = URL(string: "https://links.mybaupilot.app/verify/")
        await h.actions.resendVerification()
        XCTAssertEqual(h.auth.calls, ["createVerification https://links.mybaupilot.app/verify/"])
        XCTAssertEqual(h.actions.alert?.text, "Die E-Mail ist unterwegs.")
        for (error, text) in [
            (AppwriteAuth.Failure(status: 429, type: "general_rate_limit_exceeded", offline: false) as Error, "Bitte später erneut versuchen."),
            (AppwriteAuth.Failure(status: nil, type: nil, offline: true), "Keine Internetverbindung. Prüfen Sie Ihr Netz und versuchen Sie es erneut."),
            (AppwriteAuth.Failure(status: 503, type: nil, offline: false), "Der Server antwortet gerade nicht. Versuchen Sie es in ein paar Minuten erneut."),
            (AppwriteAuth.Failure(status: 400, type: "general_argument_invalid", offline: false), "Der Link konnte nicht angefordert werden."),
        ] {
            h.actions.alert = nil
            h.auth.verificationError = error
            await h.actions.resendVerification()
            XCTAssertEqual(h.actions.alert?.text, text)
        }
    }

    func testTheReminderStateComesFromTheAccount() async throws {
        let h = try await harness()
        let unknown = await h.actions.emailVerified()
        XCTAssertNil(unknown)
        h.auth.verified = false
        let no = await h.actions.emailVerified()
        XCTAssertEqual(no, false)
        // Without a backend (the demo, the snapshots) nothing is known.
        let none = await NoAppActions().emailVerified()
        XCTAssertNil(none)
    }

    func testALoginAsksForNoConfirmationMail() async throws {
        let h = try await harness()
        h.actions.verifyURL = URL(string: "https://links.mybaupilot.app/verify/")
        _ = await h.actions.logIn(email: "erika@b.de", password: "lang-genug")
        await h.actions.loginFollowUp?.value
        XCTAssertNil(h.actions.verificationFollowUp)
    }

    func testRegistrationRefusalsShowTheirAlert() async throws {
        for (error, text) in [
            (AuthError.emailTaken, "Zu dieser E-Mail gibt es schon ein Konto. Bitte anmelden."),
            (.invalidRegistration, "Das Konto konnte so nicht angelegt werden. Bitte ein anderes Passwort wählen."),
            (.notConfigured, "Backend nicht eingerichtet."),
        ] {
            let h = try await harness(outcome: .failure(error))
            let ok = await h.actions.register(firstName: "Erika", lastName: "Muster", email: "erika@b.de", password: "lang-genug")
            XCTAssertFalse(ok)
            XCTAssertEqual(h.actions.alert?.text, text)
        }
    }

    func testAppleLoginUsesTheAppleFlowAndCancellationShowsNoAlert() async throws {
        let h = try await harness()
        let ok = await h.actions.logInWithApple()
        XCTAssertTrue(ok)
        XCTAssertEqual(h.auth.calls, ["logInWithApple"])
        await h.actions.loginFollowUp?.value

        let cancelled = try await harness(outcome: .failure(.cancelled))
        let refused = await cancelled.actions.logInWithApple()
        XCTAssertFalse(refused)
        XCTAssertNil(cancelled.actions.alert)
    }

    func testSecondTapIgnored() async throws {
        let h = try await harness()
        h.auth.holdNextLogin()
        let first = Task { await h.actions.logIn(email: "a@b.c", password: "pw") }
        while h.auth.calls.isEmpty { await Task.yield() }
        let second = await h.actions.logIn(email: "a@b.c", password: "pw")
        XCTAssertFalse(second)
        XCTAssertEqual(h.auth.calls.count, 1)
        h.auth.releaseLogin()
        let firstResult = await first.value
        XCTAssertTrue(firstResult)
        await h.actions.loginFollowUp?.value
        let third = await h.actions.logIn(email: "a@b.c", password: "pw")
        XCTAssertTrue(third, "the guard is released when the action ends")
    }

    func testResumeSessionStartsPushAndSyncWithoutTheLoginSteps() async throws {
        let h = try await harness()
        await h.actions.resumeSession()
        XCTAssertEqual(h.log.all, ["push.register", "sync.start", "sync.request"])
    }

    // MARK: - logout

    func testLogOutOrderIsPushThenSessionThenScheduler() async throws {
        let h = try await harness()
        let done = await h.actions.logOut()
        XCTAssertTrue(done)
        XCTAssertEqual(h.log.all, ["push.unregister", "auth.logOut", "sync.stop"])
    }

    func testSecondLogOutTapIsDroppedAndReportsItSoNothingNavigates() async throws {
        let h = try await harness()
        h.push.holdNextUnregister()
        let first = Task { await h.actions.logOut() }
        while !h.push.isHoldingUnregister { await Task.yield() }
        let second = await h.actions.logOut()
        XCTAssertFalse(second, "a dropped tap must not navigate")
        XCTAssertEqual(h.log.all, ["push.unregister"])
        h.push.releaseUnregister()
        let firstResult = await first.value
        XCTAssertTrue(firstResult)
        XCTAssertEqual(h.log.all, ["push.unregister", "auth.logOut", "sync.stop"])
    }

    func testLogOutKeepsRecordsAndOutbox() async throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json"))
        let fixture = try Data(contentsOf: url)
        let store = try LocalStore.make(inMemory: true, url: nil)
        try await store.seedIfNeeded(fixture: fixture)
        let files = try tempFiles()
        let clock = FakeWallClock(millis: 1_797_588_000_000)
        let repo = LocalCaptureRepository(
            store: store, files: files, stamps: StampClock(deviceId: "dev-1", now: clock.wallClock, maxSeen: 0, last: 0),
            now: clock.wallClock, fixture: fixture)
        let h = try await harness(repository: repo)
        await h.actions.recordStep(route: step, part: nil, status: .ok, values: ["actualW": .int(2400)])
        let before = try await store.outbox()
        XCTAssertEqual(before.count, 1)

        _ = await h.actions.logOut()
        let after = try await store.outbox()
        XCTAssertEqual(after, before)
        let kept = try await store.record(
            table: .steps, id: StepKeys.recordId(projectId: projectId, stepKey: "shell/element/W1/step/2"))
        XCTAssertNotNil(kept)
    }

    // MARK: - steps and photos

    func testRecordStepWritesTheStepAndRequestsSync() async throws {
        let h = try await harness()
        await h.actions.recordStep(route: step, part: "w", status: .defect, values: [:])
        XCTAssertEqual(h.capture.log, ["recordStep \(projectId) shell/element/W1/step/2/w defect"])
        XCTAssertEqual(h.log.all, ["sync.request"])
    }

    func testRecordStepOnARouteWithoutAKeyDoesNothing() async throws {
        let h = try await harness()
        await h.actions.recordStep(route: .notifications, part: nil, status: .ok, values: [:])
        XCTAssertEqual(h.capture.log, [])
        XCTAssertEqual(h.log.all, [])
        XCTAssertNil(h.actions.alert)
    }

    func testRecordStepFailureShowsSaveFailed() async throws {
        let h = try await harness()
        h.capture.fail(with: .io("disk"))
        await h.actions.recordStep(route: step, part: nil, status: .ok, values: [:])
        XCTAssertEqual(h.actions.alert, .saveFailed)
        XCTAssertEqual(h.log.all, [])
    }

    func testCapturePhotoStoresTheJpegAndTicks() async throws {
        let h = try await harness()
        await h.actions.capturePhoto(route: step, part: "front")
        XCTAssertEqual(h.photos.captureCount, 1)
        XCTAssertEqual(h.capture.log, ["addStepPhoto \(projectId) shell/element/W1/step/2/front 4"])
        XCTAssertEqual(h.haptics.successCount, 1)
        XCTAssertNil(h.actions.presentation)
        XCTAssertEqual(h.log.all, ["sync.request"])
    }

    func testCancelledCameraDoesNothing() async throws {
        let h = try await harness(photo: nil)
        await h.actions.capturePhoto(route: step, part: nil)
        XCTAssertEqual(h.capture.log, [])
        XCTAssertEqual(h.haptics.successCount, 0)
        XCTAssertNil(h.actions.alert)
    }

    func testPhotoStorageFailureShowsSaveFailedWithoutATick() async throws {
        let h = try await harness()
        h.capture.fail(with: .unknownProject)
        await h.actions.capturePhoto(route: step, part: nil)
        XCTAssertEqual(h.actions.alert?.text, "Speichern fehlgeschlagen.")
        XCTAssertEqual(h.haptics.successCount, 0)
    }

    // MARK: - drafts

    func testDraftStartsOnNewDefectAndItsPhotoGoesToTheDraft() async throws {
        let h = try await harness()
        h.actions.navigationChanged(navigation([.inspections: [.inspection(tradeId: "windows"), .newDefect]]))
        await h.actions.captureDraftPhoto()
        XCTAssertEqual(h.capture.log, ["addDraftPhoto \(projectId) df_fixed 4"])
        XCTAssertEqual(h.haptics.successCount, 1)
    }

    func testDraftPhotoWithoutADraftDoesNothing() async throws {
        let h = try await harness()
        await h.actions.captureDraftPhoto()
        XCTAssertEqual(h.photos.captureCount, 0)
        XCTAssertEqual(h.capture.log, [])
    }

    func testPhotoForADiscardedDraftShowsSaveFailed() async throws {
        let h = try await harness()
        h.actions.navigationChanged(navigation([.inspections: [.newDefect]]))
        h.capture.fail(with: .draftDiscarded)
        await h.actions.captureDraftPhoto()
        XCTAssertEqual(h.actions.alert, .saveFailed)
    }

    func testDraftIsDiscardedOnPop() async throws {
        let h = try await harness()
        h.actions.navigationChanged(navigation([.inspections: [.newDefect]]))
        h.actions.navigationChanged(navigation([:]))
        await h.actions.draftDiscard?.value
        XCTAssertEqual(h.capture.log, ["discardDraft df_fixed"])
    }

    func testDraftIsKeptOnTabSwitch() async throws {
        let h = try await harness()
        h.actions.navigationChanged(navigation([.inspections: [.newDefect]]))
        h.actions.navigationChanged(navigation([.inspections: [.newDefect]], tab: .home))
        XCTAssertNil(h.actions.draftDiscard)
        XCTAssertEqual(h.capture.log, [])
    }

    func testDraftIsKeptAfterASave() async throws {
        let h = try await harness()
        h.actions.navigationChanged(navigation([.inspections: [.inspection(tradeId: "windows"), .newDefect]]))
        let saved = await h.actions.saveDefect(tradeId: "windows", stepRoute: nil, values: form)
        XCTAssertTrue(saved)
        h.actions.navigationChanged(navigation([.inspections: [.inspection(tradeId: "windows")]]))
        XCTAssertNil(h.actions.draftDiscard)
        XCTAssertEqual(h.capture.log, ["saveDefect \(projectId) df_fixed windows - Riss"])
    }

    // MARK: - defects

    func testSaveDefectPassesTheStepKeyOfTheRouteBelow() async throws {
        let h = try await harness()
        h.actions.navigationChanged(navigation([.inspections: [step, .newDefect]]))
        let saved = await h.actions.saveDefect(tradeId: "shell", stepRoute: step, values: form)
        XCTAssertTrue(saved)
        XCTAssertEqual(h.capture.log, ["saveDefect \(projectId) df_fixed shell shell/element/W1/step/2 Riss"])
        XCTAssertEqual(h.log.all, ["sync.request"])
    }

    func testSaveDefectBelowANonStepRouteHasNoStepKey() async throws {
        let h = try await harness()
        _ = await h.actions.saveDefect(tradeId: "windows", stepRoute: .inspection(tradeId: "windows"), values: form)
        XCTAssertTrue(h.capture.log[0].contains(" windows - Riss"), h.capture.log[0])
    }

    func testRefusalDoesNotNavigate() async throws {
        let h = try await harness()
        h.capture.fail(with: .draftDiscarded)
        let saved = await h.actions.saveDefect(tradeId: "windows", stepRoute: nil, values: form)
        XCTAssertFalse(saved)
        XCTAssertEqual(h.actions.alert?.text, "Speichern fehlgeschlagen.")
        XCTAssertEqual(h.log.all, [])

        let unsigned = await h.actions.finishSignOff(inspectionId: "windows", strokes: SignatureStrokes(bounds: .zero))
        XCTAssertFalse(unsigned)
    }

    // MARK: - sign-off

    private func realRepository(files: FileStore) async throws -> (LocalStore, LocalCaptureRepository) {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json"))
        let fixture = try Data(contentsOf: url)
        let store = try LocalStore.make(inMemory: true, url: nil)
        try await store.seedIfNeeded(fixture: fixture)
        let clock = FakeWallClock(millis: 1_797_588_000_000)
        let repo = LocalCaptureRepository(
            store: store, files: files, stamps: StampClock(deviceId: "dev-1", now: clock.wallClock, maxSeen: 0, last: 0),
            now: clock.wallClock, fixture: fixture, makeId: FakeIds().generator)
        return (store, repo)
    }

    private func fileCount(_ files: FileStore) -> Int {
        let walker = FileManager.default.enumerator(at: files.root, includingPropertiesForKeys: [.isRegularFileKey])
        return walker?.compactMap { $0 as? URL }.filter {
            (try? $0.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true
        }.count ?? 0
    }

    func testRefusalsWriteNothing() async throws {
        let files = try tempFiles()
        let (store, repo) = try await realRepository(files: files)
        let h = try await harness(repository: repo, files: files)
        let version = await store.dataVersion()

        let signed = await h.actions.finishSignOff(inspectionId: "windows", strokes: SignatureStrokes(bounds: .zero))
        XCTAssertFalse(signed)
        XCTAssertEqual(h.actions.alert?.text, "Bitte zuerst unterschreiben.")
        let ops = try await store.outbox()
        XCTAssertEqual(ops.count, 0)
        let after = await store.dataVersion()
        XCTAssertEqual(after, version)
        XCTAssertEqual(fileCount(h.files), 0, "an unsigned sign-off exports no PDF")
        XCTAssertEqual(h.log.all, [])
    }

    func testFinishSignOffExportsThenSavesAndRequestsSync() async throws {
        let files = try tempFiles()
        let (store, repo) = try await realRepository(files: files)
        let h = try await harness(repository: repo, files: files)
        let signed = await h.actions.finishSignOff(inspectionId: "windows", strokes: strokes())
        XCTAssertTrue(signed)
        XCTAssertNil(h.actions.alert)
        let ops = try await store.outbox().map { "\($0.kind.rawValue) \($0.table)" }
        XCTAssertEqual(ops.count, 4)
        XCTAssertEqual(fileCount(files), 1)
        XCTAssertEqual(h.log.all, ["sync.request"])
    }

    func testSignOffStorageFailureShowsSaveFailed() async throws {
        let h = try await harness()
        h.capture.fail(with: .io("disk"))
        let signed = await h.actions.finishSignOff(inspectionId: "windows", strokes: strokes())
        XCTAssertFalse(signed)
        XCTAssertEqual(h.actions.alert, .saveFailed)
    }

    func testSignOffOfAnUnknownInspectionShowsSaveFailed() async throws {
        let h = try await harness()
        let signed = await h.actions.finishSignOff(inspectionId: "nope", strokes: strokes())
        XCTAssertFalse(signed)
        XCTAssertEqual(h.actions.alert, .saveFailed)
        XCTAssertEqual(h.capture.log, [])
    }

    // MARK: - import

    func testImportDocumentPassesTheTradeAndKind() async throws {
        let h = try await harness(document: PickedDocument(name: "Angebot.pdf", data: Data("%PDF-1".utf8)))
        await h.actions.importDocument(tradeId: "windows", kind: "offer")
        XCTAssertEqual(h.documents.pickCount, 1)
        XCTAssertEqual(h.capture.log, ["importDocument \(projectId) windows offer Angebot.pdf 6"])
        XCTAssertNil(h.actions.presentation)
        XCTAssertEqual(h.log.all, ["sync.request"])

        await h.actions.importDocument(tradeId: nil, kind: "plan")
        XCTAssertEqual(h.capture.log.last, "importDocument \(projectId) - plan Angebot.pdf 6")
    }

    /// docs/angebot-auslesen.md AA-6: the import only stores; „Zuordnen“ reads firm and price afterwards.
    func testReadDocumentReadsTheImportedPdfOnce() async throws {
        let pdf = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 595, height: 842)).pdfData { context in
            context.beginPage()
            let font = [NSAttributedString.Key.font: UIFont.systemFont(ofSize: 11)]
            ("Muster Fenster GmbH · Musterweg 4 · 12345 Musterstadt" as NSString).draw(at: CGPoint(x: 50, y: 50), withAttributes: font)
            ("Gesamtbetrag brutto 9.793,70 €" as NSString).draw(at: CGPoint(x: 50, y: 300), withAttributes: font)
        }
        let h = try await harness(document: PickedDocument(name: "Angebot.pdf", data: pdf))
        let imported = await h.actions.importDocument(tradeId: "windows", kind: "offer")
        let id = try XCTUnwrap(imported)
        let read = await h.actions.readDocument(id)
        XCTAssertEqual(read?.firm, "Muster Fenster GmbH")
        XCTAssertEqual(read?.amount, Decimal(string: "9793.70"))
        let again = await h.actions.readDocument(id)
        XCTAssertEqual(again, read)
        let unknown = await h.actions.readDocument("dc_unknown")
        XCTAssertNil(unknown)
    }

    func testCancelledPickerDoesNothing() async throws {
        let h = try await harness(document: nil)
        await h.actions.importDocument(tradeId: nil, kind: "plan")
        XCTAssertEqual(h.capture.log, [])
        XCTAssertNil(h.actions.alert)
    }

    func testImportRefusalsShowTheirAlert() async throws {
        let cases: [(CaptureError, String)] = [
            (.notPDF, "Nur PDF-Dateien können importiert werden."),
            (.tooLarge, "Die Datei ist größer als 50 MB."),
            (.unknownProject, "Speichern fehlgeschlagen."),
            (.io("disk"), "Speichern fehlgeschlagen."),
        ]
        for (error, text) in cases {
            let h = try await harness(document: PickedDocument(name: "a.pdf", data: Data([1])))
            h.capture.fail(with: error)
            await h.actions.importDocument(tradeId: nil, kind: "plan")
            XCTAssertEqual(h.actions.alert?.text, text, "\(error)")
            XCTAssertEqual(h.log.all, [], "\(error)")
        }
    }
}

/// Records the invitation calls; `failCancel` makes the withdrawal fail.
private final class RecordingProjects: ProjectServicing, @unchecked Sendable {
    private let lock = NSLock()
    private var calls: [String] = []
    private var cancelFailure: RemoteError?

    var log: [String] { lock.withLock { calls } }
    var failCancel: RemoteError? {
        get { lock.withLock { cancelFailure } }
        set { lock.withLock { cancelFailure = newValue } }
    }

    func create(projectId: String, name: String) async throws { throw RemoteError.permanent("test") }
    func invite(projectId: String, email: String, role: ProjectRole, url: String) async throws {
        lock.withLock { calls.append("invite \(projectId) \(email) \(role.rawValue)") }
    }
    func cancelInvitation(projectId: String, membershipId: String) async throws {
        let failure: RemoteError? = lock.withLock {
            calls.append("cancel \(projectId) \(membershipId)")
            return cancelFailure
        }
        if let failure { throw failure }
    }
    func accept(_ invitation: Invitation) async throws { throw RemoteError.permanent("test") }
    func members(projectId: String) async throws -> [ProjectMember] { [] }
    func deleteAccount() async throws { throw RemoteError.permanent("test") }
    func uploadAvatar(_ bytes: Data, mime: String) async throws { throw RemoteError.permanent("test") }
}
