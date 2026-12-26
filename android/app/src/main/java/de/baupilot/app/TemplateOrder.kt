package de.baupilot.app

import de.baupilot.data.TemplateRecord
import de.baupilot.screens.ScreenCopy

/**
 * docs/ux-review-maengel.md MA-22a: the choices of „Vorlage einfügen“: the trade's templates first (own ones by
 * trade id, the prototype's by their „<Gewerk> · “ prefix), then all others; own before the prototype's in each part.
 */
object TemplateOrder {
    fun of(own: List<TemplateRecord>, tradeId: String, tradeName: String): List<Pair<String, String>> {
        val all = own.map { Triple(it.title, it.text, it.tradeId == tradeId) } +
            ScreenCopy.M10Lists.TEMPLATE_ROWS.map { (title, text) -> Triple(title, text, text.startsWith("$tradeName · ")) }
        return all.sortedBy { if (it.third) 0 else 1 }.map { it.first to it.second }
    }

    /** A chosen template fills an empty description, else it follows on a new line. */
    fun insert(description: String, text: String): String =
        if (description.isBlank()) text else description.trimEnd() + "\n" + text
}
