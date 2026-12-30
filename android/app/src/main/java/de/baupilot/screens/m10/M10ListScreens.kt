package de.baupilot.screens.m10

import androidx.compose.ui.res.stringResource
import de.baupilot.R
import de.baupilot.designsystem.components.rememberFieldChecks
import de.baupilot.screens.FieldRules
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.paneTitle
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.app.AppRoute
import de.baupilot.screens.BaupilotDateField
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Icon
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.Action
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotListItem
import de.baupilot.designsystem.components.BaupilotSearchBar
import de.baupilot.designsystem.components.BaupilotSwitch
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.Leading
import de.baupilot.designsystem.components.ListItemHeight
import de.baupilot.designsystem.components.Nav
import de.baupilot.designsystem.components.SectionHeader
import de.baupilot.designsystem.components.SectionHeaderStyle
import de.baupilot.designsystem.components.StatusChip
import de.baupilot.designsystem.components.StatusChipColors
import de.baupilot.designsystem.components.StatusChipSize
import de.baupilot.designsystem.components.TextButton
import de.baupilot.designsystem.components.TextButtonSize
import de.baupilot.designsystem.components.Trailing
import de.baupilot.screens.profile.M10_SUB_LINE_HEIGHT
import de.baupilot.screens.projects.Body
import de.baupilot.screens.projects.Chips
import de.baupilot.screens.projects.Divided
import de.baupilot.screens.projects.Field
import de.baupilot.screens.projects.Frame
import de.baupilot.screens.projects.Note
import de.baupilot.screens.ScreenCopy.M10Lists as Copy

@Composable
private fun Sub(text: String) {
    BaupilotText(text = text, size = 14.sp, color = Tokens.muted, modifier = Modifier.padding(start = 16.dp, end = 16.dp, bottom = 8.dp))
}

@Composable
private fun ListRow(
    title: String, sub: String?, leading: Leading? = null, trailing: Trailing? = null, tag: String? = null,
    onClick: (() -> Unit)? = null,
) {
    BaupilotListItem(
        title = title, subtitle = sub, leading = leading, trailing = trailing,
        minHeight = ListItemHeight.H40, subtitleLineHeight = M10_SUB_LINE_HEIGHT,
        modifier = Modifier.padding(vertical = 8.dp).then(if (tag != null) Modifier.testTag(tag) else Modifier),
        onClick = onClick,
    )
}

@Composable
private fun BackBar(title: String, onBack: () -> Unit, actions: List<Action> = emptyList()) =
    BaupilotTopAppBar(
        title = title,
        // docs/ux-review-3.md UX3-2: a text action keeps 4 more to the right (margin-right 4 in AndBehobeneMaengel).
        padding = if (actions.isEmpty()) BarPadding.Nav else BarPadding.Modal,
        navigation = Nav.Back(onClick = onBack),
        actions = actions,
    )

/** M10 N5 „Vorlagen“ (AndVorlagen.dc.html): search, the defect texts and the add button. */
@Composable
fun TemplatesScreen(
    onBack: () -> Unit = {},
    onUse: ((text: String) -> Unit)? = null,
    /** Live: the project's own templates (title, text), listed before the prototype's. */
    own: List<Pair<String, String>> = emptyList(),
    onAdd: (() -> Unit)? = null,
) {
    var query by rememberSaveable { mutableStateOf("") }
    Box(Modifier.fillMaxSize()) {
        Frame("screen.templates") {
            BackBar(Copy.TEMPLATES, onBack)
            Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState())) {
                BaupilotSearchBar(
                    query = query, placeholder = Copy.TEMPLATES_SEARCH, onQueryChange = { query = it },
                    placeholderColor = Tokens.muted, modifier = Modifier.padding(horizontal = 16.dp).testTag("templates.search"),
                )
                Column(Modifier.fillMaxWidth().padding(vertical = 4.dp)) {
                    SectionHeader(Copy.TEMPLATES_SECTION, SectionHeaderStyle.Settings)
                    (own + Copy.TEMPLATE_ROWS)
                        .filter { (t, s) -> query.isBlank() || t.contains(query, true) || s.contains(query, true) }
                        .forEachIndexed { index, (title, text) ->
                            // M10 N5: a tap puts the text into a new defect (live only).
                            Divided(index > 0) { ListRow(title, text, tag = "templates.row.$index", onClick = onUse?.let { use -> { use(text) } }) }
                        }
                }
            }
        }
        Box(
            Modifier.align(Alignment.BottomEnd).padding(end = 16.dp, bottom = 24.dp).size(56.dp)
                .shadow(3.dp, RoundedCornerShape(16.dp))
                .background(Tokens.primaryContainer.color(), RoundedCornerShape(16.dp))
                .then(if (onAdd != null) Modifier.clickable(onClick = onAdd) else Modifier)
                .testTag("templates.add"),
            contentAlignment = Alignment.Center,
        ) {
            Icon(BaupilotIcon.PlusW22, 24.dp, Tokens.onPrimaryContainer.color())
        }
    }
}

