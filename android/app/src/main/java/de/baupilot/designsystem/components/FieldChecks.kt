package de.baupilot.designsystem.components

import androidx.compose.runtime.Composable
import androidx.compose.runtime.Stable
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.focus.onFocusChanged

/**
 * docs/ux-review-feedback.md FB-18b: when the fields of a form show their error. A field's error shows once the field
 * was left, and every field's after a save attempt; it follows the input from then on (gone while valid). [submit]
 * moves the focus to the first faulty field. The rules stay with the screen: it passes the current errors.
 */
@Stable
class FieldChecks(count: Int) {
    private val left = mutableStateListOf(*Array(count) { false })
    private val focused = BooleanArray(count)
    private val requesters = List(count) { FocusRequester() }

    /** [error] of field [index] when it is to be shown, else null. */
    fun shown(index: Int, error: String?): String? = error.takeIf { left[index] }

    /** On the field's focusable node: marks the field as left when it loses the focus, and takes the focus on [submit]. */
    fun field(index: Int): Modifier = Modifier.focusRequester(requesters[index]).onFocusChanged { state ->
        if (focused[index] && !state.hasFocus) left[index] = true
        focused[index] = state.hasFocus
    }

    /** Shows every error; true when [errors] has none, else focuses the first faulty field. */
    fun submit(errors: List<String?>): Boolean {
        errors.indices.forEach { left[it] = true }
        val first = errors.indexOfFirst { it != null }
        if (first < 0) return true
        // A field not composed (hidden by the form's state) has no focus target; its error still shows when it returns.
        runCatching { requesters[first].requestFocus() }
        return false
    }
}

@Composable
fun rememberFieldChecks(count: Int): FieldChecks = remember { FieldChecks(count) }
