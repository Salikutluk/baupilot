package de.baupilot.app

import android.content.ActivityNotFoundException
import android.net.Uri
import android.util.Log
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.listSaver
import de.baupilot.AppServices
import de.baupilot.AppText
import de.baupilot.R
import de.baupilot.backend.LoginRefusal
import de.baupilot.backend.LoginResult
import de.baupilot.capture.CaptureRefusal
import de.baupilot.capture.CaptureResult
import de.baupilot.capture.DefectDraft
import de.baupilot.capture.ImportRequest
import de.baupilot.capture.ImportSource
import de.baupilot.capture.PdfCache
import de.baupilot.capture.PdfSource
import de.baupilot.capture.PhotoOwner
import de.baupilot.capture.ProjectExport
import de.baupilot.capture.SignOffCapture
import de.baupilot.capture.StepCapture
import de.baupilot.capture.StepKeys
import de.baupilot.capture.StepStatus
import de.baupilot.data.DocumentSuggestion
import de.baupilot.data.Firm
import de.baupilot.data.OfferTextReader
import de.baupilot.data.RepositoryException
import de.baupilot.inspection.SignatureStrokes
import de.baupilot.screens.ScreenCopy
import de.baupilot.screens.m10.ResolvedRow
import de.baupilot.sync.RemoteErrorKind
import de.baupilot.sync.RemoteException
import de.baupilot.backend.Invitation
import de.baupilot.backend.ProjectMember
import de.baupilot.backend.ProjectRole
import de.baupilot.data.local.NewProject
import de.baupilot.data.local.ProjectSummary
import java.io.File
import java.io.IOException
import java.time.LocalDate
import java.util.UUID
import de.baupilot.protocol.ImagePdf
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.CoroutineStart
import kotlinx.coroutines.Deferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.async
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive

private const val TAG = "RootActions"

/** What the activity-result launchers need to bring back (D12, §5.10): a camera shot or a picked document. */
sealed interface PendingCapture {
    data class Photo(val photoId: String, val projectId: String, val owner: PhotoOwner) : PendingCapture
    /** [title]: docs/ux-review-3.md UX3-5, the stored document's title („Heizplan“); null keeps the usual one. */
    data class Import(val tradeId: String?, val kind: String, val source: DocumentSource = DocumentSource.File, val title: String? = null) : PendingCapture

    /** docs/ux-review-2-scannen.md SC-4/SC-5: a receipt for „Ausgabe“, drafted until „Sichern“. */
    data class Receipt(val source: DocumentSource) : PendingCapture

    /** M10 „Foto ändern“: the picker chooses the profile photo. */
    data object Avatar : PendingCapture

    /** docs/ux-review-2-felder.md FE-6/FE-7: the photo of „Als behoben markieren“, held until the defect is resolved. */
    data class Resolution(val photoId: String, val projectId: String, val defectId: String) : PendingCapture
}

/**
 * State that must outlive an activity recreation while the camera or the document picker is open: the pending
 * capture and the id of the draft defect whose photos are not saved yet (I11). Kept in `rememberSaveable`, so it also
 * outlives a process death: then the held photo of a fix and the receipt draft come back too.
 */
class CaptureSession {
    var pending: PendingCapture? = null
    var draftId: String? = null

    /** FE-6/FE-7: per defect the held photo of the fix (photo id, project id); Compose state, so the dialog follows it. */
    val resolutionPhotos = mutableStateMapOf<String, Pair<String, String>>()

    /** SC-4/SC-5: the path of the receipt drafted for the open „Ausgabe“, until „Sichern“ or leaving it. */
    var receiptDraft by mutableStateOf<String?>(null)

    /** A photo control was tapped and its project lookup is running; not saved, a recreation cancels the lookup (M8). */
    var resolving: Boolean = false

    /** Set by the defect save, read and cleared by the next navigation change (see [RootActions.onNavigation]). */
    var draftSaved: Boolean = false

    companion object {
        private const val STEP = "step"
        private const val DRAFT = "draft"
        private const val IMPORT = "import"
        private const val AVATAR = "avatar"
        private const val RESOLUTION = "resolution"
        private const val RECEIPT = "receipt"

        /**
         * `[type, a, b, c, d, draftId, receiptDraft]`, then per held fix photo `defectId, photoId, projectId`; empty
         * strings for null and unused slots.
         */
        val Saver: Saver<CaptureSession, Any> = listSaver<CaptureSession, Any>(
            save = { session ->
                val draft = session.draftId.orEmpty()
                val held = listOf(session.receiptDraft.orEmpty()) +
                    session.resolutionPhotos.flatMap { (defect, photo) -> listOf(defect, photo.first, photo.second) }
                when (val pending = session.pending) {
                    is PendingCapture.Photo -> when (val owner = pending.owner) {
                        is PhotoOwner.Step ->
                            listOf(STEP, pending.photoId, pending.projectId, owner.stepKey, owner.tradeId, draft)
                        is PhotoOwner.DefectDraft ->
                            listOf(DRAFT, pending.photoId, pending.projectId, owner.draftId, "", draft)
                    }
                    is PendingCapture.Import -> listOf(IMPORT, pending.tradeId.orEmpty(), pending.kind, pending.source.name, pending.title.orEmpty(), draft)
                    is PendingCapture.Receipt -> listOf(RECEIPT, pending.source.name, "", "", "", draft)
                    PendingCapture.Avatar -> listOf(AVATAR, "", "", "", "", draft)
                    is PendingCapture.Resolution -> listOf(RESOLUTION, pending.photoId, pending.projectId, pending.defectId, "", draft)
                    null -> listOf("", "", "", "", "", draft)
                } + held
            },
            restore = { values ->
                val saved = values.map { it as String }
                CaptureSession().apply {
                    draftId = saved[5].ifEmpty { null }
                    receiptDraft = saved.getOrNull(6)?.ifEmpty { null }
                    saved.drop(7).chunked(3).filter { it.size == 3 }.forEach { (defect, photo, project) ->
                        resolutionPhotos[defect] = photo to project
                    }
                    pending = when (saved[0]) {
                        STEP -> PendingCapture.Photo(saved[1], saved[2], PhotoOwner.Step(saved[3], saved[4]))
                        DRAFT -> PendingCapture.Photo(saved[1], saved[2], PhotoOwner.DefectDraft(saved[3]))
                        IMPORT -> PendingCapture.Import(
                            saved[1].ifEmpty { null }, saved[2],
                            DocumentSource.entries.firstOrNull { it.name == saved[3] } ?: DocumentSource.File,
                            saved[4].ifEmpty { null },
                        )
                        RECEIPT -> DocumentSource.entries.firstOrNull { it.name == saved[1] }?.let { PendingCapture.Receipt(it) }
                        AVATAR -> PendingCapture.Avatar
                        RESOLUTION -> PendingCapture.Resolution(saved[1], saved[2], saved[3])
                        else -> null
                    }
                }
            },
        )
    }
}

/** Android's side of [RootActions]: Toasts, the FileProvider, the two launchers and the haptic confirmation. */
interface RootEnvironment {
    /** Safe to call from any thread. */
    fun toast(text: String)

    /** Throws [IllegalArgumentException] for a file outside the provider's paths. */
    fun uriFor(file: File): Uri

    /** Throws [ActivityNotFoundException] when no camera app exists. */
    fun launchCamera(target: Uri)

    /** docs/eigene-pruefpunkte.md: the system photo picker (images only). Throws [ActivityNotFoundException] without one. */
    fun launchGallery() = Unit

    /** docs/eigene-pruefpunkte.md: false on a device without a camera. */
    val hasCamera: Boolean get() = true

    /** docs/eigene-pruefpunkte.md: copies the picked image into [target] as a JPEG; false when it is no readable image. */
    fun copyImage(uri: Uri, target: File): Boolean = false

    /** Throws [ActivityNotFoundException] when no document app exists. */
    fun launchDocument(types: Array<String> = arrayOf("application/pdf"))

    /** docs/ux-review-2-scannen.md SC-1: a camera and Google Play services, so the ML Kit scanner can run. */
    val canScan: Boolean get() = false

    /** SC-2: starts the ML Kit scanner; [onUnavailable] (main thread) when it cannot start, e.g. its module is not loaded. */
    fun launchScanner(onUnavailable: () -> Unit) = onUnavailable()

    /** SC-3/SC-5: like [copyImage], then upright (EXIF orientation applied) with at most 3000 px edge. */
    fun copyUprightImage(uri: Uri, target: File): Boolean = copyImage(uri, target)

    /** docs/angebot-auslesen.md: the text of an imported PDF, read on the device; "" when none can be read. */
    suspend fun documentText(source: ImportSource): String = ""

    fun source(uri: Uri): ImportSource

    fun confirm()

    /** M9: a system confirmation dialog; [onConfirm] runs on the main thread after [confirmLabel]. */
    fun ask(title: String, message: String, confirmLabel: String, onConfirm: () -> Unit) = Unit

    /** W8: opens the device's mail app; false when none exists. */
    fun mail(to: String, subject: String): Boolean = false

    /** W9: the system share sheet for a PDF (or a file of [mime]); false when nothing can receive it. */
    fun share(file: File, title: String, mime: String = "application/pdf"): Boolean = false

    /** W11: a system list dialog; [onPick] gets the index on the main thread. */
    fun choose(title: String, items: List<String>, onPick: (Int) -> Unit) = Unit

    /** W15, W18: a system dialog with one text field; [onValue] gets the trimmed text after OK. */
    fun prompt(title: String, hint: String, numeric: Boolean, onValue: (String) -> Unit) = Unit

    /** M10 A-P2: like [prompt], with the input hidden (a password). */
    fun promptPassword(title: String, hint: String, onValue: (String) -> Unit) = Unit

    /** W3: schedules (or with null [atMillis] cancels) the local smoke alarm reminder. */
    fun scheduleSmokeReminder(atMillis: Long?, title: String, text: String) = Unit

    /** W19: the activity the OAuth browser flow returns to; null outside an activity. */
    fun activity(): androidx.activity.ComponentActivity? = null
}

/** The fixed German refusal texts (D12); not part of the prototype. */
object RootToasts {
    val INVALID_CREDENTIALS get() = AppText.get(R.string.root_invalid_credentials)
    // docs/ux-review-feedback.md FB-18d: the texts of a missing network and a silent server are the app's shared ones.
    const val OFFLINE = FailureTexts.OFFLINE
    const val SERVER_DOWN = FailureTexts.SERVER
    val RATE_LIMITED get() = AppText.get(R.string.root_rate_limited)
    val NOT_CONFIGURED get() = AppText.get(R.string.root_not_configured)
    val UNKNOWN get() = AppText.get(R.string.root_unknown)
    val EMPTY_SIGNATURE get() = AppText.get(R.string.root_empty_signature)
    val NOT_PDF get() = AppText.get(R.string.root_not_pdf)
    val TOO_LARGE get() = AppText.get(R.string.root_too_large)
    val STORAGE_FAILED get() = AppText.get(R.string.root_storage_failed)
    /** RO-24b: the quiet line under the locked price (the second sentence of [OFFER_FORBIDDEN]). */
    val OFFER_PRICE_FORBIDDEN get() = AppText.get(R.string.root_offer_price_forbidden)
    val OFFER_FORBIDDEN get() = AppText.get(R.string.root_offer_forbidden, OFFER_PRICE_FORBIDDEN)
    val NO_FIRM_EMAIL get() = AppText.get(R.string.root_no_firm_email)
    val NO_MAIL_APP get() = AppText.get(R.string.root_no_mail_app)
    val AWARD_MESSAGE get() = AppText.get(R.string.root_award_message)
    val AWARD_CONFIRM get() = AppText.get(R.string.root_award_confirm)

    fun reminderQueued(firm: String) = AppText.get(R.string.root_reminder_queued, firm)
    fun awardQueued(firm: String) = AppText.get(R.string.root_award_queued, firm)
    fun askSubject(firm: String, price: String) = AppText.get(R.string.root_ask_subject, firm, price)
    val NO_FILE get() = AppText.get(R.string.root_no_file)
    val NO_PROTOCOL get() = AppText.get(R.string.root_no_protocol)
    val DOWNLOAD_FAILED get() = AppText.get(R.string.root_download_failed)
    val NO_SHARE_APP get() = AppText.get(R.string.root_no_share_app)
    val CHANGE_TITLE get() = AppText.get(R.string.root_change_title)
    val CHANGE_TRADE get() = AppText.get(R.string.root_change_trade)
    val CHANGE_KIND get() = AppText.get(R.string.root_change_kind)
    val UNSENT_TITLE get() = AppText.get(R.string.root_unsent_title)
    val UNSENT_CONFIRM get() = AppText.get(R.string.root_unsent_confirm)
    fun unsent(count: Int) = AppText.get(if (count == 1) R.string.root_unsent_one else R.string.root_unsent_other, count)
    val READING_HINT get() = AppText.get(R.string.root_reading_hint)
    fun readingTitle(day: Int) = AppText.get(R.string.root_reading_title, day)
    val RECOVERY_TITLE get() = AppText.get(R.string.root_recovery_title)
    val RECOVERY_HINT get() = AppText.get(R.string.root_recovery_hint)
    val RECOVERY_SENT get() = AppText.get(R.string.root_recovery_sent)
    val RECOVERY_FAILED get() = AppText.get(R.string.root_recovery_failed)

