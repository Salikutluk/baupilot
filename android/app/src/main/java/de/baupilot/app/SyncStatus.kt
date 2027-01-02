package de.baupilot.app

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import androidx.compose.runtime.compositionLocalOf
import java.time.Duration
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import kotlinx.coroutines.channels.awaitClose
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.callbackFlow
import kotlinx.coroutines.flow.distinctUntilChanged

/**
 * docs/ux-review-feedback.md FB-17: what the app shows of the sync, from what it already knows: the device's network,
 * the outbox's waiting changes and the time of the last completed drain. The protocol is unchanged (FB-17c).
 */
data class SyncStatus(
    val offline: Boolean,
    val pending: Int,
    val lastSyncAt: Long?,
    val clock: java.time.Clock,
    /** docs/ux-review-2-erster-start.md ES-8: finally failed outbox entries. */
    val failed: Int = 0,
    /** ES-9 „Erneut senden“. */
    val onRetry: () -> Unit = {},
) {
    val banner: String? get() = SyncText.banner(offline, pending, failed)

    /** ES-8: the failed text (with „Erneut senden“) shows only online with nothing waiting. */
    val failedShown: Boolean get() = !offline && pending == 0 && failed > 0

    /** Read when shown: the Profil line is as fresh as its last composition. */
    val lastSync: String get() = SyncText.lastSync(lastSyncAt, clock.millis())
}

/** Provided by the root only in a real project with a backend; null in the demo, the snapshots and the gallery. */
val LocalSyncStatus = compositionLocalOf<SyncStatus?> { null }

/**
 * docs/ux-review-2-erster-start.md ES-6: the example mode without an account. [onCreate] („Eigenes Bauvorhaben
 * anlegen“) and [onExit] („Abmelden“) end it; `null` everywhere else (real app, demo, snapshots unless a state sets it).
 */
class ExampleMode(val onCreate: () -> Unit = {}, val onExit: () -> Unit = {})

val LocalExampleMode = compositionLocalOf<ExampleMode?> { null }

/**
 * docs/willkommen-und-bestaetigung.md WB-3: the reminder „Bitte E-Mail-Adresse bestätigen.“ with „Erneut senden“
 * ([onResend]). Provided by the root only in a real project with an account whose address is not confirmed; `null`
 * in the demo, the example mode, the snapshots (unless a state sets it) and while the state is unknown.
 */
class EmailReminder(val onResend: () -> Unit = {}) {
    companion object {
        const val TEXT = "Bitte E-Mail-Adresse bestätigen."

        /** WB-3: only a confirmed `false` shows it; unknown (offline, an error) shows nothing. */
        fun shown(realProject: Boolean, verified: Boolean?): Boolean = realProject && verified == false
    }
}

val LocalEmailReminder = compositionLocalOf<EmailReminder?> { null }

object SyncText {
    const val NEVER = "Noch nicht synchronisiert"
    private const val LAST = "Zuletzt synchronisiert"
    private const val OFFLINE = "Offline."
    private const val WHEN_ONLINE = "sobald Sie wieder Netz haben."
    private val DAY: DateTimeFormatter = DateTimeFormatter.ofPattern("dd.MM.")
    private val TIME: DateTimeFormatter = DateTimeFormatter.ofPattern("HH:mm")

    private fun changes(count: Int) = if (count == 1) "1 Änderung wird gesendet" else "$count Änderungen werden gesendet"

    const val RETRY = "Erneut senden"

    /** FB-17b, ES-8: the banner text, or null when it is not shown (online, nothing waiting, nothing failed). */
    fun banner(offline: Boolean, pending: Int, failed: Int = 0): String? = when {
        offline && pending > 0 -> "$OFFLINE ${changes(pending)}, $WHEN_ONLINE"
        offline -> "$OFFLINE Änderungen werden gesendet, $WHEN_ONLINE"
        pending > 0 -> "${changes(pending)} …"
        failed == 1 -> "1 Änderung konnte nicht gesendet werden."
        failed > 1 -> "$failed Änderungen konnten nicht gesendet werden."
        else -> null
    }

    /** FB-17a: „gerade eben“ under a minute, minutes under an hour, hours under a day, else day and time. */
    fun lastSync(at: Long?, now: Long, zone: ZoneId = ZoneId.systemDefault()): String {
        if (at == null) return NEVER
        val ago = Duration.ofMillis(maxOf(0L, now - at))
        return when {
            ago.toMinutes() < 1 -> "$LAST gerade eben"
            ago.toHours() < 1 -> "$LAST vor ${ago.toMinutes()} Min."
            ago.toDays() < 1 -> "$LAST vor ${ago.toHours()} Std."
            else -> Instant.ofEpochMilli(at).atZone(zone).let { "$LAST am ${DAY.format(it)} um ${TIME.format(it)}" }
        }
    }
}

/** The device's network as the platform reports it: true while the default network has internet. */
object NetworkStatus {
    fun online(context: Context): Flow<Boolean> = callbackFlow {
        val manager = context.getSystemService(ConnectivityManager::class.java)
        fun current() = manager.getNetworkCapabilities(manager.activeNetwork)
            ?.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) == true
        val callback = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                trySend(true)
            }

            override fun onLost(network: Network) {
                trySend(false)
            }
        }
        trySend(current())
        manager.registerDefaultNetworkCallback(callback)
        awaitClose { manager.unregisterNetworkCallback(callback) }
    }.distinctUntilChanged()
}
