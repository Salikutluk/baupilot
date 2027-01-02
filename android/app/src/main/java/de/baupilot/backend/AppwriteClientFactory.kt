package de.baupilot.backend

import android.content.Context
import io.appwrite.Client

/**
 * Builds the one SDK client for the self-hosted endpoint and the configured project. The locale makes Appwrite write
 * its own mails (verification, recovery, invitation) in German, like the app; the server default is English.
 */
object AppwriteClientFactory {
    const val MAIL_LOCALE = "de"

    fun create(context: Context, config: BackendConfig): Client =
        Client(context.applicationContext)
            .setEndpoint(config.endpoint)
            .setProject(config.projectId)
            .setLocale(MAIL_LOCALE)
}
