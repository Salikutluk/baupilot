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
