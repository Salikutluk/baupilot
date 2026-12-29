package de.baupilot

import android.content.Context
import androidx.annotation.StringRes
import androidx.test.core.app.ApplicationProvider

/** docs/ux-review-2-strings.md (P9): a moved text as the app shows it, for assertions outside a composition. */
fun text(@StringRes id: Int, vararg args: Any): String =
    ApplicationProvider.getApplicationContext<Context>().getString(id, *args)