    /** docs/willkommen-und-bestaetigung.md WB-3 „Erneut senden“. */
    val VERIFY_SENT get() = AppText.get(R.string.root_verify_sent)
    val VERIFY_LATER get() = AppText.get(R.string.root_verify_later)

    /** WB-3: the text after „Erneut senden“; `null` is success, 429 asks to wait, else the usual failure texts. */
    fun verifyResult(error: Throwable?): String {
        if (error == null) return VERIFY_SENT
        var cause: Throwable? = error
        while (cause != null) {
            val code = when (cause) {
                is io.appwrite.exceptions.AppwriteException -> cause.code
                is RemoteException -> cause.code
                else -> null
            }
            if (code == HTTP_TOO_MANY_REQUESTS) return VERIFY_LATER
            cause = cause.cause?.takeIf { it !== cause }
        }
        return FailureTexts.of(error) ?: RECOVERY_FAILED
    }

    private const val HTTP_TOO_MANY_REQUESTS = 429

    val NAME_MISSING get() = AppText.get(R.string.root_name_missing)
    val PROFILE_SAVED get() = AppText.get(R.string.root_profile_saved)
    val DATES_INVALID get() = AppText.get(R.string.root_dates_invalid)
    val DATES_SAVED get() = AppText.get(R.string.root_dates_saved)
    val TEMPLATE_TITLE get() = AppText.get(R.string.root_template_title)
    val TEMPLATE_NAME get() = AppText.get(R.string.root_template_name)
    val TEMPLATE_TEXT get() = AppText.get(R.string.root_template_text)
    val TEMPLATE_SAVED get() = AppText.get(R.string.root_template_saved)
    val ACCOUNT_DELETE_TITLE get() = AppText.get(R.string.root_account_delete_title)
    val ACCOUNT_DELETE_CONFIRM get() = AppText.get(R.string.root_account_delete_confirm)
    val ACCOUNT_DELETE_FAILED get() = AppText.get(R.string.root_account_delete_failed)
    val PHOTO_SAVED get() = AppText.get(R.string.root_photo_saved)
    val PHOTO_INVALID get() = AppText.get(R.string.root_photo_invalid)
    val PHOTO_UPLOAD_FAILED get() = AppText.get(R.string.root_photo_upload_failed)
    val EXPORT_FAILED get() = AppText.get(R.string.root_export_failed)
    val PASSWORD_TITLE get() = AppText.get(R.string.root_password_title)
    val PASSWORD_CURRENT get() = AppText.get(R.string.root_password_current)
    val PASSWORD_NEW get() = AppText.get(R.string.root_password_new)
    val PASSWORD_TOO_SHORT get() = AppText.get(R.string.root_password_too_short)
    val REGISTER_PASSWORD_SHORT get() = AppText.get(R.string.root_register_password_short)
    val PROVIDER_DISABLED get() = AppText.get(R.string.root_provider_disabled)
    val EMAIL_TAKEN get() = AppText.get(R.string.root_email_taken)
    val REGISTRATION_INVALID get() = AppText.get(R.string.root_registration_invalid)
    val PASSWORD_CHANGED get() = AppText.get(R.string.root_password_changed)
    val PASSWORD_FAILED get() = AppText.get(R.string.root_password_failed)
    val TRADE_DELETE_TITLE get() = AppText.get(R.string.root_trade_delete_title)
    fun tradeDeleteMessage(name: String) = AppText.get(R.string.root_trade_delete_message, name)
    val TRADE_DELETE_CONFIRM get() = AppText.get(R.string.root_trade_delete_confirm)
    val EXPENSE_DELETE_TITLE get() = AppText.get(R.string.root_expense_delete_title)
    val PAYMENT_DELETE_TITLE get() = AppText.get(R.string.root_payment_delete_title)
    val TRADE_DELETE_FORBIDDEN get() = AppText.get(R.string.root_trade_delete_forbidden)
    val TRADE_EDIT_FORBIDDEN get() = AppText.get(R.string.root_trade_edit_forbidden)
    val TRADE_DONE get() = AppText.get(R.string.root_trade_done)
    val PLAN_SHIFTED get() = AppText.get(R.string.root_plan_shifted)
    val COSTS_FORBIDDEN get() = AppText.get(R.string.root_costs_forbidden)
    val AMOUNT_INVALID get() = AppText.get(R.string.root_amount_invalid)
    val EXPENSE_TITLE_MISSING get() = AppText.get(R.string.root_expense_title_missing)
    val EXPENSE_DATE_INVALID get() = AppText.get(R.string.root_expense_date_invalid)
    val FINAL_PRICE_SAVED get() = AppText.get(R.string.root_final_price_saved)
    val EXPENSE_SAVED get() = AppText.get(R.string.root_expense_saved)
    val EXPENSE_DELETED get() = AppText.get(R.string.root_expense_deleted)
    // docs/finanzierung.md
    val SOURCE_TITLE_MISSING get() = AppText.get(R.string.root_source_title_missing)
    val INTEREST_INVALID get() = AppText.get(R.string.root_interest_invalid)
    val SOURCE_SAVED get() = AppText.get(R.string.root_source_saved)
    val SOURCE_DELETED get() = AppText.get(R.string.root_source_deleted)
    // docs/abschlagszahlungen.md (AZ-A4)
    val PAYMENT_TITLE_MISSING get() = AppText.get(R.string.root_payment_title_missing)
    val PERCENT_INVALID get() = AppText.get(R.string.root_percent_invalid)
    val PAYMENT_SAVED get() = AppText.get(R.string.root_payment_saved)
    val PAYMENT_DELETED get() = AppText.get(R.string.root_payment_deleted)
    val INVOICE_SAVED get() = AppText.get(R.string.root_invoice_saved)
    val PAID_SAVED get() = AppText.get(R.string.root_paid_saved)
    val MARKED_OPEN get() = AppText.get(R.string.root_marked_open)
    // docs/eigenleistung.md (EL-A3)
    val SELF_SAVED get() = AppText.get(R.string.root_self_saved)
    val SELF_REMOVED get() = AppText.get(R.string.root_self_removed)
    // docs/eigene-pruefpunkte.md (EP-A2, EP-A5)
    val OWN_TITLE_MISSING get() = AppText.get(R.string.root_own_title_missing)
    val OWN_DELETE_TITLE get() = AppText.get(R.string.root_own_delete_title)
    val OWN_DELETE_CONFIRM get() = AppText.get(R.string.root_own_delete_confirm)
    val PHOTO_UNREADABLE get() = AppText.get(R.string.root_photo_unreadable)
    // docs/ux-review-2-scannen.md SC-6
    val SCANNER_UNAVAILABLE get() = AppText.get(R.string.root_scanner_unavailable)
    val PHOTO_PDF_UNREADABLE get() = AppText.get(R.string.root_photo_pdf_unreadable)
    val TRADE_DELETE_PHASE get() = AppText.get(R.string.root_trade_delete_phase)
    // docs/gewerke-verwalten.md (GV-A3)
    val TRADE_ADD_FORBIDDEN get() = AppText.get(R.string.root_trade_add_forbidden)
    val TRADE_DUPLICATE get() = AppText.get(R.string.root_trade_duplicate)
    val TRADE_ADDED get() = AppText.get(R.string.root_trade_added)
    // docs/haus-fragen.md (HF-A9)
    val OPTIONAL_FORBIDDEN get() = AppText.get(R.string.root_optional_forbidden)
    val OPTIONAL_ON get() = AppText.get(R.string.root_optional_on)
    val OPTIONAL_OFF get() = AppText.get(R.string.root_optional_off)
    val TRADE_RESTORED get() = AppText.get(R.string.root_trade_restored)
    val FIRM_SAVED get() = AppText.get(R.string.root_firm_saved)
    val CREATE_FAILED get() = AppText.get(R.string.root_create_failed)
    val CREATE_FORBIDDEN get() = AppText.get(R.string.root_create_forbidden)
    val EMAIL_INVALID get() = AppText.get(R.string.root_email_invalid)
    val INVITE_FAILED get() = AppText.get(R.string.root_invite_failed)
    val INVITE_FORBIDDEN get() = AppText.get(R.string.root_invite_forbidden)
    fun inviteSent(email: String) = AppText.get(R.string.root_invite_sent, email)
    val INVITE_OTHER_ACCOUNT get() = AppText.get(R.string.root_invite_other_account)
    val INVITE_ACCEPTED get() = AppText.get(R.string.root_invite_accepted)
    val ACCEPT_FAILED get() = AppText.get(R.string.root_accept_failed)
    val INVITE_CANCELLED get() = AppText.get(R.string.root_invite_cancelled)
    val INVITE_CANCEL_FAILED get() = AppText.get(R.string.root_invite_cancel_failed)
    val INVITE_CHANGE get() = AppText.get(R.string.root_invite_change)
    val INVITE_RESEND get() = AppText.get(R.string.root_invite_resend)
    val INVITE_CANCEL get() = AppText.get(R.string.root_invite_cancel)
    fun inviteCancelTitle(email: String) = AppText.get(R.string.root_invite_cancel_title, email)
    val INVITE_CANCEL_MESSAGE get() = AppText.get(R.string.root_invite_cancel_message)
    val INVITE_CANCEL_CONFIRM get() = AppText.get(R.string.root_invite_cancel_confirm)

    fun of(reason: LoginRefusal): String = when (reason) {
        LoginRefusal.InvalidCredentials -> INVALID_CREDENTIALS
        LoginRefusal.Offline -> OFFLINE
        LoginRefusal.ServerDown -> SERVER_DOWN
        LoginRefusal.RateLimited -> RATE_LIMITED
        LoginRefusal.NotConfigured -> NOT_CONFIGURED
        LoginRefusal.Unknown -> UNKNOWN
        LoginRefusal.EmailTaken -> EMAIL_TAKEN
        LoginRefusal.InvalidRegistration -> REGISTRATION_INVALID
        LoginRefusal.ProviderDisabled -> PROVIDER_DISABLED
    }

    fun of(reason: CaptureRefusal): String = when (reason) {
        CaptureRefusal.EmptySignature -> EMPTY_SIGNATURE
        CaptureRefusal.NotPdf -> NOT_PDF
        CaptureRefusal.TooLarge -> TOO_LARGE
        CaptureRefusal.UnknownProject, CaptureRefusal.StorageFailed -> STORAGE_FAILED
        CaptureRefusal.Duplicate -> TRADE_DUPLICATE
    }
}

/**
 * The real [AppActions] (D6, §5.10). Repository writes, `logIn`, `signOut` and `finishSignOff` run on
 * `services.appScope`, so navigation is immediate and a recreation does not cancel them; the composition's [uiScope]
 * only awaits them for the Toast and the navigation. They start without a dispatch hop, so a non-suspending auth
 * completes within the click, and `services.inFlight` ignores a second tap while one runs. Every refusal becomes a
 * Toast; successful captures only confirm haptically (D12).
 */