/**
 * One row of „Behobene Mängel“; FE-8: [photo] when closed with a photo, [photoFile] once it is on the device.
 * docs/ux-review-3.md UX3-2: [tradeId] of the defect (null for the prototype's rows).
 */
data class ResolvedRow(
    val title: String,
    val meta: String,
    val date: String,
    val photo: Boolean = false,
    val photoFile: java.io.File? = null,
    val tradeId: String? = null,
) {
    companion object {
        /** The prototype's rows; [photoRow] marks the FE-8 gallery state „mit Foto“. */
        @Composable fun sample(photoRow: Int = -1) = Copy.RESOLVED_ROWS.mapIndexed { index, (title, meta, date) -> ResolvedRow(title, meta, date, index == photoRow) }
    }
}

/** M10 N6 „Behobene Mängel“ (AndBehobeneMaengel.dc.html): the newest resolved defects with their date. */
@Composable
fun ResolvedDefectsScreen(
    onBack: () -> Unit = {},
    rows: List<ResolvedRow> = ResolvedRow.sample(),
    sub: String = Copy.RESOLVED_SUB,
    /** docs/ux-review-3.md UX3-2: „Bericht“ (shown with at least one row; null draws it without action). */
    onReport: (() -> Unit)? = null,
    /** UX3-11: the photo of row [index] tapped. */
    onPhoto: ((index: Int) -> Unit)? = null,
) {
    Frame("screen.defects.resolved") {
        val report = Action.Text(
            label = stringResource(R.string.m10_lists_report), height = 48, onClick = onReport, testTag = "resolved.report",
            description = stringResource(R.string.m10_lists_report_label),
        )
        BackBar(Copy.RESOLVED, onBack, if (rows.isEmpty()) emptyList() else listOf(report))
        Sub(sub)
        Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState()).padding(vertical = 4.dp)) {
            rows.forEachIndexed { index, row ->
                val (title, meta, date) = row
                Divided(index > 0) {
                    ListRow(
                        title, meta,
                        // FE-8: the photo of the fix instead of the tick; the chip still says „behoben“ (FA-2).
                        if (row.photo) {
                            Leading.Photo(row.photoFile, de.baupilot.screens.ResolveCopy.PHOTO, onPhoto?.let { open -> { open(index) } })
                        } else {
                            Leading.Icon(BaupilotIcon.Tick, Tokens.okFg)
                        },
                        Trailing.Switch { StatusChip(date, StatusChipColors.Ok(), StatusChipSize.Auto) },
                    )
                }
            }
        }
    }
}

/** M10 N7 „Anleitung“ (AndAnleitung.dc.html): the steps of the element check with their sources. */
@Composable
fun GuideScreen(onBack: () -> Unit = {}) {
    Frame("screen.guide") {
        BackBar(Copy.GUIDE, onBack)
        Sub(Copy.GUIDE_SUB)
        Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState())) {
            Column(Modifier.fillMaxWidth().padding(vertical = 4.dp)) {
                Copy.GUIDE_ROWS.forEachIndexed { index, (title, text) -> Divided(index > 0) { ListRow("${index + 1} · $title", text) } }
            }
            Note(Copy.GUIDE_NOTE, BaupilotIcon.Info, warn = true, modifier = Modifier.padding(horizontal = 16.dp))
        }
    }
}

/** A trade with its documents for „Nach Gewerk“; [target] is `null` for the documents without a trade. */
class TradeDocuments(val name: String, val target: AppRoute?, val documents: List<Document>) {
    class Document(val title: String, val sub: String, val target: AppRoute?)
}

