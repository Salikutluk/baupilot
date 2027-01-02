package de.baupilot.app

import de.baupilot.capture.StepStatus
import de.baupilot.inspection.SignatureStrokes
import kotlinx.serialization.json.JsonObject

/**
 * Everything the screens can ask the app to do beyond navigating (D6). [None] reproduces the M7 behaviour, so
 * snapshot and UI tests need no backend.
 */
interface AppActions {
    fun logIn(email: String, password: String, onSuccess: () -> Unit)
    fun signOut(onDone: () -> Unit)
    fun recordStep(route: AppRoute, part: String?, status: StepStatus?, values: JsonObject)
    /** A photo for [route]: the camera, or with [fromGallery] the system photo picker (docs/eigene-pruefpunkte.md). */
    fun capturePhoto(route: AppRoute, part: String?, fromGallery: Boolean = false)
    fun saveDefect(draft: DefectFormValues, below: AppRoute?)
    fun finishSignOff(inspectionId: String, strokes: SignatureStrokes, craftsman: SignatureStrokes? = null, onSuccess: () -> Unit)

    /** [onStored] gets the id of the stored document. */
    fun importDocument(tradeId: String?, kind: String?, onStored: (String) -> Unit = {})

    /** docs/ux-review-2-scannen.md SC-1: the pick of „Dokument hinzufügen“ (screen 74); „Datei wählen“ is [importDocument]. */
    /** docs/ux-review-3.md UX3-5: [title] names the stored document („Heizplan“); null keeps the usual title. */
    fun importFrom(source: DocumentSource, tradeId: String?, kind: String?, title: String? = null, onStored: (String) -> Unit = {}) {
        if (source == DocumentSource.File) importDocument(tradeId, kind, onStored)
    }

    /** SC-1: „Dokument scannen“ is offered (camera and Google Play services). */
    val canScan: Boolean get() = true

    /** SC-4/SC-5: drafts a receipt for „Ausgabe“ from [source]; the PDF shows as [receiptDraft] until „Sichern“. */
    fun draftReceipt(source: DocumentSource) = Unit

    /** SC-4/SC-5: the drafted receipt of the open „Ausgabe“; it outlives a process death, leaving the screen drops it. */
    val receiptDraft: java.io.File? get() = null

    /** SC-5: drops the receipt draft („Beleg entfernen“ before „Sichern“). */
    fun discardReceipt() = Unit

    /** True for a document imported in this run, whose firm and price [readDocument] reads (docs/angebot-auslesen.md). */
    fun canReadDocument(documentId: String): Boolean = false

    /**
     * Reads firm and price from a document imported in this run; takes a few seconds for a scan, so „Zuordnen“ shows
     * that it is reading meanwhile. Null when nothing was found.
     */
    suspend fun readDocument(documentId: String): de.baupilot.data.DocumentSuggestion? = null

    /** „Zuordnen → Sichern“: kind, trade, firm and price of a document. */
    fun saveDocumentDetails(documentId: String, details: de.baupilot.data.DocumentDetails) = Unit

    /** Created project: the photos taken for the open defect form (null: no file on this device). */
    fun loadDraftPhotos(onReady: (List<java.io.File?>) -> Unit) = Unit

    /**
     * M9: true when the screens may act on their own (search, filters, selections). [None] and the snapshot paths keep
     * every M9 control without action.
     */
    val live: Boolean get() = false

    /** W2: a settings switch changed; [key] is a [de.baupilot.capture.Preferences] key. */
    fun setPreference(key: String, on: Boolean) = Unit

    /** W4: "Behoben" on an open defect; MA-22c: [on] is the „Behoben am“ day; FE-7: with the held photo, if any. */
    fun resolveDefect(defectId: String, on: java.time.LocalDate? = null) = Unit

    /** docs/ux-review-2-felder.md FE-6: the photo held for „Als behoben markieren“ of [defectId], `null` without one. */
    fun resolutionPhoto(defectId: String): java.io.File? = null

    /** FE-7: „Foto entfernen“ / „Abbrechen“ drop the held photo. */
    fun discardResolutionPhoto(defectId: String) = Unit

