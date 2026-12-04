package de.baupilot.push

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * M9 W3: the yearly smoke alarm test reminder, scheduled with `AlarmManager` when the switch on Rauchwarnmelder is on.
 * Shows a local notification that opens the smoke alarm check; title and text come with the alarm intent.
 */
class SmokeReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val title = intent.getStringExtra(EXTRA_TITLE) ?: return
        val text = intent.getStringExtra(EXTRA_TEXT) ?: return
        ReminderNotifier(context).show(ReminderPayload(title, text, ReminderPayloads.TARGET_SMOKE, null))
    }

    companion object {
        const val EXTRA_TITLE = "de.baupilot.reminder.title"
        const val EXTRA_TEXT = "de.baupilot.reminder.text"
    }
}
