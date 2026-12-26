package de.baupilot.app

import de.baupilot.sync.RemoteErrorKind
import de.baupilot.sync.RemoteErrors
import de.baupilot.sync.RemoteException
import io.appwrite.exceptions.AppwriteException
import java.io.IOException

/**
 * docs/ux-review-feedback.md FB-18d: the honest text of a network or server failure, from the error kinds the backend
 * layer already has ([RemoteErrors.classify], `IOException`). Null for every other failure: the caller keeps its own
 * message there.
 */
object FailureTexts {
    const val OFFLINE = "Keine Internetverbindung. Prüfen Sie Ihr Netz und versuchen Sie es erneut."
    const val SERVER = "Der Server antwortet gerade nicht. Versuchen Sie es in ein paar Minuten erneut."
    const val FORBIDDEN = "Dafür fehlt Ihnen die Berechtigung. Fragen Sie den Bauherrn."
    const val EXPIRED = "Ihre Anmeldung ist abgelaufen. Bitte melden Sie sich erneut an."

    private const val HTTP_REQUEST_TIMEOUT = 408
    private const val HTTP_SERVER_ERROR = 500

    fun of(error: Throwable): String? {
        var cause: Throwable? = error
        while (cause != null) {
            when (cause) {
                is IOException -> return OFFLINE
                is RemoteException -> return of(cause.kind, cause.code)
                is AppwriteException -> return of(RemoteErrors.classify(cause.code, cause, cause.type), cause.code)
            }
            cause = cause.cause?.takeIf { it !== cause }
        }
        return null
    }

    /** No status code is a network failure; 408 and 5xx are the server; 429 and a misconfigured 404 keep their message. */
    fun of(kind: RemoteErrorKind, code: Int?): String? = when (kind) {
        RemoteErrorKind.Transient -> when {
            code == null -> OFFLINE
            code == HTTP_REQUEST_TIMEOUT || code >= HTTP_SERVER_ERROR -> SERVER
            else -> null
        }
        RemoteErrorKind.Auth -> EXPIRED
        RemoteErrorKind.Forbidden -> FORBIDDEN
        RemoteErrorKind.NotFound, RemoteErrorKind.Conflict, RemoteErrorKind.Permanent -> null
    }
}
