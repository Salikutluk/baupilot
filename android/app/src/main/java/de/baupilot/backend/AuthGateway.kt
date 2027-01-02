package de.baupilot.backend

sealed interface LoginResult {
    data class Success(val userId: String) : LoginResult
    data class Refused(val reason: LoginRefusal) : LoginResult
}

enum class LoginRefusal {
    InvalidCredentials, Offline, RateLimited, NotConfigured, Unknown,

    /** „Konto erstellen“: an account with this e-mail exists (409). */
    EmailTaken,

    /** „Konto erstellen“: Appwrite rejects the password (400, e.g. a common one) or the e-mail. */
    InvalidRegistration,

    /** Google/Apple sign-in is switched off on the server (412 `project_provider_disabled`). */
    ProviderDisabled,

    /** docs/ux-review-feedback.md FB-18d: the server does not answer (408, 5xx). */
    ServerDown,
}

interface AuthGateway {
    val cachedUserId: String?
    val cachedRole: String?

    suspend fun logIn(email: String, password: String): LoginResult

    suspend fun logOut()

    fun clearCachedUser()

    /** W2: merges [prefs] into the signed-in user's prefs; a gateway without a backend keeps nothing. */
    suspend fun updatePrefs(prefs: Map<String, Boolean>) = Unit

    /** M10 A-P2: Appwrite checks [oldPassword] and sets [password]. Throws on a wrong password or a network error. */
    suspend fun updatePassword(password: String, oldPassword: String): Unit = throw UnsupportedOperationException("no backend")

    /** M10 N4: the account's name and the phone in its prefs. Throws on a network or server error. */
    suspend fun updateProfile(name: String, phone: String) = Unit

    /** W18: asks Appwrite to mail a recovery link to [email] that opens [url]. Throws on a network or server error. */
    suspend fun createRecovery(email: String, url: String) = Unit

    /**
     * Asks Appwrite to mail the signed-in user a confirmation link that opens [url] (the verify page). Throws on a
     * network or server error; a gateway without a backend does nothing.
     */
    suspend fun createVerification(url: String) = Unit

    /**
     * M10 S1: accepting an invitation signs the app in as the invited user; this adopts that session like a login
     * (caches user and role). A gateway without a backend refuses.
     */
    suspend fun adoptSession(): LoginResult = LoginResult.Refused(LoginRefusal.NotConfigured)

    /** „Konto erstellen“: creates the account, then signs in like [logIn]. A gateway without a backend refuses. */
    suspend fun register(email: String, password: String, name: String): LoginResult =
        LoginResult.Refused(LoginRefusal.NotConfigured)

    /** M10 A-P8: the signed-in account's name and e-mail (`GET /account`); `null` offline or signed out. */
    suspend fun account(): AccountInfo? = null

    /**
     * docs/willkommen-und-bestaetigung.md WB-3: whether the signed-in account's e-mail address is confirmed
     * (`GET /account` `emailVerification`); `null` offline, on an error, signed out or without a backend.
     */
    suspend fun emailVerified(): Boolean? = null

    /** W19: Google sign-in through the browser (Appwrite OAuth); a gateway without a backend refuses. */
    suspend fun logInWithGoogle(activity: androidx.activity.ComponentActivity): LoginResult =
        LoginResult.Refused(LoginRefusal.NotConfigured)
}

private val ROLE_PRIORITY = listOf("bauherr", "architekt", "handwerker")

/** D25: the first of bauherr, architekt, handwerker among the user's team ids; null if none. */
fun resolveRole(teamIds: Collection<String>): String? = ROLE_PRIORITY.firstOrNull { it in teamIds }

/** M10 A-P8: name and e-mail of the signed-in account; a created project's owner. */
data class AccountInfo(val name: String, val email: String)