    /** W5: "Erinnern" on an open defect; MA-23a: a firm with an address gets [onPreview] („E-Mail-Vorschau“) first. */
    fun remindDefect(defectId: String, onPreview: (MailPreview) -> Unit = {}) = Unit

    /** W5: "Erinnern" on a pending offer; MA-23a: [onPreview] first, like [remindDefect]. */
    fun remindOffer(offerId: String, onPreview: (MailPreview) -> Unit = {}) = Unit

    /** W7: "<Firma> beauftragen", after the system confirmation; MA-23a: a firm with an address gets [onPreview] first. */
    fun awardOffer(offerId: String, label: String, onPreview: (MailPreview) -> Unit = {}) = Unit

    /** MA-23a: „Senden“ in „E-Mail-Vorschau“ writes the `outgoing` row (an award also awards the offer). */
    fun sendMail(preview: MailPreview) = Unit

    /** W8: "Rückfrage" opens the device's mail app to the offer's firm. */
    fun askOffer(offerId: String) = Unit

    /** W6: a notification row was opened. */
    fun markNotificationRead(id: String) = Unit

    /** W6: "Alle gelesen". */
    fun markAllNotificationsRead() = Unit

    /** W9/W10: fetches the PDF of [route]; [onReady] gets the file, or null when there is none. Without live actions never. */
    fun loadPdf(route: AppRoute.Pdf, onReady: (java.io.File?) -> Unit) = Unit

    /** W9: the system share sheet for the document's or protocol's PDF; a hint when there is no file. */
    fun sharePdf(source: de.baupilot.capture.PdfSource, id: String, title: String) = Unit

    /** W10: "PDF" on Erdarbeiten/Zimmerer opens the signed protocol of [tradeId] through [onOpen]. */
    fun openProtocol(tradeId: String, onOpen: (AppRoute.Pdf) -> Unit) = Unit

    /** W11: "Gewerk oder Typ ändern" through system choice dialogs. */
    fun changeDocument(documentId: String) = Unit

    /** W3: the reminder switch on Rauchwarnmelder; stored at the step, on schedules the yearly local reminder. */
    fun setSmokeReminder(route: AppRoute, on: Boolean, title: String, text: String) = Unit

    /** W15: "Tag n eintragen" asks for the reading in a system dialog and stores it with the [stored] ones. */
    fun enterReading(route: AppRoute, day: Int, stored: Map<Int, Int>) = Unit

    /** W18: "Passwort vergessen?" asks for the e-mail and starts Appwrite's recovery. */
    fun forgotPassword() = Unit

    /** W19: "Mit Google anmelden" through Appwrite OAuth; [onSuccess] logs the app in. */
    fun logInWithGoogle(onSuccess: () -> Unit) = Unit

    /**
     * F4: "In Ordnung" on an element step; [onPassed] runs once the capture is stored and opens the next step. The
     * default only records, so [None] and test doubles keep the placeholder rule (no navigation).
     */
    fun passStep(route: AppRoute.InspectionStep, values: JsonObject, onPassed: () -> Unit) =
        recordStep(route, null, StepStatus.OK, values)

    /** N3 (S1): the user's projects for „Bauvorhaben wechseln“; [onReady] gets them on the main thread. */
    fun loadProjects(onReady: (List<de.baupilot.data.local.ProjectSummary>) -> Unit) = Unit

    /** N3: makes [projectId] the active project; [onDone] returns to Home. */
    fun switchProject(projectId: String, onDone: () -> Unit) = Unit

    /** N3 (S1): creates the project on the server and on the device, then [onDone] opens it. */
    fun createProject(project: de.baupilot.data.local.NewProject, onDone: () -> Unit) = Unit

    /** N3 (S1): the members of the active project (server), for „Beteiligte einladen“. */
    fun loadMembers(onReady: (List<de.baupilot.backend.ProjectMember>) -> Unit) = Unit

    /** N3 (S1): Appwrite mails an invitation to [email] for the active project; [onDone] after it was sent. */
    fun invite(email: String, role: de.baupilot.backend.ProjectRole, onDone: () -> Unit) = invite(email, role, null, onDone)

