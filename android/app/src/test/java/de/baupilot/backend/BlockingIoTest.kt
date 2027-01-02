package de.baupilot.backend

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.CoroutineStart
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.async
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertNotSame
import org.junit.Test

/** The Google login crash: work started undispatched in an IO scope (as RootActions does) must still leave the caller's thread. */
class BlockingIoTest {
    @Test
    fun runsOffTheCallingThreadEvenWhenStartedUndispatchedInAnIoScope() {
        val caller = Thread.currentThread()
        val work = CoroutineScope(SupervisorJob() + Dispatchers.IO).async(start = CoroutineStart.UNDISPATCHED) {
            blockingIo { Thread.currentThread() }
        }
        assertNotSame(caller, runBlocking { work.await() })
    }
}
