package de.baupilot.data.local

/** M10 N3: one row of „Bauvorhaben wechseln“. [role] is the user's member role id in that project, if known. */
data class ProjectSummary(
    val id: String,
    val title: String,
    val constructionStart: String,
    val role: String?,
    val active: Boolean,
)

/** M10 N3: the fields of „Bauvorhaben anlegen“. [construction] is one of „Massiv“, „Holz“, „Fertighaus“. */
data class NewProject(val name: String, val address: String, val constructionStart: String, val construction: String)

/** M10 N9 (S1-D7): the dates of a trade as ISO `yyyy-MM-dd` (or null) and its two switches. */
data class TradeDates(
    val start: String?,
    val end: String?,
    val acceptance: String?,
    val showInSchedule: Boolean,
    val remind: Boolean,
)

/**
 * docs/gewerk-erledigt.md: a trade write and the plan question it raises. [days] ≠ 0 when the trade's end moved and
 * following open trades exist („Plan anpassen“ asks); [end] is the new end as ISO date.
 */
data class PlanResult(val result: de.baupilot.capture.CaptureResult, val days: Int = 0, val end: String? = null)
