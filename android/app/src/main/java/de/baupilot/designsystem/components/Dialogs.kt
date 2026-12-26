package de.baupilot.designsystem.components

/** UX-5, UX-12: dialog texts (not in the prototypes). */
object DialogCopy {
    const val OK = "OK"
    const val CANCEL = "Abbrechen"
    const val CLEAR = "Entfernen"
}

/**
 * UX-12: the system dialog with one number field (digit keyboard, the value preselected), like the app's other
 * prompts; „OK“ hands the text on (the caller parses and clamps it). A system dialog, not a Compose one: Compose never
 * idles in tests while a text field in its dialog window has focus.
 */
fun showNumberPrompt(context: android.content.Context, title: String, initial: String, decimal: Boolean, onValue: (String) -> Unit) {
    val field = android.widget.EditText(context).apply {
        inputType = android.text.InputType.TYPE_CLASS_NUMBER or
            (if (decimal) android.text.InputType.TYPE_NUMBER_FLAG_DECIMAL else 0)
        // „1,5“ as shown on the stepper; the decimal keyboard may offer only „.“, both are read.
        keyListener = android.text.method.DigitsKeyListener.getInstance(if (decimal) "0123456789,." else "0123456789")
        setText(initial)
        setSelectAllOnFocus(true)
        tag = NUMBER_PROMPT_TAG
    }
    android.app.AlertDialog.Builder(context)
        .setTitle(title)
        .setView(field)
        .setPositiveButton(DialogCopy.OK) { _, _ -> onValue(field.text.toString()) }
        .setNegativeButton(DialogCopy.CANCEL, null)
        .show()
}

/** The tag of [showNumberPrompt]'s field (tests find it by this). */
const val NUMBER_PROMPT_TAG = "stepper.entry.field"