    /**
     * N3 (S1): [replacing] is the membership of the open invitation this one changes; it is withdrawn first (its link
     * stops working). [onDone] after it was sent, and for a change also after a failure (the list reloads).
     */
    fun invite(email: String, role: de.baupilot.backend.ProjectRole, replacing: String?, onDone: () -> Unit) = Unit

    /**
     * A tap on an open invitation in „Beteiligte“: the system choice „Einladung ändern“ ([onEdit] fills the form),
     * „Erneut senden“ and „Einladung zurückziehen“ (asks first); [onDone] after a resend or withdrawal (the list reloads).
     */
    fun manageInvitation(member: de.baupilot.backend.ProjectMember, onEdit: () -> Unit, onDone: () -> Unit) = Unit

    /** N3 (S1): the invitation link was opened; [onJoined] once accepted (the session is then the invited user's). */
    fun acceptInvitation(invitation: de.baupilot.backend.Invitation, onJoined: () -> Unit) = Unit

    /** M10 N4 „Sichern“ in „Profil bearbeiten“; [onDone] closes the form. */
    fun saveProfile(firstName: String, lastName: String, phone: String, onDone: () -> Unit) = Unit

    /** M10 N9 „Gewerk löschen“ after a system confirmation; [onDeleted] leaves the trade. */
    fun deleteTrade(tradeId: String, tradeName: String, onDeleted: () -> Unit) = Unit

    /** docs/gewerke-verwalten.md: the suggestions of „Gewerk hinzufügen“ (deleted trades first). */
    fun loadTradeSuggestions(onReady: (List<String>) -> Unit) = Unit

    /**
     * docs/gewerke-verwalten.md „Hinzufügen“: [after] is the trade id it follows (`null`: first), the dates are
     * „dd.MM.yyyy“ or empty; [onDone] closes the form.
     */
    fun addTrade(name: String, after: String?, start: String, end: String, onDone: () -> Unit) = Unit

    /** M10 N9 „Sichern“ in „Firma hinzufügen“; [onDone] closes the form. */
    fun addFirm(name: String, email: String, phone: String, onDone: () -> Unit) = Unit

    /** M10 N6: the defects resolved in the app (title, meta, „behoben dd.MM.“) and the total resolved count. */
    fun loadResolved(onReady: (rows: List<de.baupilot.screens.m10.ResolvedRow>, total: Int) -> Unit) = Unit

    /** docs/ux-review-3.md UX3-2: the trades with at least one fixed defect (phase order), for the report entries. */
    fun loadReportTrades(onReady: (List<String>) -> Unit) = Unit

    /**
     * UX3-2: the report „Behobene Mängel“ of [tradeId] in the PDF viewer; null asks for the trade when more than one has
     * fixed defects („Bericht für welches Gewerk?“). Made on the device, never stored as a document.
     */
    fun openResolvedReport(tradeId: String?, onOpen: (AppRoute.Pdf) -> Unit) = Unit

    /** UX3-5: links the document [documentId] to the step [route] (`steps.values.documentId`, status unchanged). */
    fun linkStepDocument(route: AppRoute.InspectionStep, documentId: String) =
        recordStep(route, null, null, JsonObject(mapOf(de.baupilot.app.StepDocument.KEY to kotlinx.serialization.json.JsonPrimitive(documentId))))

    /** M10 A-P3: Profil → Design asks Hell, Dunkel or Systemstandard in a system dialog. */
    fun chooseAppearance() = Unit

    /** M10 A-P2: Konto → „Passwort ändern“ asks the current and the new password in system dialogs. */
    fun changePassword() = Unit

    /** M10 N9: the stored dates of [tradeId] for „Termine bearbeiten“ („dd.MM.yyyy“ or empty, and the two switches). */
    fun loadTradeDates(tradeId: String, onReady: (dates: List<String>, switches: List<Boolean>) -> Unit) = Unit

    /**
     * M10 N9 „Termine bearbeiten → Sichern“; [onDone] closes the form, with the „Plan anpassen“ route when the end moved
     * and following open trades exist (docs/gewerk-erledigt.md).
     */
    fun saveTradeDates(tradeId: String, dates: List<String>, schedule: Boolean, remind: Boolean, onDone: (AppRoute.TradeReplan?) -> Unit) = Unit