class RootActions(
    private val services: AppServices,
    private val data: () -> AppData?,
    private val session: CaptureSession,
    private val uiScope: CoroutineScope,
    private val environment: RootEnvironment,
) : AppActions {
    override fun logIn(email: String, password: String, onSuccess: () -> Unit) {
        val work = inBackground(LOGIN) {
            val result = services.auth.logIn(email, password)
            if (result is LoginResult.Success) afterLogin(result.userId)
            result
        } ?: return
        startOnMain {
            try {
                when (val result = work.await()) {
                    is LoginResult.Success -> onSuccess()
                    is LoginResult.Refused -> environment.toast(RootToasts.of(result.reason))
                }
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                Log.w(TAG, "Login failed", e)
                environment.toast(RootToasts.UNKNOWN)
            }
        }
    }

    /**
     * „Konto erstellen“: name, e-mail and password (≥ 8) are checked here; the server refuses a taken e-mail or a
     * rejected password with a hint. Success signs in like a login.
     */
    override fun register(firstName: String, lastName: String, email: String, password: String, onSuccess: () -> Unit) {
        val name = listOf(firstName.trim(), lastName.trim()).filter { it.isNotEmpty() }.joinToString(" ")
        val address = email.trim()
        when {
            name.isEmpty() -> return environment.toast(RootToasts.NAME_MISSING)
            !EMAIL.matches(address) -> return environment.toast(RootToasts.EMAIL_INVALID)
            password.length < 8 -> return environment.toast(RootToasts.REGISTER_PASSWORD_SHORT)
        }
        val work = inBackground(LOGIN) {
            val result = services.auth.register(address, password, name)
            if (result is LoginResult.Success) {
                afterLogin(result.userId)
                requestVerification()
            }
            result
        } ?: return
        startOnMain {
            try {
                when (val result = work.await()) {
                    is LoginResult.Success -> onSuccess()
                    is LoginResult.Refused -> environment.toast(RootToasts.of(result.reason))
                }
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                Log.w(TAG, "Registration failed", e)
                environment.toast(RootToasts.UNKNOWN)
            }
        }
    }

    /**
     * After „Konto erstellen“ Appwrite mails a confirmation link to the new address (backend/appwrite/sites/verify);
     * the welcome mail comes from the server (function welcome-mail). Best effort: a failure never blocks the sign-in.
     */
    private fun requestVerification() {
        val url = services.config.verifyUrl
        if (url.isBlank()) return
        services.appScope.launch { guarded("verification") { services.auth.createVerification(url) } }
    }

    /**
     * docs/willkommen-und-bestaetigung.md WB-3 „Erneut senden“ in the reminder: Appwrite mails a new confirmation link;
     * a toast says it is on its way, asks to wait (429) or names the failure.
     */
    fun resendVerification() {
        val url = services.config.verifyUrl
        if (url.isBlank()) return environment.toast(RootToasts.NOT_CONFIGURED)
        services.appScope.launch {
            val error = try {
                services.auth.createVerification(url)
                null
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                Log.w(TAG, "Verification failed", e)
                e
            }
            environment.toast(RootToasts.verifyResult(error))
        }
    }

    /** The follow-up work of D22/D25 runs in the background; one failing step never blocks the next. */
    private fun afterLogin(userId: String) {
        services.appScope.launch {
            guarded("requeueParked") { services.database.outbox().requeueParked() }
            services.auth.cachedRole?.let { role -> guarded("ensureMember") { services.repository.ensureMember(userId, role) } }
            guarded("push register") { services.push.register(userId) }
            services.sync.schedulePeriodic()
            services.sync.requestSync()
        }
    }

    /**
     * S3 (R25): with an empty outbox the sign-out goes ahead; otherwise a system dialog asks whether the captures not yet
     * sent may be discarded, and "Abbrechen" keeps the session. The sign-out itself runs in the background like before.
     */
    override fun signOut(onDone: () -> Unit) {
        services.appScope.launch {
            val pending = try {
                services.database.outbox().all().size
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                Log.w(TAG, "Outbox could not be read", e)
                0
            }
            withContext(Dispatchers.Main) {
                if (pending == 0) {
                    finishSignOut(onDone)
                } else {
                    environment.ask(RootToasts.UNSENT_TITLE, RootToasts.unsent(pending), RootToasts.UNSENT_CONFIRM) {
                        finishSignOut(onDone)
                    }
                }
            }
        }
    }

    /** D22 and S3: the session, cached user and push target go, then every local record, the outbox and every file. */
    private fun finishSignOut(onDone: () -> Unit) {
        val work = inBackground(SIGN_OUT) {
            try {
                services.push.unregister()
                services.auth.logOut()
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                Log.w(TAG, "Remote sign-out failed", e)
            }
            services.auth.clearCachedUser()
            services.sync.cancelAll()
            guarded("wipe") { services.repository.wipe() }
        } ?: return
        startOnMain {
            work.await()
            onDone()
        }
    }

    override fun recordStep(route: AppRoute, part: String?, status: StepStatus?, values: JsonObject) {
        val stepKey = StepKeys.of(route, part) ?: return
        val tradeId = tradeIdOf(route) ?: return
        write { services.repository.recordStep(StepCapture(stepKey, tradeId, status, values)) }
    }

    override val live: Boolean get() = true

    override fun setPreference(key: String, on: Boolean) {
        services.appScope.launch {
            guarded("setPreference") { services.repository.setPreference(key, on) }
            // Only the notification switches matter to the backend (deadline-reminders reads notifyDeadlines).
            guarded("updatePrefs") { services.auth.updatePrefs(services.repository.preferences()) }
        }
    }

    override fun resolveDefect(defectId: String, on: java.time.LocalDate?) {
        // FE-7: the held photo goes with it (its row and upload are written by the repository).
        val photo = resolutionPhotos.remove(defectId)?.let { it.first to resolutionFile(it) }?.takeIf { it.second.exists() }
        write { services.repository.resolveDefect(defectId, services.auth.cachedUserId, on, photo?.first, photo?.second) }
    }

    override fun remindDefect(defectId: String, onPreview: (MailPreview) -> Unit) {
        mailWith("remindDefect") {
            val defect = services.repository.defects().firstOrNull { it.id == defectId } ?: return@mailWith
            val firm = services.repository.firms().firstOrNull { it.name == defect.responsible }
            previewTo(firm, FirmMail.DEFECT_REMINDER, defectId, onPreview, title = defect.title, deadlineLabel = defect.deadlineLabel)
        }
    }

    override fun remindOffer(offerId: String, onPreview: (MailPreview) -> Unit) {
        mailWith("remindOffer") {
            val offer = services.repository.offers(null).firstOrNull { it.id == offerId } ?: return@mailWith
            previewTo(services.repository.firms().firstOrNull { it.id == offer.firmId }, FirmMail.OFFER_REMINDER, offerId, onPreview)
        }
    }

    /**
     * W5/MA-23a: a firm with an address gets „E-Mail-Vorschau“ (the text of `composeMail`, [FirmMail]); one without it
     * the hint as before (MA-23d). Nothing is written here: only [sendMail] writes the `outgoing` row.
     */
    private suspend fun previewTo(
        firm: Firm?, kind: String, refId: String, onPreview: (MailPreview) -> Unit,
        title: String? = null, deadlineLabel: String? = null, price: String? = null,
    ) {
        val email = firm?.email
        if (firm == null || email.isNullOrBlank()) {
            environment.toast(RootToasts.NO_FIRM_EMAIL)
            return
        }
        val mail = FirmMail.compose(kind, firm.name, services.repository.project().address, title, deadlineLabel, price) ?: return
        val preview = MailPreview(kind, refId, firm.id, firm.name, email, mail)
        withContext(Dispatchers.Main) { onPreview(preview) }
    }

    override fun sendMail(preview: MailPreview) {
        mailWith("sendMail") {
            if (preview.kind == FirmMail.AWARD) {
                val result = store { services.repository.awardOffer(preview.refId, services.auth.cachedUserId) }
                if (result is CaptureResult.Ok) environment.toast(RootToasts.awardQueued(preview.firmName))
            } else {
                val result = store { services.repository.queueMail(preview.kind, preview.refId, preview.firmId, services.auth.cachedUserId) }
                if (result is CaptureResult.Ok) environment.toast(RootToasts.reminderQueued(preview.firmName))
            }
        }
    }

    override fun awardOffer(offerId: String, label: String, onPreview: (MailPreview) -> Unit) {
        environment.ask("$label?", RootToasts.AWARD_MESSAGE, RootToasts.AWARD_CONFIRM) {
            mailWith("awardOffer") {
                val offer = services.repository.offers(null).firstOrNull { it.id == offerId } ?: return@mailWith
                val firm = services.repository.firms().firstOrNull { it.id == offer.firmId }
                // MA-23d: without an address the award goes ahead and says so, as before; with one the preview comes first.
                if (firm != null && !firm.email.isNullOrBlank()) {
                    return@mailWith previewTo(firm, FirmMail.AWARD, offerId, onPreview, price = offer.price)
                }
                val result = store { services.repository.awardOffer(offerId, services.auth.cachedUserId) }
                if (result is CaptureResult.Ok) environment.toast(RootToasts.NO_FIRM_EMAIL)
            }
        }
    }

    override fun askOffer(offerId: String) {
        mailWith("askOffer") {
            val offer = services.repository.offers(null).firstOrNull { it.id == offerId } ?: return@mailWith
            val email = services.repository.firms().firstOrNull { it.id == offer.firmId }?.email
            if (email.isNullOrBlank()) {
                environment.toast(RootToasts.NO_FIRM_EMAIL)
                return@mailWith
            }
            withContext(Dispatchers.Main) {
                if (!environment.mail(email, RootToasts.askSubject(offer.firm, offer.price))) environment.toast(RootToasts.NO_MAIL_APP)
            }
        }
    }

    override fun markNotificationRead(id: String) {
        write { services.repository.markNotificationsRead(listOf(id)) }
    }

    override fun markAllNotificationsRead() {
        val ids = data()?.notifications?.groups?.flatMap { group -> group.items.filter { it.unread }.map { it.id } }.orEmpty()
        if (ids.isNotEmpty()) write { services.repository.markNotificationsRead(ids) }
    }

    private val pdfs by lazy { PdfCache(services.database, services.files, services.remote) }

    /** The local PDF, downloaded when needed; a failed download is null after its Toast. */
    private suspend fun pdfOrNull(source: PdfSource, id: String): File? = try {
        withContext(services.io) { pdfs.file(source, id) }
    } catch (e: RemoteException) {
        Log.w(TAG, "PDF download failed", e)
        environment.toast(FailureTexts.of(e) ?: RootToasts.DOWNLOAD_FAILED)
        null
    } catch (e: IOException) {
        Log.w(TAG, "PDF could not be stored", e)
        environment.toast(RootToasts.DOWNLOAD_FAILED)
        null
    }

    override fun loadPdf(route: AppRoute.Pdf, onReady: (File?) -> Unit) {
        startOnMain { onReady(if (route.source == PdfSource.Report) reportFile(route.id) else pdfOrNull(route.source, route.id)) }
    }

    override fun sharePdf(source: PdfSource, id: String, title: String) {
        if (source == PdfSource.Report) {
            startOnMain {
                val file = reportFile(id) ?: return@startOnMain environment.toast(RootToasts.NO_FILE)
                if (!environment.share(file, title)) environment.toast(RootToasts.NO_SHARE_APP)
            }
            return
        }
        startOnMain {
            if (!withContext(services.io) { pdfs.hasFile(source, id) }) {
                environment.toast(RootToasts.NO_FILE)
                return@startOnMain
            }
            val file = pdfOrNull(source, id) ?: return@startOnMain
            if (!environment.share(file, title)) environment.toast(RootToasts.NO_SHARE_APP)
        }
    }

    override fun openProtocol(tradeId: String, onOpen: (AppRoute.Pdf) -> Unit) {
        startOnMain {
            if (withContext(services.io) { pdfs.hasFile(PdfSource.Protocol, tradeId) }) {
                onOpen(AppRoute.Pdf(PdfSource.Protocol, tradeId))
            } else {
                environment.toast(RootToasts.NO_PROTOCOL)
            }
        }
    }

    override fun changeDocument(documentId: String) {
        val current = data() ?: return
        environment.choose(RootToasts.CHANGE_TITLE, listOf(RootToasts.CHANGE_TRADE, RootToasts.CHANGE_KIND)) { which ->
            if (which == 0) {
                val trades = current.tradeNames.entries.toList()
                environment.choose(RootToasts.CHANGE_TRADE, trades.map { it.value }) { pick ->
                    write { services.repository.updateDocument(documentId, tradeId = trades[pick].key, kind = null) }
                }
            } else {
                // The chip texts carry a count ("Angebote 7"); the dialog shows only the label.
                val kinds = current.documents.filters.mapNotNull { filter -> filter.kind?.let { it to filter.text.substringBeforeLast(' ') } }
                environment.choose(RootToasts.CHANGE_KIND, kinds.map { it.second }) { pick ->
                    write { services.repository.updateDocument(documentId, tradeId = null, kind = kinds[pick].first.key) }
                }
            }
        }
    }

    override fun setSmokeReminder(route: AppRoute, on: Boolean, title: String, text: String) {
        val step = StepKeys.of(route) ?: return
        val tradeId = tradeIdOf(route) ?: return
        val values = JsonObject(mapOf("reminder" to JsonPrimitive(on)))
        services.appScope.launch {
            val result = store { services.repository.recordStep(StepCapture(step, tradeId, null, values)) }
            if (result !is CaptureResult.Ok) return@launch
            // F1: a year after today, 09:00 in Berlin.
            val at = if (on) {
                services.repository.now().plusYears(1).atTime(REMINDER_HOUR, 0).atZone(BERLIN).toInstant().toEpochMilli()
            } else {
                null
            }
            withContext(Dispatchers.Main) { environment.scheduleSmokeReminder(at, title, text) }
        }
    }

    override fun enterReading(route: AppRoute, day: Int, stored: Map<Int, Int>) {
        val step = StepKeys.of(route) ?: return
        val tradeId = tradeIdOf(route) ?: return
        environment.prompt(RootToasts.readingTitle(day), RootToasts.READING_HINT, numeric = true) { text ->
            val celsius = text.toIntOrNull() ?: return@prompt
            val days = (stored + (day to celsius)).toSortedMap()
            val values = JsonObject(mapOf("days" to JsonObject(days.map { (d, c) -> d.toString() to JsonPrimitive(c) }.toMap())))
            write { services.repository.recordStep(StepCapture(step, tradeId, null, values)) }
        }
    }

    override fun forgotPassword() {
        environment.prompt(RootToasts.RECOVERY_TITLE, RootToasts.RECOVERY_HINT, numeric = false) { email ->
            if (email.isBlank()) return@prompt
            val url = services.config.resetUrl
            if (url.isBlank()) {
                environment.toast(RootToasts.NOT_CONFIGURED)
                return@prompt
            }
            services.appScope.launch {
                try {
                    services.auth.createRecovery(email, url)
                    environment.toast(RootToasts.RECOVERY_SENT)
                } catch (e: CancellationException) {
                    throw e
                } catch (e: Exception) {
                    Log.w(TAG, "Recovery failed", e)
                    environment.toast(FailureTexts.of(e) ?: RootToasts.RECOVERY_FAILED)
                }
            }
        }
    }

    override fun logInWithGoogle(onSuccess: () -> Unit) {
        val activity = environment.activity() ?: return
        val work = inBackground(LOGIN) {
            val result = services.auth.logInWithGoogle(activity)
            if (result is LoginResult.Success) afterLogin(result.userId)
            result
        } ?: return
        startOnMain {
            when (val result = work.await()) {
                is LoginResult.Success -> onSuccess()
                is LoginResult.Refused -> environment.toast(RootToasts.of(result.reason))
            }
        }
    }

    /** M10 N4: stored on the device at once (the screens reload); the account name and phone follow when online. */
    override fun saveProfile(firstName: String, lastName: String, phone: String, onDone: () -> Unit) {
        val name = listOf(firstName.trim(), lastName.trim()).filter { it.isNotEmpty() }.joinToString(" ")
        if (name.isEmpty()) {
            environment.toast(RootToasts.NAME_MISSING)
            return
        }
        val work = inBackground(PROFILE) {
            try {
                services.repository.saveProfile(name, phone.trim())
            } catch (e: CancellationException) {
                throw e
            } catch (e: RepositoryException) {
                Log.w(TAG, "Profile could not be stored", e)
                return@inBackground false
            }
            services.appScope.launch { guarded("updateProfile") { services.auth.updateProfile(name, phone.trim()) } }
            true
        } ?: return
        startOnMain {
            if (work.await()) {
                environment.toast(RootToasts.PROFILE_SAVED)
                onDone()
            } else {
                environment.toast(RootToasts.STORAGE_FAILED)
            }
        }
    }

    /**
     * M10 N9: only bauherr and architekt write trades (the `lead` table); a known other role is told so, an unknown one
     * (no backend) goes ahead and the server decides. The system dialog asks first.
     */
    override fun deleteTrade(tradeId: String, tradeName: String, onDeleted: () -> Unit) {
        val role = services.auth.cachedRole
        if (role != null && role !in LEAD_ROLES) {
            environment.toast(RootToasts.TRADE_DELETE_FORBIDDEN)
            return
        }
        services.appScope.launch {
            val phase = try {
                services.repository.isPhaseTrade(tradeId)
            } catch (e: CancellationException) {
                throw e
            } catch (e: RepositoryException) {
                Log.w(TAG, "Phase could not be read", e)
                true
            }
            withContext(Dispatchers.Main) {
                if (phase) {
                    environment.toast(RootToasts.TRADE_DELETE_PHASE)
                    return@withContext
                }
                environment.ask(RootToasts.TRADE_DELETE_TITLE, RootToasts.tradeDeleteMessage(tradeName), RootToasts.TRADE_DELETE_CONFIRM) {
                    val work = writeAsync { services.repository.deleteTrade(tradeId) }
                    startOnMain { if (work.await() is CaptureResult.Ok) onDeleted() }
                }
            }
        }
    }

    override fun loadTradeSuggestions(onReady: (List<String>) -> Unit) {
        services.appScope.launch {
            val list = try {
                services.repository.tradeSuggestions()
            } catch (e: CancellationException) {
                throw e
            } catch (e: RepositoryException) {
                Log.w(TAG, "Suggestions could not be read", e)
                de.baupilot.screens.ScreenCopy.TradeNew.EXTRA
            }
            withContext(Dispatchers.Main) { onReady(list) }
        }
    }

    /** docs/gewerke-verwalten.md (GV-A3): lead roles only, like „Gewerk löschen“; an empty name or a bad date is told. */
    override fun addTrade(name: String, after: String?, start: String, end: String, onDone: () -> Unit) {
        val role = services.auth.cachedRole
        if (role != null && role !in LEAD_ROLES) {
            environment.toast(RootToasts.TRADE_ADD_FORBIDDEN)
            return
        }
        if (name.isBlank()) {
            environment.toast(RootToasts.NAME_MISSING)
            return
        }
        val (from, to) = listOf(start, end).map { text -> if (text.isBlank()) "" else isoDate(text.trim()) }
        if (from == null || to == null) {
            environment.toast(RootToasts.DATES_INVALID)
            return
        }
        val work = services.appScope.async {
            val restoring = try {
                services.repository.deletedTrades().any { it.second.trim().equals(name.trim(), ignoreCase = true) }
            } catch (e: RepositoryException) {
                false
            }
            store { services.repository.addTrade(name, after, from.ifEmpty { null }, to.ifEmpty { null }) } to restoring
        }
        startOnMain {
            val (result, restoring) = work.await()
            if (result is CaptureResult.Ok) {
                environment.toast(if (restoring) RootToasts.TRADE_RESTORED else RootToasts.TRADE_ADDED)
                onDone()
            }
        }
    }

    override fun addFirm(name: String, email: String, phone: String, onDone: () -> Unit) {
        if (name.isBlank()) {
            environment.toast(RootToasts.NAME_MISSING)
            return
        }
        if (email.isNotBlank() && !EMAIL.matches(email.trim())) {
            environment.toast(RootToasts.EMAIL_INVALID)
            return
        }
        val work = writeAsync { services.repository.addFirm(name.trim(), email.trim(), phone.trim()) }
        startOnMain {
            if (work.await() is CaptureResult.Ok) {
                environment.toast(RootToasts.FIRM_SAVED)
                onDone()
            }
        }
    }

    override fun loadTradeDates(tradeId: String, onReady: (dates: List<String>, switches: List<Boolean>) -> Unit) {
        services.appScope.launch {
            val stored = try {
                services.repository.tradeDates(tradeId)
            } catch (e: CancellationException) {
                throw e
            } catch (e: RepositoryException) {
                null
            }
            val dates = listOf(stored?.start, stored?.end, stored?.acceptance).map { iso -> iso?.let(::germanDate).orEmpty() }
            withContext(Dispatchers.Main) {
                onReady(dates, listOf(stored?.showInSchedule ?: true, stored?.remind ?: true))
            }
        }
    }

    /** M10 N9: „dd.MM.yyyy“ fields (empty clears) to ISO dates on the trade (S1-D7). */
    override fun saveTradeDates(tradeId: String, dates: List<String>, schedule: Boolean, remind: Boolean, onDone: (AppRoute.TradeReplan?) -> Unit) {
        val iso = dates.map { text -> if (text.isBlank()) "" else isoDate(text.trim()) }
        if (iso.any { it == null }) {
            environment.toast(RootToasts.DATES_INVALID)
            return
        }
        val (start, end, acceptance) = iso.map { it?.ifEmpty { null } }
        val work = services.appScope.async {
            val plan = services.repository.saveTradeDates(tradeId, de.baupilot.data.local.TradeDates(start, end, acceptance, schedule, remind))
            store { plan.result }
            plan
        }
        startOnMain {
            val plan = work.await()
            if (plan.result is CaptureResult.Ok) {
                environment.toast(RootToasts.DATES_SAVED)
                onDone(plan.replan(tradeId))
            }
        }
    }

    /** docs/gewerk-erledigt.md: lead roles only, like „Gewerk löschen“; the demo project stays as it is. */
    override fun markTradeDone(tradeId: String, onDone: (AppRoute.TradeReplan?) -> Unit) {
        if (!mayPlan()) return
        val work = services.appScope.async {
            val plan = try {
                if (services.repository.isDemoProject()) return@async null
                services.repository.markTradeDone(tradeId)
            } catch (e: RepositoryException) {
                Log.w(TAG, "Trade could not be marked done", e)
                de.baupilot.data.local.PlanResult(CaptureResult.Refused(de.baupilot.capture.CaptureRefusal.StorageFailed))
            }
            store { plan.result }
            plan
        }
        startOnMain {
            val plan = work.await() ?: return@startOnMain
            if (plan.result !is CaptureResult.Ok) return@startOnMain
            val replan = plan.replan(tradeId)
            if (replan == null) environment.toast(RootToasts.TRADE_DONE)
            onDone(replan)
        }
    }

    override fun reopenTrade(tradeId: String, onDone: () -> Unit) {
        if (!mayPlan()) return
        val work = writeAsync { services.repository.reopenTrade(tradeId) }
        startOnMain { if (work.await() is CaptureResult.Ok) onDone() }
    }

    override fun shiftFollowing(tradeId: String, days: Int, onDone: () -> Unit) {
        if (!mayPlan()) return
        val work = writeAsync { services.repository.shiftFollowingTrades(tradeId, days) }
        startOnMain {
            if (work.await() is CaptureResult.Ok) {
                environment.toast(RootToasts.PLAN_SHIFTED)
                onDone()
            }
        }
    }

    /** Only bauherr and architekt write trades; an unknown role (no backend) goes ahead and the server decides. */
    private fun mayPlan(): Boolean {
        val role = services.auth.cachedRole
        if (role != null && role !in LEAD_ROLES) {
            environment.toast(RootToasts.TRADE_EDIT_FORBIDDEN)
            return false
        }
        return true
    }

    // ---- docs/kosten-endpreis.md ----

    override val showsCosts: Boolean get() = services.auth.cachedRole.let { it == null || it in LEAD_ROLES }

    /** Only bauherr and architekt write costs; an unknown role (no backend) goes ahead and the server decides. */
    private fun mayEditCosts(): Boolean {
        if (showsCosts) return true
        environment.toast(RootToasts.COSTS_FORBIDDEN)
        return false
    }

    override fun setFinalPrice(tradeId: String, text: String, onDone: () -> Unit) {
        if (!mayEditCosts()) return
        val cents = de.baupilot.data.CostModel.parseInput(text) ?: return environment.toast(RootToasts.AMOUNT_INVALID)
        val work = writeAsync { services.repository.setFinalPrice(tradeId, cents) }
        startOnMain {
            if (work.await() is CaptureResult.Ok) {
                environment.toast(RootToasts.FINAL_PRICE_SAVED)
                onDone()
            }
        }
    }

    override fun saveExpense(
        id: String?, title: String, vendor: String, amount: String, date: String, tradeId: String?,
        receipt: File?, unlinkReceipt: Boolean, onDone: () -> Unit,
    ) {
        if (!mayEditCosts()) return
        if (title.isBlank()) return environment.toast(RootToasts.EXPENSE_TITLE_MISSING)
        val cents = de.baupilot.data.CostModel.parseInput(amount) ?: return environment.toast(RootToasts.AMOUNT_INVALID)
        val iso = de.baupilot.data.CostModel.isoDate(date) ?: return environment.toast(RootToasts.EXPENSE_DATE_INVALID)
        // SC-D1: „Beleg entfernen“ only unlinks (`documentId` ""); the document stays under Dokumente.
        val expense = de.baupilot.data.ExpenseRecord(
            id.orEmpty(), title.trim(), vendor.trim().ifEmpty { null }, cents, iso, tradeId,
            documentId = if (unlinkReceipt && receipt == null) "" else null,
        )
        val source = receipt?.let { file ->
            object : ImportSource {
                override val displayName: String? = null
                override fun open(): java.io.InputStream = file.inputStream()
            }
        }
        val work = writeAsync { services.repository.saveExpense(expense, services.auth.cachedUserId, source) }
        startOnMain {
            val result = work.await()
            // The draft is filed now: it goes from the draft folder.
            if (result is CaptureResult.Ok && receipt != null && session.receiptDraft == receipt.path) discardReceipt()
            if (result is CaptureResult.Ok) {
                environment.toast(RootToasts.EXPENSE_SAVED)
                onDone()
            }
        }
    }

    /** UX-8: asks first („Ausgabe löschen?“ / „Löschen“ / „Abbrechen“). */
    override fun deleteExpense(id: String, onDone: () -> Unit) {
        if (!mayEditCosts()) return
        environment.ask(RootToasts.EXPENSE_DELETE_TITLE, "", RootToasts.TRADE_DELETE_CONFIRM) { deleteExpenseNow(id, onDone) }
    }

    private fun deleteExpenseNow(id: String, onDone: () -> Unit) {
        val work = writeAsync { services.repository.deleteExpense(id) }
        startOnMain {
            if (work.await() is CaptureResult.Ok) {
                environment.toast(RootToasts.EXPENSE_DELETED)
                onDone()
            }
        }
    }

    override fun saveFunding(id: String?, draft: de.baupilot.screens.costs.FundingDraft, onDone: () -> Unit) {
        if (!mayEditCosts()) return
        if (draft.title.isBlank()) return environment.toast(RootToasts.SOURCE_TITLE_MISSING)
        val model = de.baupilot.data.CostModel
        val amount = model.parseInput(draft.amount) ?: return environment.toast(RootToasts.AMOUNT_INVALID)
        // Loan fields are optional and only kept for loans (FI spec).
        val drawn = if (!draft.isLoan || draft.drawn.isBlank()) null else model.parseNonNegative(draft.drawn) ?: return environment.toast(RootToasts.AMOUNT_INVALID)
        val interest = if (!draft.isLoan || draft.interest.isBlank()) null else model.parsePercent(draft.interest) ?: return environment.toast(RootToasts.INTEREST_INVALID)
        val freeUntil = if (!draft.isLoan || draft.freeUntil.isBlank()) null else model.isoDate(draft.freeUntil) ?: return environment.toast(RootToasts.EXPENSE_DATE_INVALID)
        val source = de.baupilot.data.FundingRecord(id.orEmpty(), draft.kind, draft.title.trim(), amount, draft.committed, interest, drawn, freeUntil)
        val work = writeAsync { services.repository.saveFunding(source, userId = services.auth.cachedUserId) }
        startOnMain {
            if (work.await() is CaptureResult.Ok) {
                environment.toast(RootToasts.SOURCE_SAVED)
                onDone()
            }
        }
    }

    override fun deleteFunding(id: String, onDone: () -> Unit) {
        if (!mayEditCosts()) return
        val work = writeAsync { services.repository.saveFunding(null, delete = id, userId = services.auth.cachedUserId) }
        startOnMain {
            if (work.await() is CaptureResult.Ok) {
                environment.toast(RootToasts.SOURCE_DELETED)
                onDone()
            }
        }
    }

    override fun savePayment(tradeId: String, id: String?, draft: de.baupilot.screens.costs.PaymentDraft, onDone: () -> Unit) {
        if (!mayEditCosts()) return
        if (draft.title.isBlank()) return environment.toast(RootToasts.PAYMENT_TITLE_MISSING)
        val percent = if (draft.fixed) null else de.baupilot.data.CostModel.parsePercent(draft.value) ?: return environment.toast(RootToasts.PERCENT_INVALID)
        val amount = if (!draft.fixed) null else de.baupilot.data.CostModel.parseInput(draft.value) ?: return environment.toast(RootToasts.AMOUNT_INVALID)
        val paidAt = if (!draft.paid) null else de.baupilot.data.CostModel.isoDate(draft.paidAt) ?: return environment.toast(RootToasts.EXPENSE_DATE_INVALID)
        // FE-4: optional „Fällig am“ as ISO; empty clears it.
        val dueDate = draft.dueDate.takeIf { it.isNotBlank() }?.let { de.baupilot.data.CostModel.isoDate(it) ?: return environment.toast(RootToasts.EXPENSE_DATE_INVALID) }
        val payment = de.baupilot.data.PaymentRecord(id.orEmpty(), tradeId, draft.title.trim(), percent, amount, paidAt, dueDate = dueDate)
        val work = writeAsync { services.repository.savePayment(payment, services.auth.cachedUserId) }
        startOnMain {
            if (work.await() is CaptureResult.Ok) {
                environment.toast(RootToasts.PAYMENT_SAVED)
                onDone()
            }
        }
    }

    /** UX-8: asks first („Abschlag löschen?“ / „Löschen“ / „Abbrechen“). */
    override fun deletePayment(id: String, onDone: () -> Unit) {
        if (!mayEditCosts()) return
        environment.ask(RootToasts.PAYMENT_DELETE_TITLE, "", RootToasts.TRADE_DELETE_CONFIRM) { deletePaymentNow(id, onDone) }
    }

    private fun deletePaymentNow(id: String, onDone: () -> Unit) {
        val work = writeAsync { services.repository.deletePayment(id) }
        startOnMain {
            if (work.await() is CaptureResult.Ok) {
                environment.toast(RootToasts.PAYMENT_DELETED)
                onDone()
            }
        }
    }

    override fun readInvoice(documentId: String): DocumentSuggestion? = suggestions[documentId]

    override fun saveInvoice(save: de.baupilot.data.InvoiceSave, onDone: () -> Unit) {
        if (!mayEditCosts()) return
        val paidAt = if (save.paid != true) null else de.baupilot.data.CostModel.isoDate(save.paidAt.orEmpty()) ?: return environment.toast(RootToasts.EXPENSE_DATE_INVALID)
        val work = writeAsync { services.repository.saveInvoice(save.copy(paidAt = paidAt), services.auth.cachedUserId) }
        startOnMain {
            if (work.await() is CaptureResult.Ok) {
                environment.toast(
                    when (save.paid) {
                        true -> RootToasts.PAID_SAVED
                        false -> RootToasts.MARKED_OPEN
                        null -> RootToasts.INVOICE_SAVED
                    },
                )
                onDone()
            }
        }
    }

    override fun saveSelfPerformed(tradeId: String, self: Boolean, estimate: String, onDone: () -> Unit) {
        if (!mayEditCosts()) return
        // The estimate is optional; an entered one must be an amount.
        val cents = if (!self || estimate.isBlank()) null else de.baupilot.data.CostModel.parseInput(estimate) ?: return environment.toast(RootToasts.AMOUNT_INVALID)
        val work = writeAsync { services.repository.setSelfPerformed(tradeId, self, cents) }
        startOnMain {
            if (work.await() is CaptureResult.Ok) {
                environment.toast(if (self) RootToasts.SELF_SAVED else RootToasts.SELF_REMOVED)
                onDone()
            }
        }
    }

    /** docs/haus-fragen.md: after „Bauvorhaben anlegen“, by its creator (a Bauherr); a failed write is told and stays. */
    override fun applyHouseAnswers(answers: HouseAnswers, onDone: (String?) -> Unit, onFailed: () -> Unit) {
        // The card and the Profil row show only for lead roles; this is the net (UX-33 failure text).
        if (!mayPlan) return onFailed()
        val work = writeAsync { services.repository.applyHousePlan(answers) }
        startOnMain {
            val result = work.await()
            if (result is CaptureResult.Ok) onDone(result.id.takeIf { it.isNotEmpty() }) else onFailed()
        }
    }

    /** OB-35a: the device remembers it per project (no schema field). */
    override fun dismissHouseQuestions() {
        write {
            services.repository.dismissHouseQuestions()
            CaptureResult.Ok("")
        }
    }

    /** ES-3: the device remembers it per project (no schema field). */
    override fun hideFirstSteps() {
        write {
            services.repository.hideFirstSteps()
            CaptureResult.Ok("")
        }
    }

    override val knownRole: ProjectRole? get() = ProjectRole.of(services.auth.cachedRole)

    override fun mayInvite(members: List<de.baupilot.backend.ProjectMember>): Boolean =
        services.auth.cachedRole == null || members.firstOrNull { it.userId == services.auth.cachedUserId }?.owner != false

    /** OB-35: lead roles only, like „Als optional markieren“. */
    override val mayPlan: Boolean get() = services.auth.cachedRole.let { it == null || it in LEAD_ROLES }

    /** docs/haus-fragen.md (HF-A9): lead roles only, like „Gewerk löschen“. */
    override fun setTradeOptional(tradeId: String, optional: Boolean, onDone: () -> Unit) {
        val role = services.auth.cachedRole
        if (role != null && role !in LEAD_ROLES) {
            environment.toast(RootToasts.OPTIONAL_FORBIDDEN)
            return
        }
        val work = writeAsync { services.repository.setTradeOptional(tradeId, optional) }
        startOnMain {
            if (work.await() is CaptureResult.Ok) {
                environment.toast(if (optional) RootToasts.OPTIONAL_ON else RootToasts.OPTIONAL_OFF)
                onDone()
            }
        }
    }

    private fun de.baupilot.data.local.PlanResult.replan(tradeId: String): AppRoute.TradeReplan? =
        end?.takeIf { days != 0 }?.let { AppRoute.TradeReplan(tradeId, days, it) }

    override fun addFirmWith(name: String, email: String, phone: String, contact: String, trade: String, onDone: () -> Unit) {
        if (name.isBlank()) {
            environment.toast(RootToasts.NAME_MISSING)
            return
        }
        if (email.isNotBlank() && !EMAIL.matches(email.trim())) {
            environment.toast(RootToasts.EMAIL_INVALID)
            return
        }
        val work = writeAsync {
            val tradeId = services.repository.trades().firstOrNull { it.name == trade }?.id
            services.repository.addFirm(name.trim(), email.trim(), phone.trim(), contact.trim(), tradeId)
        }
        startOnMain {
            if (work.await() is CaptureResult.Ok) {
                environment.toast(RootToasts.FIRM_SAVED)
                onDone()
            }
        }
    }

    override fun saveProvider(name: String, email: String, phone: String, contact: String, onDone: () -> Unit) {
        if (name.isBlank()) {
            environment.toast(RootToasts.NAME_MISSING)
            return
        }
        if (email.isNotBlank() && !EMAIL.matches(email.trim())) {
            environment.toast(RootToasts.EMAIL_INVALID)
            return
        }
        val work = writeAsync { services.repository.saveProvider(name.trim(), contact.trim(), email.trim(), phone.trim()) }
        startOnMain {
            if (work.await() is CaptureResult.Ok) {
                environment.toast(RootToasts.FIRM_SAVED)
                onDone()
            }
        }
    }

    override fun loadTemplates(onReady: (List<Pair<String, String>>) -> Unit) {
        services.appScope.launch {
            val own = try {
                services.repository.templates().map { it.title to it.text }
            } catch (e: CancellationException) {
                throw e
            } catch (e: RepositoryException) {
                emptyList()
            }
            withContext(Dispatchers.Main) { onReady(own) }
        }
    }

    override fun loadTemplatesFor(tradeId: String, onReady: (List<Pair<String, String>>) -> Unit) {
        services.appScope.launch {
            val own = try {
                services.repository.templates()
            } catch (e: CancellationException) {
                throw e
            } catch (e: RepositoryException) {
                emptyList()
            }
            val choices = TemplateOrder.of(own, tradeId, data()?.tradeNames?.get(tradeId) ?: tradeId)
            withContext(Dispatchers.Main) { onReady(choices) }
        }
    }

    override fun addTemplate(onAdded: () -> Unit) {
        environment.prompt(RootToasts.TEMPLATE_TITLE, RootToasts.TEMPLATE_NAME, numeric = false) { title ->
            if (title.isBlank()) return@prompt
            environment.prompt(RootToasts.TEMPLATE_TITLE, RootToasts.TEMPLATE_TEXT, numeric = false) { text ->
                if (text.isBlank()) return@prompt
                val work = writeAsync { services.repository.addTemplate(title.trim().take(128), text.trim().take(1000)) }
                startOnMain {
                    if (work.await() is CaptureResult.Ok) {
                        environment.toast(RootToasts.TEMPLATE_SAVED)
                        onAdded()
                    }
                }
            }
        }
    }

    /**
     * M10 „Konto löschen“ (S1-D11): the server deletes the account (and the projects the user manages alone); then the
     * device is signed out and wiped like a sign-out. Offline nothing happens but a hint.
     */
    override fun deleteAccount(onDeleted: () -> Unit) {
        environment.ask(RootToasts.ACCOUNT_DELETE_TITLE, AppText.get(R.string.einstellungen_konto_note), RootToasts.ACCOUNT_DELETE_CONFIRM) {
            val work = inBackground(ACCOUNT) {
                try {
                    services.projects.deleteAccount()
                    null
                } catch (e: CancellationException) {
                    throw e
                } catch (e: Exception) {
                    Log.w(TAG, "Account deletion failed", e)
                    FailureTexts.of(e) ?: RootToasts.ACCOUNT_DELETE_FAILED
                }
            } ?: return@ask
            startOnMain {
                val refusal = work.await()
                if (refusal == null) finishSignOut(onDeleted) else environment.toast(refusal)
            }
        }
    }

    override fun changePhoto() {
        if (session.pending != null || session.resolving) return
        launchPending(PendingCapture.Avatar) { environment.launchDocument(arrayOf("image/jpeg", "image/png")) }
    }

    /**
     * M10 „Foto ändern“ (S1-D10): only JPEG or PNG up to 5 MB (checked by content); kept on the device first, so the
     * profile shows it at once, then uploaded under the user id. A failed upload keeps the local photo with a hint.
     */
    internal fun storeAvatar(source: ImportSource) {
        val work = inBackground(PHOTO) {
            withContext(services.io) {
                val bytes = source.open().use { readAtMost(it, AVATAR_MAX_BYTES + 1) }
                val mime = avatarMime(bytes) ?: return@withContext null
                if (bytes.size > AVATAR_MAX_BYTES) return@withContext null
                services.files.avatarFile().writeBytes(bytes)
                services.repository.bumpAvatar()
                try {
                    services.projects.uploadAvatar(services.files.avatarFile(), mime)
                    true
                } catch (e: CancellationException) {
                    throw e
                } catch (e: Exception) {
                    Log.w(TAG, "Avatar upload failed", e)
                    false
                }
            }
        } ?: return
        startOnMain {
            val text = when (work.await()) {
                null -> RootToasts.PHOTO_INVALID
                true -> RootToasts.PHOTO_SAVED
                false -> RootToasts.PHOTO_UPLOAD_FAILED
            }
            environment.toast(text)
        }
    }

    /** M10 „ZIP erstellen und teilen“ (M10A-D41): the ZIP of the active project goes to the share sheet. */
    override fun exportProject() {
        val work = inBackground(EXPORT) {
            withContext(services.io) {
                val (projectId, tables) = services.repository.exportTables()
                val out = services.files.newExportFile("baupilot-$projectId.zip")
                ProjectExport.write(out, tables, services.files.projectDir(projectId))
                out
            }
        } ?: return
        startOnMain {
            val file = try {
                work.await()
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                Log.w(TAG, "Export failed", e)
                environment.toast(RootToasts.EXPORT_FAILED)
                return@startOnMain
            }
            if (!environment.share(file, AppText.get(R.string.einstellungen_export), "application/zip")) environment.toast(RootToasts.NO_SHARE_APP)
        }
    }

    override fun chooseAppearance() {
        environment.choose(ScreenCopy.Profil.DESIGN, ScreenCopy.Profil.APPEARANCES.map { it.first }) { index ->
            val value = ScreenCopy.Profil.APPEARANCES.getOrNull(index)?.second ?: return@choose
            services.appScope.launch { guarded("setAppearance") { services.repository.setAppearance(value) } }
        }
    }

    /** M10 A-P2: Appwrite checks the current password; nothing is stored or logged. */
    override fun changePassword() {
        environment.promptPassword(RootToasts.PASSWORD_TITLE, RootToasts.PASSWORD_CURRENT) { current ->
            if (current.isEmpty()) return@promptPassword
            environment.promptPassword(RootToasts.PASSWORD_TITLE, RootToasts.PASSWORD_NEW) { next ->
                if (next.length < MIN_PASSWORD) {
                    environment.toast(RootToasts.PASSWORD_TOO_SHORT)
                    return@promptPassword
                }
                val work = inBackground(PASSWORD) {
                    try {
                        services.auth.updatePassword(next, current)
                        RootToasts.PASSWORD_CHANGED
                    } catch (e: CancellationException) {
                        throw e
                    } catch (e: Exception) {
                        Log.w(TAG, "Password change failed")
                        // A 401 here is a wrong current password, not an expired session: only network and server.
                        FailureTexts.of(e)?.takeIf { it == FailureTexts.OFFLINE || it == FailureTexts.SERVER } ?: RootToasts.PASSWORD_FAILED
                    }
                } ?: return@promptPassword
                startOnMain { environment.toast(work.await()) }
            }
        }
    }

    override fun loadResolved(onReady: (rows: List<ResolvedRow>, total: Int) -> Unit) {
        services.appScope.launch {
            val (rows, total) = try {
                val live = services.repository.resolvedDefectEntries().map { entry ->
                    val day = entry.resolvedAt?.let { LocalDate.ofInstant(it, BERLIN) }
                    ResolvedRow(
                        entry.title, entry.meta, day?.let { AppText.get(R.string.root_resolved_day, RESOLVED_DAY.format(it)) }.orEmpty(),
                        entry.hasPhoto, entry.photo, entry.tradeId,
                    )
                }
                live to (services.repository.resolvedDefects().count.toIntOrNull() ?: live.size)
            } catch (e: CancellationException) {
                throw e
            } catch (e: RepositoryException) {
                Log.w(TAG, "Resolved defects could not be read", e)
                emptyList<ResolvedRow>() to 0
            }
            withContext(Dispatchers.Main) { onReady(rows, total) }
        }
    }

    /**
     * docs/ux-review-3.md UX3-2: what the report is made of: the defects resolved in the app and, in the demo, the
     * prototype's earlier rows that screen 44 shows for the fixture's `resolvedDefects.count` (same rows, same number).
     */
    private suspend fun reportEntries(): List<de.baupilot.protocol.ResolvedEntry> {
        val live = services.repository.resolvedDefectEntries()
        val total = services.repository.resolvedDefects().count.toIntOrNull() ?: live.size
        return live + DEMO_RESOLVED.take((total - live.size).coerceAtLeast(0)).map { (title, meta, trade, day) ->
            de.baupilot.protocol.ResolvedEntry(trade, AppText.get(title), AppText.get(meta), null, day.atTime(12, 0).atZone(BERLIN).toInstant())
        }
    }

    private suspend fun reportEntriesOrEmpty(): List<de.baupilot.protocol.ResolvedEntry> = try {
        reportEntries()
    } catch (e: CancellationException) {
        throw e
    } catch (e: RepositoryException) {
        Log.w(TAG, "Resolved defects could not be read", e)
        emptyList()
    }

    override fun loadReportTrades(onReady: (List<String>) -> Unit) {
        val order = data()?.tradeOrder.orEmpty()
        services.appScope.launch {
            val trades = de.baupilot.protocol.ResolvedReport.trades(reportEntriesOrEmpty(), order)
            withContext(Dispatchers.Main) { onReady(trades) }
        }
    }

    override fun openResolvedReport(tradeId: String?, onOpen: (AppRoute.Pdf) -> Unit) {
        val current = data() ?: return
        startOnMain {
            val trades = withContext(services.io) { de.baupilot.protocol.ResolvedReport.trades(reportEntriesOrEmpty(), current.tradeOrder) }
            when {
                tradeId != null -> if (tradeId in trades) onOpen(AppRoute.Pdf(PdfSource.Report, tradeId))
                trades.size == 1 -> onOpen(AppRoute.Pdf(PdfSource.Report, trades.single()))
                trades.size > 1 -> environment.choose(AppText.get(R.string.root_report_choose), trades.map { current.tradeNames[it] ?: it }) { pick ->
                    onOpen(AppRoute.Pdf(PdfSource.Report, trades[pick]))
                }
            }
        }
    }

    /** UX3-2: writes the report of [tradeId] from the current data; null when it cannot be made. */
    private suspend fun reportFile(tradeId: String): File? = withContext(services.io) {
        try {
            val tradeName = data()?.tradeNames?.get(tradeId) ?: tradeId
            val report = de.baupilot.protocol.ResolvedReport.build(
                reportEntries(), tradeId, tradeName, services.repository.project().address, services.clock.instant(),
            )
            val bytes = de.baupilot.protocol.ResolvedReportPdf.render(report, services.protocols.thumbnail)
            services.files.newReportFile("Behobene-Maengel-$tradeId.pdf").also { it.writeBytes(bytes) }
        } catch (e: CancellationException) {
            throw e
        } catch (e: RepositoryException) {
            Log.w(TAG, "Report could not be made", e)
            null
        } catch (e: IOException) {
            Log.w(TAG, "Report could not be written", e)
            null
        }
    }

    override fun loadProjects(onReady: (List<ProjectSummary>) -> Unit) {
        services.appScope.launch {
            val list = try {
                services.repository.projects(services.auth.cachedUserId)
            } catch (e: CancellationException) {
                throw e
            } catch (e: RepositoryException) {
                Log.w(TAG, "Projects could not be read", e)
                emptyList()
            }
            withContext(Dispatchers.Main) { onReady(list) }
        }
    }

    override fun switchProject(projectId: String, onDone: () -> Unit) {
        val work = inBackground(PROJECT) { guarded("switchProject") { services.repository.setActiveProject(projectId) } } ?: return
        startOnMain {
            work.await()
            onDone()
        }
    }

    /**
     * S1: the server first (team and project row, only bauherr), then the device: a project that exists only here could
     * never sync. Offline the creation is refused with a Toast.
     */
    override fun createProject(project: NewProject, onDone: () -> Unit) {
        if (project.name.isBlank()) {
            environment.toast(RootToasts.NAME_MISSING)
            return
        }
        val projectId = "p" + UUID.randomUUID().toString().replace("-", "").take(PROJECT_ID_HEX)
        val work = inBackground(PROJECT) {
            try {
                services.projects.create(projectId, project.name.trim())
                services.repository.createProject(
                    projectId, project, services.auth.cachedUserId, ProjectRole.Bauherr.id, services.auth.account(),
                )
                // docs/ux-review-2-erster-start.md ES-3: „Erste Schritte“ for a project created on this device.
                services.repository.openFirstSteps(projectId)
                services.sync.requestSync()
                null
            } catch (e: CancellationException) {
                throw e
            } catch (e: RemoteException) {
                Log.w(TAG, "Project creation failed", e)
                // FB-18d: the role refusal keeps its precise text; network and server failures say what happened.
                if (e.kind == RemoteErrorKind.Forbidden) RootToasts.CREATE_FORBIDDEN else FailureTexts.of(e) ?: RootToasts.CREATE_FAILED
            } catch (e: RepositoryException) {
                Log.w(TAG, "Project creation failed locally", e)
                RootToasts.STORAGE_FAILED
            }
        } ?: return
        startOnMain {
            val refusal = work.await()
            if (refusal == null) onDone() else environment.toast(refusal)
        }
    }

    override fun loadMembers(onReady: (List<ProjectMember>) -> Unit) {
        services.appScope.launch {
            val members = try {
                services.projects.members(services.repository.project().id)
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                Log.w(TAG, "Members could not be loaded", e)
                emptyList()
            }
            withContext(Dispatchers.Main) { onReady(members) }
        }
    }

    override fun invite(email: String, role: ProjectRole, replacing: String?, onDone: () -> Unit) {
        val address = email.trim()
        if (!EMAIL.matches(address)) {
            environment.toast(RootToasts.EMAIL_INVALID)
            return
        }
        val url = services.config.inviteUrl
        if (url.isBlank()) {
            environment.toast(RootToasts.NOT_CONFIGURED)
            return
        }
        val work = inBackground(INVITE) {
            try {
                val projectId = services.repository.project().id
                // A changed invitation: Appwrite keeps one membership per address, so the old one goes first.
                if (replacing != null) services.projects.cancelInvitation(projectId, replacing)
                services.projects.invite(projectId, address, role, url)
                // ES-2 step 3: open invitations are team memberships, not visible offline.
                try {
                    services.repository.markInvited()
                } catch (e: RepositoryException) {
                    Log.w(TAG, "Invitation flag not stored", e)
                }
                RootToasts.inviteSent(address)
            } catch (e: CancellationException) {
                throw e
            } catch (e: RemoteException) {
                Log.w(TAG, "Invitation failed", e)
                if (e.kind == RemoteErrorKind.Forbidden) RootToasts.INVITE_FORBIDDEN else FailureTexts.of(e) ?: RootToasts.INVITE_FAILED
            } catch (e: RepositoryException) {
                Log.w(TAG, "Invitation failed", e)
                RootToasts.STORAGE_FAILED
            }
        } ?: return
        startOnMain {
            val text = work.await()
            environment.toast(text)
            if (text == RootToasts.inviteSent(address) || replacing != null) onDone()
        }
    }

    override fun manageInvitation(member: ProjectMember, onEdit: () -> Unit, onDone: () -> Unit) {
        val choices = listOf(RootToasts.INVITE_CHANGE, RootToasts.INVITE_RESEND, RootToasts.INVITE_CANCEL)
        environment.choose(member.email, choices) { which ->
            when (which) {
                0 -> onEdit()
                1 -> invite(member.email, member.role ?: ProjectRole.Handwerker, member.membershipId, onDone)
                else -> environment.ask(
                    RootToasts.inviteCancelTitle(member.email), RootToasts.INVITE_CANCEL_MESSAGE, RootToasts.INVITE_CANCEL_CONFIRM,
                ) { cancelInvitation(member.membershipId, onDone) }
            }
        }
    }

    private fun cancelInvitation(membershipId: String, onDone: () -> Unit) {
        val work = inBackground(INVITE) {
            try {
                services.projects.cancelInvitation(services.repository.project().id, membershipId)
                RootToasts.INVITE_CANCELLED
            } catch (e: CancellationException) {
                throw e
            } catch (e: RemoteException) {
                Log.w(TAG, "Withdrawing the invitation failed", e)
                if (e.kind == RemoteErrorKind.Forbidden) RootToasts.INVITE_FORBIDDEN else FailureTexts.of(e) ?: RootToasts.INVITE_CANCEL_FAILED
            } catch (e: RepositoryException) {
                Log.w(TAG, "Withdrawing the invitation failed", e)
                RootToasts.STORAGE_FAILED
            }
        } ?: return
        startOnMain {
            environment.toast(work.await())
            onDone()
        }
    }

    /**
     * S1: accepting signs the app in as the invited user (Appwrite creates the session), so a different signed-in
     * account is refused first. The project arrives with the next sync and becomes the active one.
     */
    override fun acceptInvitation(invitation: Invitation, onJoined: () -> Unit) {
        val current = services.auth.cachedUserId
        if (current != null && current != invitation.userId) {
            environment.toast(RootToasts.INVITE_OTHER_ACCOUNT)
            return
        }
        val work = inBackground(INVITE) {
            try {
                services.projects.accept(invitation)
                val login = services.auth.adoptSession()
                if (login !is LoginResult.Success) return@inBackground RootToasts.ACCEPT_FAILED
                afterLogin(login.userId)
                services.repository.preselectProject(invitation.projectId)
                null
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                Log.w(TAG, "Accepting the invitation failed", e)
                FailureTexts.of(e) ?: RootToasts.ACCEPT_FAILED
            }
        } ?: return
        startOnMain {
            val refusal = work.await()
            if (refusal == null) {
                environment.toast(RootToasts.INVITE_ACCEPTED)
                onJoined()
            } else {
                environment.toast(refusal)
            }
        }
    }

    /** Background work that reads the store first; a storage failure becomes the storage Toast. */
    private fun mailWith(step: String, block: suspend () -> Unit) {
        services.appScope.launch {
            try {
                block()
            } catch (e: CancellationException) {
                throw e
            } catch (e: RepositoryException) {
                Log.w(TAG, "$step failed", e)
                environment.toast(RootToasts.STORAGE_FAILED)
            }
        }
    }

    override fun passStep(route: AppRoute.InspectionStep, values: JsonObject, onPassed: () -> Unit) {
        val stepKey = StepKeys.of(route) ?: return
        val work = writeAsync {
            services.repository.recordStep(StepCapture(stepKey, route.tradeId, StepStatus.OK, values))
        }
        startOnMain { if (work.await() is CaptureResult.Ok) onPassed() }
    }

    override val hasCamera: Boolean get() = environment.hasCamera

    override fun capturePhoto(route: AppRoute, part: String?, fromGallery: Boolean) {
        // FE-7: the photo of a fix is only held (shown in the dialog) until „Als behoben markieren“.
        val resolution = (route as? AppRoute.ResolveDefect)?.defectId
        val owner = if (resolution != null) null else ownerOf(route, part) ?: return
        // Taps while a camera is open or its target is being looked up would overwrite the pending capture (M8).
        if (session.pending != null || session.resolving) return
        session.resolving = true
        startOnMain {
            try {
                val projectId = try {
                    withContext(services.io) { services.repository.project().id }
                } catch (e: RepositoryException) {
                    Log.w(TAG, "No project for the photo", e)
                    environment.toast(RootToasts.STORAGE_FAILED)
                    return@startOnMain
                }
                val photoId = newId("ph_")
                val target = services.files.newPhotoFile(projectId, photoId)
                val pending = if (owner != null) PendingCapture.Photo(photoId, projectId, owner) else PendingCapture.Resolution(photoId, projectId, resolution!!)
                launchPending(pending) {
                    if (fromGallery) environment.launchGallery() else environment.launchCamera(environment.uriFor(target))
                }
            } finally {
                session.resolving = false
            }
        }
    }

    /** FE-6/FE-7: kept in [session], so a held photo outlives a process death. */
    private val resolutionPhotos get() = session.resolutionPhotos

    private fun resolutionFile(photo: Pair<String, String>) = services.files.newPhotoFile(photo.second, photo.first)

    /** A held photo whose file is gone (deleted meanwhile) reads as none. */
    override fun resolutionPhoto(defectId: String): File? = resolutionPhotos[defectId]?.let(::resolutionFile)?.takeIf { it.exists() }

    /** FE-7: „Foto entfernen“ or „Abbrechen“: the held file goes, no row is written. */
    override fun discardResolutionPhoto(defectId: String) {
        resolutionPhotos.remove(defectId)?.let(::resolutionFile)?.delete()
    }

    private fun holdResolution(pending: PendingCapture.Resolution, file: File) {
        resolutionPhotos.put(pending.defectId, pending.photoId to pending.projectId)?.let(::resolutionFile)?.takeIf { it != file }?.delete()
    }

    /** The camera's answer; a cancelled or failed shot leaves no file behind. */
    fun onPhotoResult(success: Boolean) {
        (session.pending as? PendingCapture.Resolution)?.let { pending ->
            session.pending = null
            val file = services.files.newPhotoFile(pending.projectId, pending.photoId)
            if (success) holdResolution(pending, file) else file.delete()
            return
        }
        val pending = session.pending as? PendingCapture.Photo ?: return
        session.pending = null
        val file = services.files.newPhotoFile(pending.projectId, pending.photoId)
        if (!success) {
            file.delete()
            return
        }
        environment.confirm()
        write { services.repository.addPhoto(pending.owner, pending.photoId, file) }
    }

    /** docs/eigene-pruefpunkte.md: the picked image is copied into the photo store, then stored like a camera shot. */
    fun onGalleryResult(uri: Uri?) {
        when (val pending = session.pending) {
            is PendingCapture.Import -> if (pending.source == DocumentSource.Photo) {
                session.pending = null
                if (uri != null) onPhotoPdf(uri) { storeImport(pending, it, ImportLabels.PHOTO) }
                return
            }
            is PendingCapture.Receipt -> if (pending.source == DocumentSource.Photo) {
                session.pending = null
                if (uri != null) onPhotoPdf(uri) { holdReceipt(it) }
                return
            }
            else -> Unit
        }
        (session.pending as? PendingCapture.Resolution)?.let { pending ->
            session.pending = null
            if (uri == null) return
            val file = services.files.newPhotoFile(pending.projectId, pending.photoId)
            services.appScope.launch {
                val copied = withContext(services.io) { environment.copyImage(uri, file) }
                withContext(Dispatchers.Main) {
                    if (copied) holdResolution(pending, file) else {
                        file.delete()
                        environment.toast(RootToasts.PHOTO_UNREADABLE)
                    }
                }
            }
            return
        }
        val pending = session.pending as? PendingCapture.Photo ?: return
        session.pending = null
        if (uri == null) return
        val file = services.files.newPhotoFile(pending.projectId, pending.photoId)
        services.appScope.launch {
            val copied = withContext(services.io) { environment.copyImage(uri, file) }
            if (!copied) {
                file.delete()
                environment.toast(RootToasts.PHOTO_UNREADABLE)
                return@launch
            }
            withContext(Dispatchers.Main) { environment.confirm() }
            store { services.repository.addPhoto(pending.owner, pending.photoId, file) }
        }
    }

    override fun saveOwnPoint(route: AppRoute.OwnPoint, title: String, text: String, status: StepStatus, onSaved: () -> Unit) {
        if (title.isBlank()) return environment.toast(RootToasts.OWN_TITLE_MISSING)
        val stepKey = StepKeys.of(route) ?: return
        val work = writeAsync {
            services.repository.recordStep(StepCapture(stepKey, route.tradeId, status, de.baupilot.app.OwnPoints.values(title, text)))
        }
        startOnMain { if (work.await() is CaptureResult.Ok) onSaved() }
    }

    override fun deleteOwnPoint(route: AppRoute.OwnPoint, onDeleted: () -> Unit) {
        val stepKey = StepKeys.of(route) ?: return
        environment.ask(RootToasts.OWN_DELETE_TITLE, "", RootToasts.OWN_DELETE_CONFIRM) {
            val work = services.appScope.async {
                try {
                    services.repository.deleteOwnPoint(stepKey, onlyDraft = false)
                } catch (e: RepositoryException) {
                    Log.w(TAG, "Deleting the own point failed", e)
                    false
                }
            }
            startOnMain { if (work.await()) onDeleted() else environment.toast(RootToasts.STORAGE_FAILED) }
        }
    }

    override fun saveDefect(draft: DefectFormValues, below: AppRoute?) {
        val model = data()?.defectFormFor(below) ?: return
        val severity = model.severities.getOrNull(draft.severityIndex) ?: return
        val offset = model.deadlineOptions.getOrNull(draft.deadlineIndex)?.offsetDays
            ?: model.deadlineOptions.getOrNull(model.initialDeadline)?.offsetDays
            ?: 0
        val id = session.draftId ?: newId("df_").also { session.draftId = it }
        session.draftSaved = true
        val record = DefectDraft(
            id = id,
            tradeId = draft.tradeId,
            stepKey = below?.let { StepKeys.of(it) },
            elementId = (below as? AppRoute.InspectionStep)?.elementId,
            title = model.finding,
            description = draft.description,
            severity = severity,
            deadline = model.deadlineBase.plusDays(offset.toLong()),
            notifyByEmail = draft.notify,
            responsible = model.responsible,
        )
        write { services.repository.saveDefect(record) }
    }

    /**
     * Keeps the draft defect in step with navigation (I11): a draft id starts when the form opens, the draft's photos
     * are discarded when the form closes without a save, and kept when it closes after one.
     */
    fun onNavigation(before: AppNavigationState, after: AppNavigationState) {
        // docs/eigene-pruefpunkte.md: a new own point left without „In Ordnung“ or „Mangel“ takes its photos with it.
        val left = before.paths.values.flatten().filterIsInstance<AppRoute.OwnPoint>().toSet() -
            after.paths.values.flatten().filterIsInstance<AppRoute.OwnPoint>().toSet()
        for (route in left) {
            val key = StepKeys.of(route) ?: continue
            services.appScope.launch { guarded("discardOwnPoint") { services.repository.deleteOwnPoint(key, onlyDraft = true) } }
        }
        // SC-5: leaving „Ausgabe“ without „Sichern“ drops its receipt draft (not a tab switch: its stack stays).
        if (before.paths.values.flatten().any { it is AppRoute.Expense } && after.paths.values.flatten().none { it is AppRoute.Expense }) {
            discardReceipt()
        }
        val saved = session.draftSaved
        session.draftSaved = false
        when (DefectDraftTracker.onTransition(before, after, saved)) {
            DraftEffect.Start -> session.draftId = newId("df_")
            DraftEffect.Keep -> session.draftId = null
            DraftEffect.Discard -> {
                val id = session.draftId
                session.draftId = null
                if (id != null) {
                    services.appScope.launch { guarded("discardDraft") { services.repository.discardDraft(id) } }
                }
            }
            DraftEffect.None -> Unit
        }
    }

    override fun finishSignOff(inspectionId: String, strokes: SignatureStrokes, craftsman: SignatureStrokes?, onSuccess: () -> Unit) {
        if (strokes.isEmpty) {
            environment.toast(RootToasts.EMPTY_SIGNATURE)
            return
        }
        val current = data() ?: return
        val model = current.signOffs[inspectionId] ?: return
        // The export and the commit must not be cut off by a recreation (an orphan PDF, or a second protocol on retry).
        val work = inBackground(SIGN_OFF) {
            withContext(services.io) {
                val project = services.repository.project()
                val owner = SignOffCapture(inspectionId, project.owner.name, strokes, model.craftsmanName, craftsman)
                val tradeName = current.tradeNames[inspectionId] ?: inspectionId
                val exported = services.protocols.export(model, project, tradeName, owner)
                services.repository.saveSignOff(owner, exported)
            }
        } ?: return
        startOnMain {
            try {
                when (val result = work.await()) {
                    is CaptureResult.Ok -> onSuccess()
                    is CaptureResult.Refused -> environment.toast(RootToasts.of(result.reason))
                }
            } catch (e: CancellationException) {
                throw e
            } catch (e: RepositoryException) {
                Log.w(TAG, "Sign-off failed", e)
                environment.toast(RootToasts.STORAGE_FAILED)
            } catch (e: IOException) {
                Log.w(TAG, "Protocol could not be written", e)
                environment.toast(RootToasts.STORAGE_FAILED)
            } catch (e: Exception) {
                Log.w(TAG, "Sign-off failed unexpectedly", e)
                environment.toast(RootToasts.STORAGE_FAILED)
            }
        }
    }

    /** Not in [session]: after a recreation the import still runs, only the form does not follow by itself. */
    private var onImported: (String) -> Unit = {}

    /** Firm and price read from documents imported in this run, by document id. */
    private val suggestions = mutableMapOf<String, DocumentSuggestion>()

    /** Sources of documents imported in this run that [readDocument] has not read yet. */
    private val unread = mutableMapOf<String, ImportSource>()

    override fun canReadDocument(documentId: String): Boolean = documentId in unread || documentId in suggestions

    override suspend fun readDocument(documentId: String): DocumentSuggestion? {
        suggestions[documentId]?.let { return it }
        val source = unread.remove(documentId) ?: return null
        val suggestion = try {
            withContext(services.io) { OfferTextReader.suggestion(environment.documentText(source)) }
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            Log.w(TAG, "Reading the document failed", e)
            null
        }
        return suggestion?.takeUnless { it.isEmpty }?.also { suggestions[documentId] = it }
    }

    override fun importDocument(tradeId: String?, kind: String?, onStored: (String) -> Unit) =
        importFrom(DocumentSource.File, tradeId, kind, onStored = onStored)

    override val canScan: Boolean get() = environment.canScan

    /** docs/ux-review-2-scannen.md SC-1–SC-3: the pick of screen 74; every source ends as one stored PDF. */
    override fun importFrom(source: DocumentSource, tradeId: String?, kind: String?, title: String?, onStored: (String) -> Unit) {
        if (session.pending != null || session.resolving) return
        onImported = onStored
        launchSource(PendingCapture.Import(tradeId, kind ?: "plan", source, title), source)
    }

    /** SC-4/SC-5: a receipt drafted from [source] into the app's draft folder; nothing is stored or uploaded yet. */
    override fun draftReceipt(source: DocumentSource) {
        if (!mayEditCosts()) return
        if (session.pending != null || session.resolving) return
        launchSource(PendingCapture.Receipt(source), source)
    }

    /** Kept in [session] (a path), so it outlives a process death; a file gone meanwhile reads as none. */
    override val receiptDraft: File? get() = session.receiptDraft?.let(::File)?.takeIf { it.exists() }

    override fun discardReceipt() {
        val path = session.receiptDraft ?: return
        session.receiptDraft = null
        services.appScope.launch(services.io) { File(path).delete() }
    }

    private fun launchSource(pending: PendingCapture, source: DocumentSource) = when (source) {
        DocumentSource.File -> launchPending(pending) { environment.launchDocument() }
        DocumentSource.Photo -> launchPending(pending) { environment.launchGallery() }
        DocumentSource.Scan -> launchPending(pending) {
            environment.launchScanner {
                if (session.pending == pending) session.pending = null
                environment.toast(RootToasts.SCANNER_UNAVAILABLE)
            }
        }
    }

    /** The picker's answer; no pick (null) imports nothing. */
    fun onDocumentResult(uri: Uri?) {
        if (session.pending == PendingCapture.Avatar) {
            session.pending = null
            if (uri != null) storeAvatar(environment.source(uri))
            return
        }
        onPdfResult(uri, DocumentSource.File)
    }

    /** SC-2: the scanner's PDF; a cancelled scan (null) stores nothing and says nothing. */
    fun onScanResult(uri: Uri?) = onPdfResult(uri, DocumentSource.Scan)

    private fun onPdfResult(uri: Uri?, from: DocumentSource) {
        when (val pending = session.pending) {
            is PendingCapture.Import -> if (pending.source == from) {
                session.pending = null
                if (uri != null) {
                    val label = if (from == DocumentSource.Scan) ImportLabels.SCAN else null
                    storeImport(pending, environment.source(uri), label)
                }
            }
            is PendingCapture.Receipt -> if (pending.source == from) {
                session.pending = null
                if (uri != null) holdReceipt(environment.source(uri))
            }
            else -> Unit
        }
    }

    /** SC-3: the picked photo as a one-page PDF (EXIF removed), then stored or drafted like a PDF. */
    private fun onPhotoPdf(uri: Uri, then: (ImportSource) -> Unit) {
        val image = services.files.newDraftFile("${UUID.randomUUID()}.jpg")
        services.appScope.launch {
            val pdf = withContext(services.io) {
                try {
                    if (environment.copyUprightImage(uri, image)) ImagePdf.of(image.readBytes(), ImportLabels.PHOTO, image.name) else null
                } catch (e: java.io.IOException) {
                    null
                } finally {
                    image.delete()
                }
            }
            withContext(Dispatchers.Main) {
                if (pdf == null) environment.toast(RootToasts.PHOTO_PDF_UNREADABLE) else then(BytesSource(pdf))
            }
        }
    }

    private fun storeImport(pending: PendingCapture.Import, source: ImportSource, label: String?) {
        val done = onImported
        onImported = {}
        val work = writeAsync { services.repository.importDocument(source, ImportRequest(pending.tradeId, pending.kind, label, pending.title)) }
        startOnMain {
            val id = (work.await() as? CaptureResult.Ok)?.id ?: return@startOnMain
            // docs/angebot-auslesen.md: „Zuordnen“ opens at once and reads firm and price through [readDocument].
            unread[id] = source
            done(id)
        }
    }

    /** SC-5: the receipt's PDF copied into the draft folder after the import checks (`%PDF-`, at most 50 MB). */
    private fun holdReceipt(source: ImportSource) {
        val draft = services.files.newDraftFile("${UUID.randomUUID()}.pdf")
        services.appScope.launch {
            val refusal = withContext(services.io) {
                try {
                    ReceiptDrafts.copy(source, draft)
                } catch (e: java.io.IOException) {
                    CaptureRefusal.StorageFailed
                } catch (e: SecurityException) {
                    CaptureRefusal.StorageFailed
                }
            }
            withContext(Dispatchers.Main) {
                if (refusal == null) {
                    discardReceipt()
                    session.receiptDraft = draft.path
                } else {
                    draft.delete()
                    environment.toast(RootToasts.of(refusal))
                }
            }
        }
    }

    override fun saveDocumentDetails(documentId: String, details: de.baupilot.data.DocumentDetails) {
        write {
            // `offers` can only be written by the lead roles; another member files the document without its offer.
            val mayOffer = ProjectRole.of(services.auth.cachedRole) != ProjectRole.Handwerker
            val result = services.repository.saveDocumentDetails(documentId, details, withOffer = mayOffer)
            if (!mayOffer && details.kind == "offer" && details.tradeId != null) environment.toast(RootToasts.OFFER_FORBIDDEN)
            result
        }
    }

    override fun loadDraftPhotos(onReady: (List<File?>) -> Unit) {
        val id = session.draftId ?: return onReady(emptyList())
        services.appScope.launch {
            guarded("draftPhotos") {
                val files = services.repository.draftPhotoFiles(id)
                withContext(Dispatchers.Main) { onReady(files) }
            }
        }
    }

    /** Keeps [pending] for the result callback; a missing camera or document app leaves nothing pending. */
    private fun launchPending(pending: PendingCapture, launch: () -> Unit) {
        session.pending = pending
        try {
            launch()
        } catch (e: ActivityNotFoundException) {
            session.pending = null
            environment.toast(RootToasts.STORAGE_FAILED)
        } catch (e: IllegalArgumentException) {
            // The FileProvider refuses a target outside its configured paths.
            session.pending = null
            Log.w(TAG, "Capture target is not shareable", e)
            environment.toast(RootToasts.STORAGE_FAILED)
        }
    }

    private fun ownerOf(route: AppRoute, part: String?): PhotoOwner? {
        if (route == AppRoute.NewDefect) {
            return PhotoOwner.DefectDraft(session.draftId ?: newId("df_").also { session.draftId = it })
        }
        val stepKey = StepKeys.of(route, part) ?: return null
        return PhotoOwner.Step(stepKey, tradeIdOf(route) ?: return null)
    }

    private fun tradeIdOf(route: AppRoute): String? = when (route) {
        is AppRoute.InspectionStep -> route.tradeId
        is AppRoute.InspectionCheck -> route.tradeId
        is AppRoute.InspectionRoom -> route.tradeId
        is AppRoute.InspectionCheckItem -> route.tradeId
        is AppRoute.OwnPoint -> route.tradeId
        else -> null
    }

    /** A repository write off the main thread; a refusal or a storage failure becomes a Toast. */
    private fun write(block: suspend () -> CaptureResult) {
        services.appScope.launch { store(block) }
    }

    /** Like [write], with the result for the caller (F4). */
    private fun writeAsync(block: suspend () -> CaptureResult): Deferred<CaptureResult> =
        services.appScope.async { store(block) }

    private suspend fun store(block: suspend () -> CaptureResult): CaptureResult {
        val result = try {
            block()
        } catch (e: RepositoryException) {
            Log.w(TAG, "Write failed", e)
            CaptureResult.Refused(CaptureRefusal.StorageFailed)
        }
        if (result is CaptureResult.Refused) environment.toast(RootToasts.of(result.reason))
        return result
    }

    private fun startOnMain(block: suspend CoroutineScope.() -> Unit) {
        uiScope.launch(Dispatchers.Main.immediate, CoroutineStart.UNDISPATCHED, block)
    }

    /**
     * Starts [block] on `appScope` without a dispatch hop, unless [name] is already running (then `null`: the tap is
     * ignored). The name is released when the block ends, however it ends.
     */
    private fun <T> inBackground(name: String, block: suspend () -> T): Deferred<T>? {
        if (!services.inFlight.add(name)) return null
        return services.appScope.async(start = CoroutineStart.UNDISPATCHED) {
            try {
                block()
            } finally {
                services.inFlight.remove(name)
            }
        }
    }

    private suspend fun guarded(step: String, block: suspend () -> Unit) {
        try {
            block()
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            Log.w(TAG, "$step failed", e)
        }
    }

    private fun newId(prefix: String): String = prefix + UUID.randomUUID().toString().replace("-", "")

    private companion object {
        const val LOGIN = "login"
        const val SIGN_OUT = "signOut"
        const val SIGN_OFF = "signOff"
        const val PROJECT = "project"
        const val PROFILE = "profile"
        const val ACCOUNT = "account"
        const val PHOTO = "photo"
        const val EXPORT = "export"
        const val AVATAR_MAX_BYTES = 5 * 1024 * 1024

        /** JPEG or PNG by its first bytes (the picker's type is only a hint); null for anything else. */
        fun avatarMime(bytes: ByteArray): String? = when {
            bytes.size > 3 && bytes[0] == 0xFF.toByte() && bytes[1] == 0xD8.toByte() && bytes[2] == 0xFF.toByte() -> "image/jpeg"
            bytes.size > 8 && bytes.copyOfRange(0, 8).contentEquals(PNG_MAGIC) -> "image/png"
            else -> null
        }

        private val PNG_MAGIC = byteArrayOf(0x89.toByte(), 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A)

        /** Up to [limit] bytes of [input] (InputStream.readNBytes needs API 33). */
        fun readAtMost(input: java.io.InputStream, limit: Int): ByteArray {
            val out = java.io.ByteArrayOutputStream()
            val buffer = ByteArray(8192)
            while (out.size() < limit) {
                val read = input.read(buffer, 0, minOf(buffer.size, limit - out.size()))
                if (read < 0) break
                out.write(buffer, 0, read)
            }
            return out.toByteArray()
        }
        private val GERMAN_DATE: java.time.format.DateTimeFormatter = java.time.format.DateTimeFormatter.ofPattern("dd.MM.uuuu")
            .withResolverStyle(java.time.format.ResolverStyle.STRICT)

        /** „11.01.2027“ → „2027-01-11“; null for anything else. */
        fun isoDate(text: String): String? = try {
            java.time.LocalDate.parse(text, GERMAN_DATE).toString()
        } catch (e: java.time.format.DateTimeParseException) {
            null
        }

        fun germanDate(iso: String): String? = try {
            java.time.LocalDate.parse(iso).format(GERMAN_DATE)
        } catch (e: java.time.format.DateTimeParseException) {
            null
        }
        const val PASSWORD = "password"
        const val MIN_PASSWORD = 8
        val RESOLVED_DAY: java.time.format.DateTimeFormatter = java.time.format.DateTimeFormatter.ofPattern("dd.MM.")

        /**
         * docs/ux-review-3.md UX3-2: the prototype's rows of screen 44 (`m10_lists_resolved_rows_*`) as the demo's earlier
         * fixed defects: title, line, trade and the day of „behoben dd.MM.“ in the fixture's year.
         */
        private val DEMO_RESOLVED = listOf(
            Quad(R.string.m10_lists_resolved_rows_1, R.string.m10_lists_resolved_rows_2, "windows", LocalDate.of(2026, 12, 14)),
            Quad(R.string.m10_lists_resolved_rows_4, R.string.m10_lists_resolved_rows_5, "plumbing", LocalDate.of(2026, 12, 11)),
            Quad(R.string.m10_lists_resolved_rows_7, R.string.m10_lists_resolved_rows_8, "electrical", LocalDate.of(2026, 12, 9)),
            Quad(R.string.m10_lists_resolved_rows_10, R.string.m10_lists_resolved_rows_11, "shell", LocalDate.of(2026, 12, 2)),
            Quad(R.string.m10_lists_resolved_rows_13, R.string.m10_lists_resolved_rows_14, "roofing", LocalDate.of(2026, 11, 27)),
            Quad(R.string.m10_lists_resolved_rows_16, R.string.m10_lists_resolved_rows_17, "windows", LocalDate.of(2026, 11, 20)),
        )

        private data class Quad(val title: Int, val meta: Int, val trade: String, val day: LocalDate)
        val LEAD_ROLES = setOf("bauherr", "architekt")
        const val INVITE = "invite"
        const val PROJECT_ID_HEX = 16
        val EMAIL = de.baupilot.screens.FieldRules.EMAIL_PATTERN
        const val REMINDER_HOUR = 9
        val BERLIN: java.time.ZoneId = java.time.ZoneId.of("Europe/Berlin")
    }
}

