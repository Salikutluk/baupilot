import SwiftUI

/// What the screens' hosts (`AppShell`, `AppContent`) call to act on the world: sign in, write captures, save,
/// sign off, import. The default `NoAppActions` keeps the demo behaviour of M7.
@MainActor
protocol AppActions: Sendable {
    func logIn(email: String, password: String) async -> Bool
    func logInWithApple() async -> Bool
    /// Returns `true` when this call ended the session; `false` when it was dropped (a logout is already running) or
    /// there is no session to end. The caller navigates to the login only on `true`.
    func logOut() async -> Bool
    func recordStep(route: AppRoute, part: String?, status: StepStatus?, values: [String: WireJSON]) async
    func capturePhoto(route: AppRoute, part: String?) async
    /// Feeds the `DefectDraftTracker`.
    func navigationChanged(_ navigation: AppNavigation)
    /// `true` when a photo was stored.
    @discardableResult
    func captureDraftPhoto() async -> Bool
    func saveDefect(tradeId: String, stepRoute: AppRoute?, values: DefectFormValues) async -> Bool
    func finishSignOff(inspectionId: String, strokes: SignatureStrokes) async -> Bool
    /// MA-16a: with the craftsman's optional strokes.
    func finishSignOff(inspectionId: String, strokes: SignatureStrokes, craftsman: SignatureStrokes?) async -> Bool
    /// Returns the id of the new document; `nil` when nothing was imported.
    @discardableResult
    func importDocument(tradeId: String?, kind: String) async -> String?
    /// docs/ux-review-3.md UX3-5: „Heizplan hinzufügen“ – „Dokument hinzufügen“ (74), the document filed as `kind` of the
    /// trade and titled `title`, then linked to the step (`values.documentId`, status kept); `true` once linked.
    @discardableResult
    func addStepDocument(route: AppRoute, tradeId: String, kind: String, title: String) async -> Bool
    /// Reads firm and price from a document imported in this run (docs/angebot-auslesen.md); takes a few seconds for a
    /// scan, so „Zuordnen“ shows that it is reading meanwhile. `nil` when nothing was found.
    func readDocument(_ id: String) async -> DocumentSuggestion?
    /// Kind, trade, firm and price of a document.
    func saveDocumentDetails(_ id: String, _ details: DocumentDetails) async
    /// M9 F4: "In Ordnung" on an element step. `true` once the capture is stored: the shell then opens the next open
    /// step. The default only records and returns `false`, so `NoAppActions` and test doubles never navigate.
    func passStep(route: AppRoute) async -> Bool
    /// docs/ux-review-2-messschritte.md MS-6: the same with the measured values, written with the status at once.
    func passStep(route: AppRoute, values: [String: WireJSON]) async -> Bool
    /// M9: true when screens may act on their own (search). `NoAppActions` keeps every M9 control without action.
    var live: Bool { get }
    /// W2: a settings switch changed; `key` is a `LocalRepository.preferenceKeys` key.
    func setPreference(_ key: String, _ on: Bool) async
    /// W4: "Behoben". MA-22c: `day` is „Behoben am“ (`nil` today).
    /// FE-6/FE-7: `photo` (JPEG) is the one held by screen 73 until „Als behoben markieren“.
    func resolveDefect(_ defectId: String, on day: Date?, photo: Data?) async
    /// FE-7: a photo for screen 73 (screen 60 and the camera or library), held by the caller; `nil` on cancel.
    func takeResolutionPhoto() async -> Data?
    /// W5: "Erinnern" on an open defect; MA-23a: a firm with an address gives the „E-Mail-Vorschau“ to show (nothing
    /// is written yet), one without it the hint and `nil`.
    func remindDefect(_ defectId: String) async -> MailPreview?
    /// W5: "Erinnern" on a pending offer; MA-23a: the preview first, like `remindDefect`.
    func remindOffer(_ offerId: String) async -> MailPreview?
    /// W7: "<Firma> beauftragen", after the system confirmation; MA-23a: a firm with an address gives the preview
    /// (awarded on „Senden“), one without it is awarded at once (`nil`).
    func awardOffer(_ offerId: String) async -> MailPreview?
    /// MA-23a: „Senden“ in „E-Mail-Vorschau“ writes the `outgoing` row (an award also awards the offer).
    func sendMail(_ preview: MailPreview) async
    /// docs/ux-review-rollen.md RO-24a: the signed-in role where it is known (backend); `nil` keeps every control.
    func knownRole() async -> Role?
    /// RO-24d: false when `members` show the signed-in user did not create the project; true when unknown.
    func mayInvite(_ members: [ProjectMember]) async -> Bool
    /// W8: "Rückfrage" opens the mail app to the offer's firm.
    func askOffer(_ offerId: String) async
    /// W6: a notification row was opened.
    func markNotificationRead(_ id: String) async
    /// W6: "Alle gelesen".
    func markAllNotificationsRead(_ ids: [String]) async
    /// W9/W10: the local PDF, downloaded when needed; `nil` when there is none (after a hint on a failed download).
    func pdfFile(_ source: PdfSource, _ id: String) async -> URL?
    /// W9: the system share sheet for the PDF; a hint when there is no file.
    func sharePdf(_ source: PdfSource, _ id: String, title: String) async
    /// W10: `true` when the trade has a signed protocol; the shell then opens it. Otherwise a hint.
    func openProtocol(_ tradeId: String) async -> Bool
    /// docs/ux-review-3.md UX3-2: the trades with at least one resolved defect, by phase (the report's choice and the
    /// visibility of its entries); `pdfFile(.resolvedReport, tradeId)` makes the report.
    func resolvedReportTrades() async -> [String]
    /// W11: a new trade or kind for a document, from the system choice.
    func changeDocument(_ id: String, tradeId: String?, kind: String?) async
    /// W3: the smoke detector reminder switch; stores `reminder` at the step and plans or removes the yearly reminder.
    func setReminder(route: AppRoute, on: Bool, title: String, text: String) async
    /// W18: "Vergessen?" with the entered email; `false` when the request could not be sent (after a hint).
    func requestPasswordReset(email: String) async -> Bool
    /// S3: the captures not yet sent; the shell asks before a sign-out that would discard them.
    func pendingCaptures() async -> Int
    /// M10 N3 (S1): the user's projects for „Bauvorhaben wechseln“.
    func loadProjects() async -> [ProjectSummary]
    /// M10 N3: makes the project active; `true` when the shell should return to Home.
    func switchProject(_ projectId: String) async -> Bool
    /// M10 N3 (S1): creates the project on the server and on the device; `true` once it is the active one.
    func createProject(_ project: NewProject) async -> Bool
    /// M10 N3 (S1): the members of the active project (server).
    func loadMembers() async -> [ProjectMember]
    /// M10 N3 (S1): Appwrite mails an invitation for the active project; `true` once sent. `replacing`: the membership of
    /// the open invitation this one changes; it is withdrawn first (its link stops working).
    func invite(email: String, role: ProjectRole, replacing: String?) async -> Bool
    /// „Einladung zurückziehen“ on an open invitation of „Beteiligte“; `true` once withdrawn.
    func cancelInvitation(_ membershipId: String) async -> Bool
    /// M10 S1: the invitation link was opened; `true` once accepted (the session is then the invited user's).
    func acceptInvitation(_ invitation: Invitation) async -> Bool
    /// M10 N4 „Sichern“ in „Profil bearbeiten“; `true` when stored (the form then closes).
    func saveProfile(firstName: String, lastName: String, phone: String) async -> Bool
    /// M10 N9 „Gewerk löschen“ in the trade's action sheet; `true` once deleted (the shell leaves the trade).
    func deleteTrade(_ tradeId: String) async -> Bool
    /// M10 N9 „Sichern“ in „Firma hinzufügen“; `true` when stored.
    func addFirm(name: String, email: String, phone: String, contact: String, tradeId: String) async -> Bool
    /// docs/gewerke-verwalten.md: the suggestions of „Gewerk hinzufügen“ (deleted trades first).
    func loadTradeSuggestions() async -> [String]
    /// docs/gewerke-verwalten.md „Hinzufügen“: `after` is the trade id it follows (nil: first), the dates TT.MM.JJJJ or
    /// empty; `true` when stored (the form then closes).
    func addTrade(name: String, after: String?, start: String, end: String) async -> Bool
    /// docs/haus-fragen.md: the plan of screen 66 (`nil` outside a real project), „Zeitplan übernehmen“ and the
    /// Gewerk-Menü row „Als optional markieren“ / „Fest einplanen“; `true` when stored.
    func hausPlan(_ answers: HausAnswers) async -> HausPlan?
    /// docs/ux-review-onboarding.md OB-41a: `nil` when not stored, else the trade „Ihr Plan steht“ offers.
    func applyHausPlan(_ answers: HausAnswers) async -> HausApplied?
    /// OB-35a „Nicht mehr anzeigen“ and OB-35e the draft of the questions (device only, per project).
    func dismissHausCard() async
    /// docs/ux-review-2-erster-start.md ES-3 „Ausblenden“.
    func hideFirstSteps() async
    func hausDraft() async -> HausDraft?
    func saveHausDraft(_ draft: HausDraft?) async
    func setTradeOptional(_ tradeId: String, optional: Bool) async -> Bool
    /// docs/ux-review-4.md UX4-A: the active project is a Fertighaus (question 9); the Hausanbieter of a trade
    /// (`nil`: none, the menu offers „Firma hinzufügen“) and its „Sichern“ (`true` when stored).
    func hausPrefab() async -> Bool
    func houseProvider(_ tradeId: String) async -> HouseProvider?
    func saveHouseProvider(_ provider: HouseProvider) async -> Bool
    /// M10 „Termine“ (decision 2): the trade's dates as TT.MM.JJJJ texts and its two switches; `nil` without the trade.
    func loadTradeDates(_ tradeId: String) async -> (dates: [String], schedule: Bool, remind: Bool)?
    /// M10 „Termine“ → „Sichern“: TT.MM.JJJJ (empty clears a date); `true` when stored (the form then closes).
    /// The end moved with following open trades: `replan` asks „Plan anpassen“ (docs/gewerk-erledigt.md).
    func saveTradeDates(_ tradeId: String, dates: [String], schedule: Bool, remind: Bool) async -> PlanStep
    /// docs/gewerk-erledigt.md „Als erledigt markieren“, „Wieder öffnen“ and „Vorziehen“/„Verschieben“.
    func markTradeDone(_ tradeId: String) async -> PlanStep
    func reopenTrade(_ tradeId: String) async -> Bool
    func shiftFollowing(_ tradeId: String, days: Int) async -> Bool
    /// M10 „Vorlagen“: the project's own templates (title, text), oldest first.
    func loadTemplates() async -> [(String, String)]
    /// MA-22a: the choices of „Vorlage einfügen“ (`TemplateOrder`).
    func defectTemplates(tradeId: String, tradeName: String) async -> [(String, String)]
    /// M10 „Vorlage anlegen“; `true` when stored.
    func addTemplate(title: String, text: String) async -> Bool
    /// M10 „Konto löschen“ after the confirmation; `true` once the account is gone and the device signed out.
    func deleteAccount() async -> Bool
    /// M10 „Foto ändern“: JPEG or PNG bytes from the photo picker.
    func changePhoto(_ bytes: Data) async
    /// M10 „ZIP erstellen und teilen“.
    func exportProject() async
    /// „Konto erstellen“ (screen 51): creates the account and signs in; `true` once signed in.
    func register(firstName: String, lastName: String, email: String, password: String) async -> Bool
    /// M10 N6: the defects resolved in the app (title, meta, „behoben dd.MM.“) and the total resolved count.
    func loadResolved() async -> (rows: [ResolvedRow], total: Int)?
    /// M10 A-P3: stores „system“, „light“ or „dark“.
    func setAppearance(_ value: String) async
    /// M10 A-P2: Appwrite checks `old` and sets `new`; the result is an alert.
    func changePassword(old: String, new: String) async
    /// docs/kosten-endpreis.md: Kosten is shown (Bauherr and Bauleitung; no role: the server decides).
    func showsCosts() async -> Bool
    /// „Speichern“ of „Endpreis eintragen“, „Sichern“ of „Ausgabe“ (`id` nil: a new one) and „Budget“, „Löschen“.
    /// `true` once stored.
    func setFinalPrice(tradeId: String, text: String) async -> Bool
    func saveExpense(
        id: String?, title: String, vendor: String, amount: String, date: String, tradeId: String?, receipt: ReceiptChange
    ) async -> Bool
    /// docs/ux-review-2-scannen.md SC-4: screen 74 titled „Beleg hinzufügen“; a checked PDF (`%PDF-`, ≤ 50 MB), not
    /// stored until „Sichern“. `nil` on cancel or a refused file.
    func pickReceipt() async -> PickedDocument?
    func deleteExpense(_ id: String) async -> Bool
    /// docs/finanzierung.md „Geldquelle → Sichern“ (`id` nil: a new one) and „Löschen“; `true` once stored.
    func saveFunding(id: String?, draft: FundingDraft) async -> Bool
    func deleteFunding(_ id: String) async -> Bool
    /// docs/eigenleistung.md „Eigenleistung → Sichern“: the switch and the optional estimate (a German amount or empty).
    func saveSelfPerformed(tradeId: String, selfPerformed: Bool, estimate: String) async -> Bool
    /// docs/eigene-pruefpunkte.md: a photo of the open defect form (`ownPoint` false) or own point; its file, `nil`
    /// when none was stored.
    func takeDraftPhoto(ownPoint: Bool) async -> URL?
    /// Screen 59: „In Ordnung“ / „Mangel“ save the point; `true` once stored.
    func saveOwnPoint(tradeId: String, pointId: String, title: String, text: String, status: StepStatus) async -> Bool
    /// Screen 59 „Löschen“ after the confirmation; `true` once deleted.
    func deleteOwnPoint(tradeId: String, pointId: String) async -> Bool
    /// docs/abschlagszahlungen.md „Abschlag → Sichern“ (`id` nil: a new one) and „Löschen“. `true` once stored.
    func savePayment(tradeId: String, id: String?, draft: PaymentDraft) async -> Bool
    func deletePayment(_ id: String) async -> Bool
    /// docs/ux-review-feedback.md FB-17: network, waiting changes and the last sync; `nil` without a backend (demo,
    /// snapshots, a build without Appwrite ids). The shell asks only in a real project.
    func syncStatus() async -> SyncStatus?
    /// ES-9 „Erneut senden“: the failed changes wait again and a sync starts.
    func retrySync() async
    /// docs/willkommen-und-bestaetigung.md WB-3: whether the account's address is confirmed; `nil` unknown (offline, an
    /// error, no backend: the demo, the snapshots).
    func emailVerified() async -> Bool?
    /// WB-3 „Erneut senden“: Appwrite mails a new confirmation link; an alert says how it went.
    func resendVerification() async
    /// docs/rechnungen.md screen 71/72: assigns the invoice (and with `pay` marks it paid with its split); screen 72
    /// from „Abschlag“: the paid date and split of an installment (`reopen`: open again). `true` once stored.
    func saveInvoice(_ submission: InvoiceSubmission) async -> Bool
    func savePaymentSplit(paymentId: String, paidAt: String, amounts: [(fundingId: String, text: String)], cents: Int64, reopen: Bool) async -> Bool
}