    /** docs/gewerk-erledigt.md „Als erledigt markieren“; [onDone] closes the menu, with „Plan anpassen“ when it asks. */
    fun markTradeDone(tradeId: String, onDone: (AppRoute.TradeReplan?) -> Unit) = Unit

    /** docs/gewerk-erledigt.md „Wieder öffnen“. */
    fun reopenTrade(tradeId: String, onDone: () -> Unit) = Unit

    /** docs/gewerk-erledigt.md „Vorziehen“/„Verschieben“: the following open trades by [days]. */
    fun shiftFollowing(tradeId: String, days: Int, onDone: () -> Unit) = Unit

    /** docs/kosten-endpreis.md (KO-D2): the „Kosten“ entry shows only in the running app and for bauherr/architekt. */
    val showsCosts: Boolean get() = false

    /**
     * docs/ux-review-2-navigation.md NV-2: the Kosten tab and the Übersicht's Kosten row follow [showsCosts]; without live
     * actions (snapshots, gallery, placeholder tests) they show like the prototype.
     */
    val costsShown: Boolean get() = showsCosts || !live

    /** „Endpreis eintragen → Speichern“: [text] is a German amount („37.450,00 €“); [onDone] closes the sheet. */
    fun setFinalPrice(tradeId: String, text: String, onDone: () -> Unit) = Unit

    /** „Ausgabe hinzufügen → Sichern“ ([id] `null`: new) with the four fields and the optional trade. */
    fun saveExpense(
        id: String?, title: String, vendor: String, amount: String, date: String, tradeId: String?,
        /** SC-5: a drafted receipt, filed with the expense in one transaction. */
        receipt: java.io.File? = null,
        /** SC-D1: „Beleg entfernen“ on a saved receipt: `documentId` becomes "", the document stays. */
        unlinkReceipt: Boolean = false,
        onDone: () -> Unit,
    ) = Unit

    /** „Löschen“ on an expense. */
    fun deleteExpense(id: String, onDone: () -> Unit) = Unit

    /** docs/finanzierung.md „Geldquelle → Sichern“ ([id] `null`: new) with the form's values. */
    fun saveFunding(id: String?, draft: de.baupilot.screens.costs.FundingDraft, onDone: () -> Unit) = Unit

    /** „Löschen“ on a Geldquelle. */
    fun deleteFunding(id: String, onDone: () -> Unit) = Unit

    /** docs/abschlagszahlungen.md „Abschlag → Sichern“ ([id] `null`: new) with the form's values. */
    fun savePayment(tradeId: String, id: String?, draft: de.baupilot.screens.costs.PaymentDraft, onDone: () -> Unit) = Unit

    /** „Löschen“ on an installment. */
    fun deletePayment(id: String, onDone: () -> Unit) = Unit

    /** docs/rechnungen.md (RE-D10): what this run read from the invoice's PDF (the import's [readDocument]); else `null`. */
    fun readInvoice(documentId: String): de.baupilot.data.DocumentSuggestion? = null

    /** docs/rechnungen.md: screens 71/72 („Nur sichern“, „Bezahlt sichern“, „Als offen markieren“); [save] carries the date as typed. */
    fun saveInvoice(save: de.baupilot.data.InvoiceSave, onDone: () -> Unit) = Unit

    /** docs/eigenleistung.md „Eigenleistung → Sichern“: the switch and the optional estimate (a German amount or empty). */
    fun saveSelfPerformed(tradeId: String, self: Boolean, estimate: String, onDone: () -> Unit) = Unit

    /**
     * docs/haus-fragen.md „Zeitplan übernehmen“: writes the plan of [answers]; [onDone] opens „Ihr Plan steht“ with the
     * first open trade (OB-41a, `null`: none), [onFailed] offers a retry (UX-33).
     */
    fun applyHouseAnswers(answers: HouseAnswers, onDone: (firstOpen: String?) -> Unit, onFailed: () -> Unit = {}) = Unit

    /** docs/ux-review-onboarding.md OB-35a „Nicht mehr anzeigen“: the Zeitplan card stays away for this project. */
    fun dismissHouseQuestions() = Unit