/** M10 N8 „Nach Gewerk“ (AndDokumenteNachGewerk.dc.html): documents grouped by trade. */
@Composable
fun DocumentsByTradeScreen(
    onBack: () -> Unit = {},
    /** Live: the project's trades with their documents; `null` keeps the prototype's sample. */
    live: List<TradeDocuments>? = null,
    onOpen: (AppRoute) -> Unit = {},
) {
    Frame("screen.documents.bytrade") {
        BackBar(Copy.BY_TRADE, onBack)
        if (live != null) {
            val count = live.sumOf { it.documents.size }
            val trades = live.count { it.target != null }
            Sub("$count ${if (count == 1) "Dokument" else "Dokumente"} in $trades ${if (trades == 1) "Gewerk" else "Gewerken"}")
            Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState())) {
                live.forEachIndexed { index, group ->
                    Divided(index > 0) {
                        BaupilotListItem(
                            title = group.name, titleWeight = 500, titleColor = Tokens.primary,
                            subtitle = if (group.documents.isEmpty()) stringResource(R.string.m10_lists_keine_dokumente) else null,
                            minHeight = ListItemHeight.H48, onClick = group.target?.let { route -> { onOpen(route) } },
                            modifier = Modifier.testTag("bytrade.$index"),
                        )
                        group.documents.forEach { document ->
                            BaupilotListItem(
                                title = document.title, subtitle = document.sub,
                                leading = Leading.Avatar.icon(BaupilotIcon.Document, Tokens.primaryContainer, Tokens.onPrimaryContainer),
                                onClick = document.target?.let { route -> { onOpen(route) } },
                            )
                        }
                    }
                }
            }
            return@Frame
        }
        Sub(Copy.BY_TRADE_SUB)
        Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState())) {
            Copy.BY_TRADE_GROUPS.forEach { group ->
                Column(Modifier.fillMaxWidth().background(Tokens.divider.color()).padding(top = 1.dp).background(Tokens.bg.color()).padding(vertical = 4.dp)) {
                    Row(
                        // The 48 high link with margin -12 makes the header line 24 high (AndDokumenteNachGewerk).
                        Modifier.fillMaxWidth().padding(start = 16.dp, end = 16.dp, top = 8.dp, bottom = 4.dp).heightIn(min = 24.dp),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        BaupilotText(text = group.title, size = 14.sp, weight = 500, color = Tokens.primary)
                        // „Alle n“ has no target yet; the prototype's 48 high link hangs 12 over the row above and below.
                        BaupilotText(text = Copy.all(group.count), size = 14.sp, weight = 500, color = Tokens.primary)
                    }
                    group.docs.forEach { (title, meta) ->
                        BaupilotListItem(
                            title = title, subtitle = meta,
                            leading = Leading.Avatar.icon(BaupilotIcon.Document, Tokens.primaryContainer, Tokens.onPrimaryContainer),
                            minHeight = ListItemHeight.H48, modifier = Modifier.padding(vertical = 8.dp),
                        )
                    }
                }
            }
        }
    }
}