/** docs/ux-review-2-scannen.md SC-5: the title words of a scanned or photographed document („Scan 27.12.2026“). */
object ImportLabels {
    const val SCAN = "Scan"
    const val PHOTO = "Foto"
}

/** A PDF made in memory (a photo's page), readable more than once (storing, then reading for „Zuordnen“). */
private class BytesSource(private val bytes: ByteArray) : ImportSource {
    override val displayName: String? = null
    override fun open(): java.io.InputStream = bytes.inputStream()
}

/** SC-5: the import checks for a receipt draft, before anything is stored. */
internal object ReceiptDrafts {
    private val MAGIC = "%PDF-".toByteArray(Charsets.US_ASCII)

    /** Like the import and the `pdfs` bucket (LocalRepository.MAX_IMPORT_BYTES). */
    private const val MAX_BYTES = 52_428_800L

    /** Copies [source] into [target]; the refusal instead when it is no PDF or larger than 50 MB. */
    fun copy(source: ImportSource, target: File): CaptureRefusal? = source.open().use { input ->
        target.parentFile?.mkdirs()
        var total = 0L
        var head = ByteArray(0)
        target.outputStream().use { out ->
            val buffer = ByteArray(64 * 1024)
            while (true) {
                val n = input.read(buffer)
                if (n < 0) break
                if (head.size < MAGIC.size) head += buffer.copyOf(minOf(n, MAGIC.size - head.size))
                total += n
                if (total > MAX_BYTES) return CaptureRefusal.TooLarge
                out.write(buffer, 0, n)
            }
        }
        if (!head.contentEquals(MAGIC)) CaptureRefusal.NotPdf else null
    }
}