/// docs/rechnungen.md: what „Als bezahlt markieren → Bezahlt sichern“ or „Nur sichern“ hands over.
struct InvoiceSubmission: Sendable {
    var documentId: String
    var title: String
    var trade: TradeCost?
    var draft: InvoiceDraft
    /// „Bezahlt sichern“: the date text and the amount text per committed source; `nil`: „Nur sichern“.
    var paidAt: String?
    var amounts: [(fundingId: String, text: String)] = []
}

extension AppActions {
    func readDocument(_ id: String) async -> DocumentSuggestion? { nil }
    func addStepDocument(route: AppRoute, tradeId: String, kind: String, title: String) async -> Bool { false }
    var live: Bool { false }
    func setPreference(_ key: String, _ on: Bool) async {}
    func resolveDefect(_ defectId: String, on day: Date?, photo: Data?) async {}
    func takeResolutionPhoto() async -> Data? { nil }
    func remindDefect(_ defectId: String) async -> MailPreview? { nil }
    func remindOffer(_ offerId: String) async -> MailPreview? { nil }
    func awardOffer(_ offerId: String) async -> MailPreview? { nil }
    func sendMail(_ preview: MailPreview) async {}
    func knownRole() async -> Role? { nil }
    func mayInvite(_ members: [ProjectMember]) async -> Bool { true }
    func askOffer(_ offerId: String) async {}
    func markNotificationRead(_ id: String) async {}
    func markAllNotificationsRead(_ ids: [String]) async {}
    func pdfFile(_ source: PdfSource, _ id: String) async -> URL? { nil }
    func sharePdf(_ source: PdfSource, _ id: String, title: String) async {}
    func openProtocol(_ tradeId: String) async -> Bool { false }
    func resolvedReportTrades() async -> [String] { [] }
    func changeDocument(_ id: String, tradeId: String?, kind: String?) async {}
    func saveDocumentDetails(_ id: String, _ details: DocumentDetails) async {}
    func setReminder(route: AppRoute, on: Bool, title: String, text: String) async {}
    func requestPasswordReset(email: String) async -> Bool { false }
    func pendingCaptures() async -> Int { 0 }
    func loadProjects() async -> [ProjectSummary] { [] }
    func switchProject(_ projectId: String) async -> Bool { false }
    func createProject(_ project: NewProject) async -> Bool { false }
    func loadMembers() async -> [ProjectMember] { [] }
    func invite(email: String, role: ProjectRole, replacing: String?) async -> Bool { false }
    func cancelInvitation(_ membershipId: String) async -> Bool { false }
    func acceptInvitation(_ invitation: Invitation) async -> Bool { false }
    func saveProfile(firstName: String, lastName: String, phone: String) async -> Bool { false }
    func deleteTrade(_ tradeId: String) async -> Bool { false }
    func addFirm(name: String, email: String, phone: String, contact: String, tradeId: String) async -> Bool { false }
    func loadTradeSuggestions() async -> [String] { [] }
    func addTrade(name: String, after: String?, start: String, end: String) async -> Bool { false }
    func hausPlan(_ answers: HausAnswers) async -> HausPlan? { nil }
    func applyHausPlan(_ answers: HausAnswers) async -> HausApplied? { nil }
    func dismissHausCard() async {}
    func hideFirstSteps() async {}
    func hausDraft() async -> HausDraft? { nil }
    func saveHausDraft(_ draft: HausDraft?) async {}
    func setTradeOptional(_ tradeId: String, optional: Bool) async -> Bool { false }
    func hausPrefab() async -> Bool { false }
    func houseProvider(_ tradeId: String) async -> HouseProvider? { nil }
    func saveHouseProvider(_ provider: HouseProvider) async -> Bool { false }
    func loadTradeDates(_ tradeId: String) async -> (dates: [String], schedule: Bool, remind: Bool)? { nil }
    func saveTradeDates(_ tradeId: String, dates: [String], schedule: Bool, remind: Bool) async -> PlanStep { PlanStep() }
    func markTradeDone(_ tradeId: String) async -> PlanStep { PlanStep() }
    func reopenTrade(_ tradeId: String) async -> Bool { false }
    func shiftFollowing(_ tradeId: String, days: Int) async -> Bool { false }
    func loadTemplates() async -> [(String, String)] { [] }
    func finishSignOff(inspectionId: String, strokes: SignatureStrokes, craftsman: SignatureStrokes?) async -> Bool {
        await finishSignOff(inspectionId: inspectionId, strokes: strokes)
    }
    func defectTemplates(tradeId: String, tradeName: String) async -> [(String, String)] { [] }
    func addTemplate(title: String, text: String) async -> Bool { false }
    func deleteAccount() async -> Bool { false }
    func changePhoto(_ bytes: Data) async {}
    func exportProject() async {}
    func register(firstName: String, lastName: String, email: String, password: String) async -> Bool { false }
    func loadResolved() async -> (rows: [ResolvedRow], total: Int)? { nil }
    func setAppearance(_ value: String) async {}
    func changePassword(old: String, new: String) async {}
    func showsCosts() async -> Bool { false }
    func setFinalPrice(tradeId: String, text: String) async -> Bool { false }
    func saveExpense(
        id: String?, title: String, vendor: String, amount: String, date: String, tradeId: String?, receipt: ReceiptChange
    ) async -> Bool { false }
    func pickReceipt() async -> PickedDocument? { nil }
    func deleteExpense(_ id: String) async -> Bool { false }
    func saveFunding(id: String?, draft: FundingDraft) async -> Bool { false }
    func deleteFunding(_ id: String) async -> Bool { false }
    func saveSelfPerformed(tradeId: String, selfPerformed: Bool, estimate: String) async -> Bool { false }
    func takeDraftPhoto(ownPoint: Bool) async -> URL? { nil }
    func saveOwnPoint(tradeId: String, pointId: String, title: String, text: String, status: StepStatus) async -> Bool { false }
    func deleteOwnPoint(tradeId: String, pointId: String) async -> Bool { false }
    func savePayment(tradeId: String, id: String?, draft: PaymentDraft) async -> Bool { false }
    func deletePayment(_ id: String) async -> Bool { false }
    func saveInvoice(_ submission: InvoiceSubmission) async -> Bool { false }
    func savePaymentSplit(paymentId: String, paidAt: String, amounts: [(fundingId: String, text: String)], cents: Int64, reopen: Bool) async -> Bool { false }
    func syncStatus() async -> SyncStatus? { nil }
    func retrySync() async {}
    func emailVerified() async -> Bool? { nil }
    func resendVerification() async {}

