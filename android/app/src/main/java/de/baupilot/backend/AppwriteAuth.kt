package de.baupilot.backend

import android.content.SharedPreferences
import io.appwrite.Client
import io.appwrite.exceptions.AppwriteException
import io.appwrite.services.Account
import io.appwrite.services.Teams
import java.io.IOException
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.coroutines.yield

/**
 * Runs blocking [block] on an IO thread. `withContext(Dispatchers.IO)` alone is not enough: RootActions starts its work
 * undispatched on the main thread inside an IO-scoped coroutine, so the dispatchers match and withContext would run
 * [block] right there (NetworkOnMainThreadException). [yield] forces the hop onto an IO worker.
 */
internal suspend fun <T> blockingIo(block: () -> T): T = withContext(Dispatchers.IO) {
    yield()
    block()
}

/** Pure mapping of a login failure to a refusal (§5.9). */
fun refusalFor(error: Throwable): LoginRefusal {
    var cause: Throwable? = error
    while (cause != null) {
        if (cause is IOException) return LoginRefusal.Offline
        if (cause is AppwriteException) {
            return when (cause.code) {
                401, 400 -> LoginRefusal.InvalidCredentials
                429 -> LoginRefusal.RateLimited
                // docs/ux-review-feedback.md FB-18d: a timeout or a 5xx is the server, not the credentials.
                408 -> LoginRefusal.ServerDown
                else -> if ((cause.code ?: 0) >= 500) LoginRefusal.ServerDown else LoginRefusal.Unknown
            }
        }
        cause = cause.cause?.takeIf { it !== cause }
    }
    return LoginRefusal.Unknown
}

private const val TYPE_SESSION_EXISTS = "user_session_already_exists"

/**
 * Appwrite refuses a new session with 401 `user_session_already_exists` while the SDK still holds an old one: after an
 * offline sign-out, or a login that was cut off before it stored the user (M10). The stale session is dropped by
 * [dropSession] (its failure does not matter) and [attempt] is retried once, so the user is never locked out.
 */
internal suspend fun <T> retryAfterStaleSession(attempt: suspend () -> T, dropSession: suspend () -> Unit): T = try {
    attempt()
} catch (e: AppwriteException) {
    if (e.type != TYPE_SESSION_EXISTS) throw e
    try {
        dropSession()
    } catch (c: CancellationException) {
        throw c
    } catch (ignored: Exception) {
        // The retry below reports what is still wrong.
    }
    attempt()
}

/**
 * Email/password session against Appwrite. The password is only passed on to the SDK call;
 * it is neither logged nor stored.
 */
private const val HTTP_PRECONDITION_FAILED = 412

class AppwriteAuth(
    private val client: Client,
    private val prefs: SharedPreferences,
    private val push: PushRegistrar = NoPush,
) : AuthGateway {
    private val account = Account(client)
    private val teams = Teams(client)

    override val cachedUserId: String? get() = prefs.getString(KEY_USER, null)
    override val cachedRole: String? get() = prefs.getString(KEY_ROLE, null)

    override suspend fun logIn(email: String, password: String): LoginResult = signIn {
        retryAfterStaleSession(
            attempt = { account.createEmailPasswordSession(email, password).userId },
            dropSession = { account.deleteSession(CURRENT_SESSION) },
        )
    }

    /** W19: the browser flow of Appwrite OAuth; the session is the account's afterwards. */
    override suspend fun logInWithGoogle(activity: androidx.activity.ComponentActivity): LoginResult {
        // A provider switched off on the server answers the browser with a JSON error page; ask first and say so.
        if (providerDisabled("google")) return LoginResult.Refused(LoginRefusal.ProviderDisabled)
        return googleSession(activity)
    }

    /**
     * The OAuth start URL without following its redirect: 412 means the provider is off. Any other answer (the redirect
     * to the provider, or no network) lets the browser flow go ahead and report for itself.
     */
    private suspend fun providerDisabled(provider: String): Boolean = blockingIo {
        try {
            val project = java.net.URLEncoder.encode(client.config["project"].orEmpty(), "UTF-8")
            val url = java.net.URL("${client.endpoint}/account/sessions/oauth2/$provider?project=$project")
            val connection = url.openConnection() as java.net.HttpURLConnection
            connection.instanceFollowRedirects = false
            connection.connectTimeout = 10_000
            connection.readTimeout = 10_000
            try {
                connection.responseCode == HTTP_PRECONDITION_FAILED
            } finally {
                connection.disconnect()
            }
        } catch (e: IOException) {
            false
        }
    }

    private suspend fun googleSession(activity: androidx.activity.ComponentActivity): LoginResult = signIn {
        account.createOAuth2Session(activity, io.appwrite.enums.OAuthProvider.GOOGLE)
        account.get().id
    }

    override suspend fun adoptSession(): LoginResult = signIn { account.get().id }

    override suspend fun register(email: String, password: String, name: String): LoginResult {
        try {
            account.create(io.appwrite.ID.unique(), email, password, name)
        } catch (e: CancellationException) {
            throw e
        } catch (e: AppwriteException) {
            return LoginResult.Refused(
                when (e.code) {
                    409 -> LoginRefusal.EmailTaken
                    400 -> LoginRefusal.InvalidRegistration
                    else -> refusalFor(e)
                },
            )
        } catch (e: Exception) {
            return LoginResult.Refused(refusalFor(e))
        }
        return logIn(email, password)
    }

    override suspend fun createRecovery(email: String, url: String) {
        account.createRecovery(email, url)
    }

    override suspend fun createVerification(url: String) {
        account.createEmailVerification(url)
    }

    /** Runs [session], which returns the user id, then caches the user and role like every sign-in. */
    private suspend fun signIn(session: suspend () -> String): LoginResult {
        val userId = try {
            session()
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            return LoginResult.Refused(refusalFor(e))
        }
        val role = try {
            resolveRole(teams.list().teams.map { it.id })
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            null
        }
        prefs.edit().putString(KEY_USER, userId).also { editor ->
            if (role == null) editor.remove(KEY_ROLE) else editor.putString(KEY_ROLE, role)
        }.apply()
        return LoginResult.Success(userId)
    }

    override suspend fun logOut() {
        runCatching { push.unregister() }
        try {
            account.deleteSession(CURRENT_SESSION)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            // Offline sign-out still clears the device; the server session expires on its own.
        }
        clearCachedUser()
    }

    override fun clearCachedUser() {
        prefs.edit().remove(KEY_USER).remove(KEY_ROLE).apply()
    }

    override suspend fun account(): AccountInfo? = try {
        account.get().let { AccountInfo(it.name, it.email) }
    } catch (e: AppwriteException) {
        null
    } catch (e: IOException) {
        null
    }

    override suspend fun updatePassword(password: String, oldPassword: String) {
        account.updatePassword(password, oldPassword)
    }

    override suspend fun updateProfile(name: String, phone: String) {
        account.updateName(name)
        account.updatePrefs(account.getPrefs().data + ("phone" to phone))
    }

    /** Read-modify-write: other keys in the user's prefs stay. Throws on a network or server error. */
    override suspend fun updatePrefs(prefs: Map<String, Boolean>) {
        val current = account.getPrefs().data
        account.updatePrefs(current + prefs)
    }

    private companion object {
        const val CURRENT_SESSION = "current"
        const val KEY_USER = "auth.userId"
        const val KEY_ROLE = "auth.role"
    }
}