    /** docs/ux-review-2-erster-start.md ES-3 „Ausblenden“. */
    fun hideFirstSteps() = Unit

    /** docs/ux-review-rollen.md RO-24a: the signed-in role where it is known (backend); null keeps every control as today. */
    val knownRole: de.baupilot.backend.ProjectRole? get() = null

    /** RO-24d: false when [members] show the signed-in user did not create the project; true when unknown. */
    fun mayInvite(members: List<de.baupilot.backend.ProjectMember>): Boolean = true

    /** OB-35: the house questions may be (re)applied by the current role (Bauherr and Bauleitung; unknown role too). */
    val mayPlan: Boolean get() = false

    /** docs/haus-fragen.md „Als optional markieren“ / „Fest einplanen“; [onDone] closes the menu. */
    fun setTradeOptional(tradeId: String, optional: Boolean, onDone: () -> Unit) = Unit

    /** M10 N9 „Firma hinzufügen“ with contact person and trade (S1-D8). */
    fun addFirmWith(name: String, email: String, phone: String, contact: String, trade: String, onDone: () -> Unit) =
        addFirm(name, email, phone, onDone)

    /** docs/ux-review-4.md UX4-A „Hausanbieter → Sichern“: the firm and the firm name of all its offers. */
    fun saveProvider(name: String, email: String, phone: String, contact: String, onDone: () -> Unit) = Unit

    /** M10 N5: the project's own templates (title, text). */
    fun loadTemplates(onReady: (List<Pair<String, String>>) -> Unit) = Unit

    /** MA-22a: the choices of „Vorlage einfügen“ for [tradeId] (see [TemplateOrder]). */
    fun loadTemplatesFor(tradeId: String, onReady: (List<Pair<String, String>>) -> Unit) = Unit

    /** M10 N5 „Vorlage anlegen“: asks title and text in system dialogs; [onAdded] reloads the list. */
    fun addTemplate(onAdded: () -> Unit) = Unit

    /** M10 „Konto löschen“ after a system confirmation; [onDeleted] goes to the login. */
    fun deleteAccount(onDeleted: () -> Unit) = Unit

    /** „Konto erstellen“ (screen 51): creates the account and signs in; [onSuccess] after the sign-in. */
    fun register(firstName: String, lastName: String, email: String, password: String, onSuccess: () -> Unit) = Unit

    /** M10 „Foto ändern“: the picker for a JPEG or PNG profile photo. */
    fun changePhoto() = Unit

    /** M10 „ZIP erstellen und teilen“. */
    fun exportProject() = Unit

    /** docs/eigene-pruefpunkte.md: false on a device without camera; „Foto“ then opens the photo picker at once. */
    val hasCamera: Boolean get() = true

    /** docs/eigene-pruefpunkte.md „In Ordnung“ / „Mangel“ on an own point; [onSaved] once stored (an empty title is refused). */
    fun saveOwnPoint(route: AppRoute.OwnPoint, title: String, text: String, status: StepStatus, onSaved: () -> Unit) = Unit

    /** docs/eigene-pruefpunkte.md „Löschen“ after a system confirmation; [onDeleted] leaves the point. */
    fun deleteOwnPoint(route: AppRoute.OwnPoint, onDeleted: () -> Unit) = Unit

    object None : AppActions {
        override fun logIn(email: String, password: String, onSuccess: () -> Unit) = onSuccess()
        override fun signOut(onDone: () -> Unit) = Unit
        override fun recordStep(route: AppRoute, part: String?, status: StepStatus?, values: JsonObject) = Unit
        override fun capturePhoto(route: AppRoute, part: String?, fromGallery: Boolean) = Unit
        override fun saveDefect(draft: DefectFormValues, below: AppRoute?) = Unit
        override fun finishSignOff(inspectionId: String, strokes: SignatureStrokes, craftsman: SignatureStrokes?, onSuccess: () -> Unit) =
            onSuccess()
        override fun importDocument(tradeId: String?, kind: String?, onStored: (String) -> Unit) = Unit
    }
}

/** docs/ux-review-2-scannen.md SC-1: the three rows of „Dokument hinzufügen“ (screen 74). */
enum class DocumentSource { Scan, Photo, File }
