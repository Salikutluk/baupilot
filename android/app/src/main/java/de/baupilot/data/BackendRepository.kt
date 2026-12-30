package de.baupilot.data

import de.baupilot.capture.LiveStep
import java.time.LocalDate
import kotlinx.serialization.json.JsonElement

interface BackendRepository {
    /** The date the app shows as today (F1). */
    suspend fun now(): LocalDate

    /** The day the fixture was designed on (`meta.now`); frozen design texts such as the default Frist are relative to it. */
    suspend fun designNow(): LocalDate = now()

    suspend fun project(): Project
    suspend fun trades(): List<Trade>
    suspend fun schedule(): Schedule
    suspend fun offers(tradeId: String?): List<Offer>
    suspend fun comparison(tradeId: String): Comparison?
    suspend fun documents(): Documents
    suspend fun defects(): List<Defect>
    suspend fun resolvedDefects(): ResolvedDefects
    suspend fun notifications(): List<NotificationGroup>
    suspend fun inspections(): JsonElement
    suspend fun measurements(): JsonElement
    suspend fun screen(name: String): JsonElement?

    /** Captured steps (F2); none means the read models show exactly the fixture. */
    suspend fun steps(): List<LiveStep> = emptyList()

    /** W2: the stored settings switches by prefs key; none means the fixture's `checked`. */
    suspend fun preferences(): Map<String, Boolean> = emptyMap()

    /** M10 N4: the name and phone the user saved in „Profil bearbeiten“; `null` keeps the project owner's (fixture). */
    suspend fun profile(): SavedProfile? = null

    /** M10 „Foto ändern“: the profile photo on this device, if one was chosen. */
    suspend fun avatar(): java.io.File? = null

    /** M10 A-P3: „light“, „dark“ or „system“ (Profil → Design). */
    suspend fun appearance(): String = APPEARANCE_SYSTEM

    /** W9: ids of the documents whose record names a PDF file (imported or synced); none for the fixture. */
    suspend fun documentFiles(): Set<String> = emptySet()

    /** docs/ux-review-2-scannen.md SC-4: the stored PDF of [documentId] on this device, null while it is not loaded. */
    suspend fun documentFile(documentId: String): java.io.File? = null

    /** M10 A-P8: whether the screens show the fixture's demo project; a real project shows only its own data. */
    suspend fun isDemoProject(): Boolean = true

    /** The check lists of created projects (`fixtures/project-checklists.json`). */
    suspend fun projectChecklists(): String? = null

    /** Created project: the firm with the order per trade id. */
    suspend fun awardedFirms(): Map<String, String> = emptyMap()

    /** docs/haus-fragen.md: the trades marked optional (`trades.optional`); none in the demo. */
    suspend fun optionalTrades(): Set<String> = emptySet()

    /** docs/haus-fragen.md: `projects.basement` („yes“, „no“, „open“; empty: unknown). */
    suspend fun basement(): String = ""

    /** docs/ux-review-4.md UX4-A: `projects.construction` („Massiv“, „Holz“, „Fertighaus“; empty: unknown or demo). */
    suspend fun construction(): String = ""

    /** UX4-A: the firm „Hausanbieter“ and the trades it takes (by its offers „über Hausanbieter“); `null` without one. */
    suspend fun provider(): de.baupilot.app.Provider? = null

    /** docs/ux-review-onboarding.md: the standard trades the house questions start from (ids, names, windows). */
    suspend fun planTemplate(): List<de.baupilot.app.PlanTrade> =
        trades().sortedBy { it.phase }.map { de.baupilot.app.PlanTrade(it.id, it.name, it.window) }

    /** OB-35d: a real project's live trades with the reason a protected one stays; `null` in the demo. */
    suspend fun liveTrades(): List<de.baupilot.app.LiveTrade>? = null

    /** OB-35b: the Zeitplan card „Zeitplan an Ihr Haus anpassen“ shows (real project, neither applied nor dismissed). */
    suspend fun houseQuestionsOpen(): Boolean = false

    /** docs/ux-review-2-erster-start.md ES-1–ES-3: „Erste Schritte“ of a new real project; `null` in the demo. */
    suspend fun firstSteps(): de.baupilot.app.FirstSteps? = null

    /** docs/gewerke-verwalten.md: the deleted trades of the active project (id, name). */
    suspend fun deletedTrades(): List<Pair<String, String>> = emptyList()

    /** docs/kosten-endpreis.md: what the cost overview is computed from. */
    suspend fun costInputs(): CostInputs

    /** docs/rechnungen.md: ids of the documents stored as final invoices; none for the fixture. */
    suspend fun finalInvoices(): Set<String> = emptySet()
}

/** M10 N4: what „Profil bearbeiten“ stores on the device. */
data class SavedProfile(val name: String, val phone: String)

const val APPEARANCE_SYSTEM = "system"
const val APPEARANCE_LIGHT = "light"
const val APPEARANCE_DARK = "dark"
