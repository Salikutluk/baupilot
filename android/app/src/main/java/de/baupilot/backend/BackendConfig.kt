package de.baupilot.backend

import de.baupilot.BuildConfig

/** [resetUrl] is the password reset page (W18), [inviteUrl] the invitation page (M10 S1); empty when not deployed. */
data class BackendConfig(val projectId: String, val fcm: FcmConfig?, val resetUrl: String = "", val inviteUrl: String = "") {
    val endpoint: String get() = ENDPOINT
    val isConfigured get() = projectId.isNotBlank()

    companion object {
        /** M10: the user's self-hosted Appwrite behind the Cloudflare Tunnel (backend/appwrite/appwrite.config.json). */
        const val ENDPOINT = "https://api.mybaupilot.app/v1"

        fun fromBuildConfig(): BackendConfig {
            val fcm = FcmConfig(
                applicationId = BuildConfig.FCM_APPLICATION_ID,
                apiKey = BuildConfig.FCM_API_KEY,
                projectId = BuildConfig.FCM_PROJECT_ID,
                senderId = BuildConfig.FCM_SENDER_ID,
            )
            val complete = listOf(fcm.applicationId, fcm.apiKey, fcm.projectId, fcm.senderId).all { it.isNotBlank() }
            return BackendConfig(
                BuildConfig.APPWRITE_PROJECT_ID, if (complete) fcm else null, BuildConfig.APPWRITE_RESET_URL, BuildConfig.APPWRITE_INVITE_URL,
            )
        }
    }
}

data class FcmConfig(val applicationId: String, val apiKey: String, val projectId: String, val senderId: String)