/** M10 N9: the overflow menu of a trade (AndGewerkMenue.dc.html), drawn over the Gewerk screen. */
@Composable
fun TradeMenu(
    onDates: () -> Unit,
    onFirm: () -> Unit,
    onDismiss: () -> Unit,
    onDelete: (() -> Unit)? = null,
    /** docs/gewerk-erledigt.md: „Als erledigt markieren“, or „Wieder öffnen“ when [done]. */
    onDone: (() -> Unit)? = null,
    done: Boolean = false,
    /** docs/eigenleistung.md: „Als Eigenleistung markieren“, or „Eigenleistung bearbeiten“ when [self]. */
    onSelf: (() -> Unit)? = null,
    self: Boolean = false,
    /** docs/haus-fragen.md: „Als optional markieren“, or „Fest einplanen“ when [optional]. */
    onOptional: (() -> Unit)? = null,
    optional: Boolean = false,
    /**
     * docs/ux-review-rollen.md RO-24c: false hides the entries only the lead roles may use; since decision G
     * (docs/ux-review-2-demo.md DM-6) that is every entry, so the shell does not open the menu for them at all.
     */
    lead: Boolean = true,
    /** docs/ux-review-3.md UX3-2: „Behobene Mängel als PDF“ before „Gewerk löschen“ while the trade has a fixed defect. */
    report: Boolean = false,
    onReport: (() -> Unit)? = null,
    /** docs/ux-review-4.md UX4-A: a trade „über Hausanbieter“: „Hausanbieter bearbeiten“ instead of „Firma hinzufügen“. */
    provider: Boolean = false,
) {
    Box(Modifier.fillMaxSize().background(Tokens.scrim.color()).clickable(onClick = onDismiss).testTag("trade.menu")) {
        Column(
            Modifier.align(Alignment.TopEnd).padding(top = 88.dp, end = 12.dp).width(240.dp)
                .shadow(6.dp, RoundedCornerShape(4.dp))
                .background(Tokens.surfaceContainer.color(), RoundedCornerShape(4.dp))
                .padding(vertical = 8.dp),
        ) {
            if (lead) {
                MenuItem(if (done) Copy.MENU_REOPEN else Copy.MENU_DONE, BaupilotIcon.Check, Tokens.text, "trade.menu.done", onDone)
                MenuItem(if (self) Copy.MENU_SELF_EDIT else Copy.MENU_SELF, BaupilotIcon.Wrench, Tokens.text, "trade.menu.self", onSelf)
                MenuItem(if (optional) Copy.MENU_FIXED else Copy.MENU_OPTIONAL, BaupilotIcon.CircleDashed, Tokens.text, "trade.menu.optional", onOptional)
                MenuItem(Copy.MENU_DATES, BaupilotIcon.Calendar, Tokens.text, "trade.menu.dates", onDates)
            }
            if (lead) MenuItem(if (provider) Copy.MENU_PROVIDER else Copy.MENU_FIRM, BaupilotIcon.Building, Tokens.text, "trade.menu.firm", onFirm)
            if (report) MenuItem(stringResource(R.string.m10_lists_menu_report), BaupilotIcon.Document, Tokens.text, "trade.menu.report", onReport)
            if (lead) MenuItem(Copy.MENU_DELETE, BaupilotIcon.Trash, Tokens.error, "trade.menu.delete", onDelete)
        }
    }
}

/** docs/gewerk-erledigt.md „Plan anpassen“ (AndPlanAnpassen.dc.html): an M3 dialog over the Gewerk screen. */
@Composable
fun PlanDialog(title: String, body: String, keep: String, move: String, onKeep: () -> Unit, onMove: (() -> Unit)?) {
    // An alert dialog: only its buttons close it.
    Box(Modifier.fillMaxSize().background(Tokens.scrim.color()).testTag("trade.replan")) {
        Column(
            Modifier.align(Alignment.Center).padding(horizontal = 39.dp).fillMaxWidth()
                .background(Tokens.surfaceContainerHigh.color(), RoundedCornerShape(28.dp))
                .semantics { paneTitle = title }
                .padding(24.dp),
        ) {
            BaupilotText(text = title, size = 24.sp, lineHeight = 32.sp, color = Tokens.text)
            BaupilotText(text = body, size = 14.sp, lineHeight = 20.sp, color = Tokens.muted, modifier = Modifier.padding(top = 16.dp))
            Row(
                Modifier.fillMaxWidth().padding(top = 24.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp, Alignment.End),
            ) {
                TextButton(keep, Modifier.testTag("trade.replan.keep"), size = TextButtonSize.Compact40, onClick = onKeep)
                TextButton(move, Modifier.testTag("trade.replan.move"), size = TextButtonSize.Compact40, onClick = onMove)
            }
        }
    }
}

