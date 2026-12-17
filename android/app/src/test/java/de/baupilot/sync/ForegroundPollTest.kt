package de.baupilot.sync

import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.launch
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import org.junit.Assert.assertEquals
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class ForegroundPollTest {
    private class CountingScheduler : SyncScheduler {
        var requests = 0
        override fun requestSync() { requests++ }
        override fun schedulePeriodic() = Unit
        override fun cancelAll() = Unit
    }

    @Test
    fun syncsNowThenEveryMinuteAndStopsWithItsScope() = runTest {
        val sync = CountingScheduler()
        val job = launch { ForegroundPoll.run(sync) }
        runCurrent()
        assertEquals(1, sync.requests)
        advanceTimeBy(ForegroundPoll.INTERVAL_MS - 1)
        runCurrent()
        assertEquals(1, sync.requests)
        advanceTimeBy(1)
        runCurrent()
        assertEquals(2, sync.requests)
        advanceTimeBy(ForegroundPoll.INTERVAL_MS * 3)
        runCurrent()
        assertEquals(5, sync.requests)
        job.cancel() // the activity stopped
        advanceTimeBy(ForegroundPoll.INTERVAL_MS * 10)
        runCurrent()
        assertEquals(5, sync.requests)
        assertEquals(60_000L, ForegroundPoll.INTERVAL_MS)
    }
}
