package de.baupilot.app

import java.time.Instant
import java.time.ZoneId
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** docs/ux-review-feedback.md FB-17a/b: the banner and the Profil line, singular and plural. */
class SyncTextTest {
    @Test
    fun bannerOfflineWithAndWithoutWaitingChanges() {
        assertEquals("Offline. 3 Änderungen werden gesendet, sobald Sie wieder Netz haben.", SyncText.banner(offline = true, pending = 3))
        assertEquals("Offline. 1 Änderung wird gesendet, sobald Sie wieder Netz haben.", SyncText.banner(offline = true, pending = 1))
        assertEquals("Offline. Änderungen werden gesendet, sobald Sie wieder Netz haben.", SyncText.banner(offline = true, pending = 0))
    }

    @Test
    fun bannerOnlineOnlyWhileChangesWait() {
        assertEquals("3 Änderungen werden gesendet …", SyncText.banner(offline = false, pending = 3))
        assertEquals("1 Änderung wird gesendet …", SyncText.banner(offline = false, pending = 1))
        assertNull(SyncText.banner(offline = false, pending = 0))
    }

    /** docs/ux-review-2-erster-start.md ES-8: failed changes only online with nothing waiting. */
    @Test
    fun bannerReportsFailedChangesLast() {
        assertEquals("2 Änderungen konnten nicht gesendet werden.", SyncText.banner(offline = false, pending = 0, failed = 2))
        assertEquals("1 Änderung konnte nicht gesendet werden.", SyncText.banner(offline = false, pending = 0, failed = 1))
        assertEquals("1 Änderung wird gesendet …", SyncText.banner(offline = false, pending = 1, failed = 2))
        assertEquals("Offline. Änderungen werden gesendet, sobald Sie wieder Netz haben.", SyncText.banner(offline = true, pending = 0, failed = 2))
        val clock = java.time.Clock.systemUTC()
        assertEquals(true, SyncStatus(false, 0, null, clock, failed = 2).failedShown)
        assertEquals(false, SyncStatus(true, 0, null, clock, failed = 2).failedShown)
        assertEquals(false, SyncStatus(false, 1, null, clock, failed = 2).failedShown)
        assertEquals(false, SyncStatus(false, 0, null, clock).failedShown)
    }

    @Test
    fun lastSyncAgoAndOnADay() {
        val berlin = ZoneId.of("Europe/Berlin")
        val now = Instant.parse("2026-12-25T10:00:00Z").toEpochMilli()
        fun ago(seconds: Long) = SyncText.lastSync(now - seconds * 1000, now, berlin)
        assertEquals("Noch nicht synchronisiert", SyncText.lastSync(null, now, berlin))
        assertEquals("Zuletzt synchronisiert gerade eben", ago(59))
        assertEquals("Zuletzt synchronisiert vor 5 Min.", ago(5 * 60))
        assertEquals("Zuletzt synchronisiert vor 59 Min.", ago(59 * 60 + 59))
        assertEquals("Zuletzt synchronisiert vor 2 Std.", ago(2 * 3600 + 120))
        assertEquals("Zuletzt synchronisiert vor 16 Std.", SyncText.lastSync(Instant.parse("2026-12-24T17:30:00Z").toEpochMilli(), now, berlin))
        val later = Instant.parse("2026-12-26T10:00:00Z").toEpochMilli()
        assertEquals("Zuletzt synchronisiert am 24.12. um 18:30", SyncText.lastSync(Instant.parse("2026-12-24T17:30:00Z").toEpochMilli(), later, berlin))
        // A clock that went back reads as „gerade eben“, never as a negative time.
        assertEquals("Zuletzt synchronisiert gerade eben", SyncText.lastSync(now + 60_000, now, berlin))
    }
}