    func passStep(route: AppRoute) async -> Bool {
        await recordStep(route: route, part: nil, status: .ok, values: [:])
        return false
    }

    func passStep(route: AppRoute, values: [String: WireJSON]) async -> Bool {
        await recordStep(route: route, part: nil, status: .ok, values: values)
        return false
    }
}

/// The demo behaviour: a login and a sign-off succeed at once, everything else does nothing (Apple login included).
struct NoAppActions: AppActions {
    func logIn(email: String, password: String) async -> Bool { true }
    func logInWithApple() async -> Bool { false }
    func logOut() async -> Bool { false }
    func recordStep(route: AppRoute, part: String?, status: StepStatus?, values: [String: WireJSON]) async {}
    func capturePhoto(route: AppRoute, part: String?) async {}
    func navigationChanged(_ navigation: AppNavigation) {}
    func captureDraftPhoto() async -> Bool { false }
    func saveDefect(tradeId: String, stepRoute: AppRoute?, values: DefectFormValues) async -> Bool { true }
    func finishSignOff(inspectionId: String, strokes: SignatureStrokes) async -> Bool { true }
    func importDocument(tradeId: String?, kind: String) async -> String? { nil }
}

private struct AppActionsKey: EnvironmentKey {
    static let defaultValue: any AppActions = NoAppActions()
}

extension EnvironmentValues {
    var appActions: any AppActions {
        get { self[AppActionsKey.self] }
        set { self[AppActionsKey.self] = newValue }
    }
}

/// docs/gewerk-erledigt.md: a trade write; `replan` (the trade's end moved by `days` to `end`, ISO) when „Plan anpassen“
/// should ask.
struct PlanStep: Equatable, Sendable {
    struct Replan: Equatable, Sendable {
        let tradeId: String
        let days: Int
        let end: String
    }

    var stored = false
    var replan: Replan?
}