@Composable
private fun MenuItem(label: String, icon: BaupilotIcon, color: de.baupilot.designsystem.ColorToken, tag: String, onClick: (() -> Unit)?) {
    Row(
        Modifier.fillMaxWidth().heightIn(min = 48.dp).then(if (onClick != null) Modifier.clickable(onClick = onClick) else Modifier)
            .padding(horizontal = 12.dp).testTag(tag),
        horizontalArrangement = Arrangement.spacedBy(12.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Icon(icon, 24.dp, color.color())
        BaupilotText(text = label, size = 14.sp, color = color)
    }
}

/** M10 N9 „Termine bearbeiten“ (AndTermineBearbeiten.dc.html). */
@Composable
fun TradeDatesScreen(
    onClose: () -> Unit = {},
    /** Live: the stored dates („dd.MM.yyyy“, empty for none) and switches; `null` keeps the prototype's sample. */
    initial: Pair<List<String>, List<Boolean>>? = null,
    title: String = Copy.DATES_TITLE,
    onSave: ((dates: List<String>, schedule: Boolean, remind: Boolean) -> Unit)? = null,
) {
    val sampleDates = Copy.DATES.map { it.second }
    val values = remember(initial) { mutableStateListOf(*(initial?.first ?: sampleDates).toTypedArray()) }
    val switches = remember(initial) { mutableStateListOf(*(initial?.second ?: listOf(true, true)).toTypedArray()) }
    Frame("screen.trade.dates") {
        BaupilotTopAppBar(
            title = title, padding = BarPadding.Modal, navigation = Nav.Close(onClick = onClose),
            actions = listOf(
                Action.Text(
                    Copy.SAVE, testTag = "trade.dates.save",
                    onClick = onSave?.let { save -> { save(values.toList(), switches[0], switches[1]) } },
                ),
            ),
        )
        Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState())) {
            Column(Modifier.padding(start = 16.dp, end = 16.dp, top = 8.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
                Copy.DATES.forEachIndexed { index, (label, _) ->
                    BaupilotDateField(
                        label, values[index], { values[index] = it }, "trade.dates.$index",
                        Modifier.fillMaxWidth().padding(top = 8.dp), optional = true,
                    )
                }
            }
            Column(Modifier.fillMaxWidth().padding(vertical = 4.dp)) {
                listOf(Copy.DATES_SCHEDULE, Copy.DATES_REMIND).forEachIndexed { index, label ->
                    ListRow(label, null, trailing = Trailing.Switch {
                        BaupilotSwitch(checked = switches[index], contentDescription = label, onCheckedChange = { switches[index] = it })
                    })
                }
            }
            Note(Copy.DATES_NOTE, BaupilotIcon.Info, warn = true, modifier = Modifier.padding(horizontal = 16.dp))
        }
    }
}

/** M10 N9 „Firma hinzufügen“ (AndFirmaHinzufuegen.dc.html). */
@Composable
fun TradeFirmScreen(
    onClose: () -> Unit = {},
    onSave: ((name: String, email: String, phone: String, contact: String, trade: String) -> Unit)? = null,
    sample: Boolean = true,
    /** Live: the project's trades and the one the form was opened from. */
    trades: List<String> = Copy.FIRM_TRADES,
    initialTrade: Int = 0,
    /**
     * docs/ux-review-4.md UX4-A: „Hausanbieter“: the stored firm (Firma, Ansprechpartner, E-Mail, Telefon), no Gewerk
     * choice and the provider's note; [onSave] gets the trade `""`.
     */
    provider: List<String>? = null,
) {
    // Live forms start empty; the prototype's sample stays for snapshots.
    val sampleFields = provider ?: Copy.FIRM_FIELDS.map { if (sample) it.second else "" }
    val values = remember { mutableStateListOf(*sampleFields.toTypedArray()) }
    var trade by rememberSaveable { mutableIntStateOf(initialTrade) }
    // FB-18: the name is required, an e-mail address optional but checked (RootActions.addFirmWith).
    val checks = rememberFieldChecks(Copy.FIRM_FIELDS.size)
    fun errors() = listOf(FieldRules.required(values[0], FieldRules.FIRM_NAME), null, FieldRules.email(values[2], optional = true), null)
    Frame("screen.trade.firm") {
        BaupilotTopAppBar(
            title = if (provider != null) Copy.PROVIDER_TITLE else Copy.FIRM_TITLE, padding = BarPadding.Modal, navigation = Nav.Close(onClick = onClose),
            actions = listOf(
                Action.Text(
                    Copy.SAVE, testTag = "trade.firm.save",
                    onClick = onSave?.let { save ->
                        { if (checks.submit(errors())) save(values[0], values[2], values[3], values[1], if (provider != null) "" else trades[trade]) }
                    },
                ),
            ),
        )
        Body(Modifier.weight(1f)) {
            val errors = errors()
            Copy.FIRM_FIELDS.forEachIndexed { index, (label, _) ->
                Field(
                    label, values[index], { values[index] = it }, "trade.firm.$index",
                    required = index == 0, error = checks.shown(index, errors[index]), check = checks.field(index),
                )
            }
            if (provider == null) Chips(Copy.FIRM_TRADE, trades, trade) { trade = it }
            Note(if (provider != null) Copy.PROVIDER_NOTE else Copy.FIRM_NOTE, BaupilotIcon.Mail)
        }
    }
}
