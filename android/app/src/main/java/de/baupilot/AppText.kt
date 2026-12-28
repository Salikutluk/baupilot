package de.baupilot

import android.content.Context
import android.content.res.Resources
import androidx.annotation.PluralsRes
import androidx.annotation.StringRes

/**
 * docs/ux-review-2-strings.md (P9): the app's texts for code without a composition (toasts, system dialogs).
 * Composables use `stringResource`; [BaupilotApplication] hands over its resources before anything runs.
 */
object AppText {
    @Volatile private var resources: Resources? = null

    fun init(context: Context) {
        resources = context.applicationContext.resources
    }

    private val res: Resources get() = checkNotNull(resources) { "AppText.init was not called" }

    fun get(@StringRes id: Int, vararg args: Any): String = if (args.isEmpty()) res.getString(id) else res.getString(id, *args)

    fun plural(@PluralsRes id: Int, count: Int, vararg args: Any): String = res.getQuantityString(id, count, *args)
}
