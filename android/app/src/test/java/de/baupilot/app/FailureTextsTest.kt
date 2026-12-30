package de.baupilot.app

import de.baupilot.sync.RemoteErrorKind
import de.baupilot.sync.RemoteException
import io.appwrite.exceptions.AppwriteException
import java.io.IOException
import java.net.UnknownHostException
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/** docs/ux-review-feedback.md FB-18d: network and server failures from the backend layer's error kinds. */
@RunWith(RobolectricTestRunner::class)
class FailureTextsTest {
    private fun remote(kind: RemoteErrorKind, code: Int?) = RemoteException(kind, code, "x")

    @Test
    fun noNetwork() {
        assertEquals(FailureTexts.OFFLINE, FailureTexts.of(UnknownHostException("h")))
        assertEquals(FailureTexts.OFFLINE, FailureTexts.of(RuntimeException(IOException("wrapped"))))
        assertEquals(FailureTexts.OFFLINE, FailureTexts.of(remote(RemoteErrorKind.Transient, null)))
        assertEquals("Keine Internetverbindung. Prüfen Sie Ihr Netz und versuchen Sie es erneut.", FailureTexts.OFFLINE)
    }

    @Test
    fun serverTimeoutAnd5xx() {
        assertEquals(FailureTexts.SERVER, FailureTexts.of(remote(RemoteErrorKind.Transient, 503)))
        assertEquals(FailureTexts.SERVER, FailureTexts.of(remote(RemoteErrorKind.Transient, 408)))
        assertEquals(FailureTexts.SERVER, FailureTexts.of(AppwriteException("down", 500, "general_unknown", "")))
        // 429 and a misconfigured 404 are transient for the sync, but not a silent server: the caller's text stays.
        assertNull(FailureTexts.of(remote(RemoteErrorKind.Transient, 429)))
        assertNull(FailureTexts.of(remote(RemoteErrorKind.Transient, 404)))
    }

    @Test
    fun permissionAndExpiredSession() {
        assertEquals(FailureTexts.FORBIDDEN, FailureTexts.of(remote(RemoteErrorKind.Forbidden, 403)))
        assertEquals(FailureTexts.FORBIDDEN, FailureTexts.of(AppwriteException("no", 401, "user_unauthorized", "")))
        assertEquals(FailureTexts.EXPIRED, FailureTexts.of(remote(RemoteErrorKind.Auth, 401)))
        assertEquals(FailureTexts.EXPIRED, FailureTexts.of(AppwriteException("gone", 401, "user_session_not_found", "")))
    }

    @Test
    fun anythingElseKeepsTheCallersMessage() {
        assertNull(FailureTexts.of(remote(RemoteErrorKind.Permanent, null)))
        assertNull(FailureTexts.of(remote(RemoteErrorKind.Conflict, 409)))
        assertNull(FailureTexts.of(remote(RemoteErrorKind.NotFound, 404)))
        assertNull(FailureTexts.of(IllegalStateException()))
        assertEquals(RootToasts.CREATE_FAILED, FailureTexts.of(remote(RemoteErrorKind.Permanent, 400)) ?: RootToasts.CREATE_FAILED)
    }
}
