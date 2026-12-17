package de.baupilot.sync

import kotlinx.coroutines.delay

/**
 * While the app is started and signed in to a backend: one sync now, then one every [INTERVAL_MS], so a second open
 * device sees changes within a minute. The caller's scope (`repeatOnLifecycle(STARTED)`) ends it in the background.
 * No overlap: [WorkManagerSyncScheduler.requestSync] keeps a running unique work instead of starting a second one.
 */
object ForegroundPoll {
    const val INTERVAL_MS = 60_000L

    suspend fun run(sync: SyncScheduler, wait: suspend (Long) -> Unit = { delay(it) }) {
        while (true) {
            sync.requestSync()
            wait(INTERVAL_MS)
        }
    }
}
