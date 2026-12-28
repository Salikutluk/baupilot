package de.baupilot.app

/**
 * docs/ux-review-2-erster-start.md ES-2: the four steps in their fixed order (Haus-Fragen, Firma, Beteiligte, Dokument),
 * each done from existing data; [firmTarget] is the trade whose „Firma hinzufügen“ step 2 opens (`null`: the Zeitplan).
 */
data class FirstSteps(val done: List<Boolean>, val firmTarget: String? = null) {
    val doneCount: Int get() = done.count { it }

    companion object {
        /** The prototype's state `schritte` (day 1: the house questions applied). */
        val SAMPLE = FirstSteps(listOf(true, false, false, false))
    }
}
