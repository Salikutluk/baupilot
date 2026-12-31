package de.baupilot.screens.documents

import de.baupilot.designsystem.components.EmptyState
import de.baupilot.screens.ScreenCopy
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.layout
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.app.AppRoute
import de.baupilot.app.DocumentKind
import de.baupilot.app.DocumentRow
import de.baupilot.app.DocumentsModel
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.ColorToken
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.BaupilotListItem
import de.baupilot.designsystem.components.BaupilotSearchBar
import de.baupilot.designsystem.components.ExtendedFab
import de.baupilot.designsystem.components.FabIcon
import de.baupilot.designsystem.components.FilterChip
import de.baupilot.designsystem.components.HintCard
import de.baupilot.designsystem.components.Leading
import de.baupilot.designsystem.components.ListItemHeight
import de.baupilot.designsystem.components.SectionHeader
import de.baupilot.designsystem.components.SectionHeaderStyle
import de.baupilot.designsystem.components.SectionLink
import de.baupilot.designsystem.components.TabScreenScaffold
import de.baupilot.designsystem.components.TabHeader
import de.baupilot.designsystem.components.TabRootTopAppBar
import de.baupilot.designsystem.components.Trailing

/**
 * Dokumente (AndDokumente.dc.html): search bar, filter chips, the invoice hint card, the "Zuletzt hinzugefügt"
 * header and the document rows. The search, the hint card and "Nach Gewerk" are placeholders without action; the FAB raises [onImport]
 * with the selected filter's kind key (null for "Alle"). The chip selection and the query survive recomposition and rotation; the rows follow
 * `model.rows(filter)`. A row with a target calls [onOpen].
 */
@Composable
fun DocumentsScreen(
    model: DocumentsModel,
    modifier: Modifier = Modifier,
    onOpen: (AppRoute) -> Unit = {},
    onImport: (kind: String?) -> Unit = {},
    /** W1: the query filters the rows (only with live actions; the snapshots ignore it). */
    searchable: Boolean = false,
    /** M10 N8: „Nach Gewerk“. */
    onByTrade: (() -> Unit)? = null,
    /** UX-7: open with the chip of this document kind (a Übersicht tile); `null` or unknown: [DocumentsModel.initialFilter]. */
    kind: String? = null,
    /** NV-4: Dokumente gets a Top App Bar above the search. */
    header: TabHeader = TabHeader(),
) {
    var query by rememberSaveable { mutableStateOf("") }
    var filter by rememberSaveable { mutableIntStateOf(model.filterOf(kind)) }
    // The tab's saved state is restored on return; a tile's kind still wins over it.
    LaunchedEffect(kind) { if (kind != null) filter = model.filterOf(kind) }

    TabScreenScaffold(
        topBar = { TabRootTopAppBar(title = ScreenCopy.Dokumente.TITLE, header = header) },
        spacing = 12.dp,
        modifier = modifier.testTag("screen.documents"),
        fab = {
            ExtendedFab(
                label = model.uploadLabel,
                icon = FabIcon.Plus,
                modifier = Modifier.testTag("ph.Dokumente.add"),
                onClick = { onImport(model.filters[filter].kind?.key) },
            )
        },
    ) {
        BaupilotSearchBar(
            query = query,
            placeholder = model.searchLabel,
            trailingText = model.countBadge,
            onQueryChange = { query = it },
            modifier = Modifier.testTag("documents.search"),
        )
        Box(Modifier.bleedHorizontally(16.dp)) {
            Row(
                modifier = Modifier
                    .horizontalScroll(rememberScrollState())
                    .padding(horizontal = 16.dp)
                    .semantics { contentDescription = de.baupilot.a11y(model.filtersLabel) },
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                model.filters.forEachIndexed { index, chip ->
                    FilterChip(
                        label = chip.text,
                        selected = index == filter,
                        onClick = { filter = index },
                        modifier = Modifier.testTag("documents.filter.${chip.kind?.key ?: "all"}"),
                    )
                }
            }
        }
        // M10 A-P8: a real project has no hint card.
        val banner = model.banner
        if (banner != null) HintCard(
            icon = BaupilotIcon.Clock,
            title = banner.title,
            subtitle = banner.sub,
            amount = banner.amount,
            modifier = Modifier.testTag("ph.Dokumente.hint"),
            // M10 A-P5 (live only): the hint opens its invoice when it has a viewer or a file, else the „Rechnungen“ filter.
            onClick = if (searchable) {
                {
                    // docs/rechnungen.md: an invoice without viewer or file keeps the filter (its row opens „Rechnung prüfen“).
                    val target = model.rows.firstOrNull { it.id == banner.documentId }?.target?.takeIf { it !is AppRoute.Invoice }
                    if (target != null) {
                        onOpen(target)
                    } else {
                        model.filters.indexOfFirst { it.kind == DocumentKind.Invoice }.takeIf { it >= 0 }?.let { filter = it }
                    }
                }
            } else {
                null
            },
        )
        // AndDokumente:40: margin-bottom -8 on the header, and the list is a sibling of this padded block, not a
        // child of its 12 gap, so the list starts 8 above the header's bottom edge.
        SectionHeader(
            title = model.recentLabel,
            style = SectionHeaderStyle.Compact(SectionLink(model.byTradeLabel, onByTrade, testTag = "ph.Dokumente.bytrade")),
            modifier = Modifier.trimBottom(8.dp + 12.dp),
        )
        Column(Modifier.bleedHorizontally(16.dp)) {
            model.rows(filter, if (searchable) query else "").forEach { row -> DocumentListRow(row, onOpen) }
        }
        // docs/ux-review-feedback.md FB-19b: no document at all, or none of the chosen kind (a search is left alone).
        when {
            model.rows.isEmpty() -> EmptyState(
                ScreenCopy.Empty.DOCUMENTS, ScreenCopy.Empty.DOCUMENTS_ACTION, { onImport(null) },
                Modifier.testTag("documents.empty"), actionTag = "documents.empty.action",
            )
            model.filters.getOrNull(filter)?.kind != null && model.rows(filter).isEmpty() -> EmptyState(
                ScreenCopy.Empty.FILTER, ScreenCopy.Empty.FILTER_ACTION,
                { filter = model.filters.indexOfFirst { it.kind == null }.coerceAtLeast(0) },
                Modifier.testTag("documents.empty"), actionTag = "documents.empty.action",
            )
        }
    }
}

@Composable
private fun DocumentListRow(row: DocumentRow, onOpen: (AppRoute) -> Unit) {
    val style = row.kind.style()
    val target = row.target
    BaupilotListItem(
        title = row.title,
        subtitle = row.meta,
        leading = Leading.Avatar.icon(style.icon, style.background, style.foreground),
        trailing = row.amount?.takeIf { it.isNotEmpty() }?.let {
            Trailing.Text(it, 14.sp, if (row.kind == DocumentKind.Invoice) Tokens.primary else Tokens.text)
        },
        minHeight = ListItemHeight.H72,
        ellipsis = true,
        titleTag = "documents.row.title",
        onClick = if (target != null) ({ onOpen(target) }) else null,
        modifier = Modifier.testTag("documents.row.${row.id}"),
    )
}

private class KindStyle(val icon: BaupilotIcon, val background: ColorToken, val foreground: ColorToken)

/** Icon and tones by kind (AndDokumente:73-76): Angebot info, Vertrag ok, Rechnung secondary, Plan pl. */
private fun DocumentKind.style(): KindStyle = when (this) {
    DocumentKind.Offer -> KindStyle(BaupilotIcon.Document, Tokens.infoBg, Tokens.infoFg)
    DocumentKind.Contract -> KindStyle(BaupilotIcon.Contract, Tokens.okBg, Tokens.okFg)
    DocumentKind.Invoice -> KindStyle(BaupilotIcon.Receipt, Tokens.secondaryContainer, Tokens.onSecondaryContainer)
    DocumentKind.Plan -> KindStyle(BaupilotIcon.Map, Tokens.plBg, Tokens.plFg)
}

/** CSS `margin: 0 -[amount]`: measured [amount] wider on each side, same layout width. */
private fun Modifier.bleedHorizontally(amount: Dp): Modifier = layout { measurable, constraints ->
    val bleed = amount.roundToPx()
    val width = constraints.maxWidth + 2 * bleed
    val placeable = measurable.measure(constraints.copy(minWidth = width, maxWidth = width))
    layout(constraints.maxWidth, placeable.height) { placeable.placeRelative(-bleed, 0) }
}

/** Reports [amount] less height than measured: a negative bottom margin. */
private fun Modifier.trimBottom(amount: Dp): Modifier = layout { measurable, constraints ->
    val placeable = measurable.measure(constraints)
    layout(placeable.width, placeable.height - amount.roundToPx()) { placeable.placeRelative(0, 0) }
}
