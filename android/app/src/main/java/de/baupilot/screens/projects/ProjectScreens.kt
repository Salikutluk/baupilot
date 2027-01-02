package de.baupilot.screens.projects

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.ui.draw.clip
import androidx.compose.ui.layout.layout
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.paneTitle
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.screens.MonthYearDialog
import de.baupilot.screens.PickerField
import de.baupilot.R
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Icon
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.Action
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotListItem
import de.baupilot.designsystem.components.BaupilotOutlinedTextField
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.BottomActionBar
import de.baupilot.designsystem.components.ButtonSize
import de.baupilot.designsystem.components.FilledButton
import de.baupilot.designsystem.components.FilledContainer
import de.baupilot.designsystem.components.FilterChip
import de.baupilot.designsystem.components.InfoCallout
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
import de.baupilot.designsystem.components.rememberFieldChecks
import de.baupilot.screens.FieldRules
import de.baupilot.screens.ScreenCopy.Projekte as Copy
import de.baupilot.screens.ScreenCopy.FirstRun
import de.baupilot.screens.profile.M10_SUB_LINE_HEIGHT

/**
 * M10 N3 „Bauvorhaben anlegen“ (AndProjektAnlegen.dc.html): close bar, the three outlined fields, the Bauweise chips,
 * the note and „Bauvorhaben anlegen“. Creating the project needs the per-project teams of S1 (offener Punkt).
 */
@Composable
fun ProjectCreateScreen(
    onClose: () -> Unit = {},
    onCreate: ((name: String, address: String, start: String, construction: String) -> Unit)? = null,
    sample: Boolean = true,
) {
    var name by rememberSaveable { mutableStateOf(if (sample) Copy.NAME_VALUE else "") }
    var address by rememberSaveable { mutableStateOf(if (sample) Copy.ADDRESS_VALUE else "") }
    var start by rememberSaveable { mutableStateOf(if (sample) Copy.START_VALUE else "") }
    var build by rememberSaveable { mutableIntStateOf(0) }
    // FB-18: only the name is required (RootActions.createProject).
    val checks = rememberFieldChecks(1)
    fun errors() = listOf(FieldRules.required(name, FieldRules.PROJECT_NAME))
    Frame("screen.project.new") {
        BaupilotTopAppBar(title = Copy.CREATE_TITLE, padding = BarPadding.Modal, navigation = Nav.Close(onClick = onClose))
        Body(Modifier.weight(1f)) {
            Field(Copy.NAME, name, { name = it }, "project.new.name", required = true, error = checks.shown(0, errors()[0]), check = checks.field(0))
            Field(Copy.ADDRESS, address, { address = it }, "project.new.address")
            // UX-5: month and year from a dialog, kept as „März 2026“ (AppData.month reads it).
            PickerField(Copy.START, start, "project.new.start", Modifier.fillMaxWidth().padding(top = 8.dp)) { close ->
                val now = java.time.YearMonth.now()
                MonthYearDialog(
                    title = Copy.START, months = Copy.MONTHS, initial = de.baupilot.app.RealProject.month(start),
                    fallback = now.year * 12 + now.monthValue - 1, optional = true, onValue = { start = it }, onClose = close,
                )
            }
            Chips(Copy.BUILD, Copy.BUILD_OPTIONS, build) { build = it }
            Note(Copy.CREATE_NOTE, BaupilotIcon.Info)
        }
        Bar(
            Copy.CREATE_TITLE, "project.new.create",
            onCreate?.let { create -> { if (checks.submit(errors())) create(name, address, start, Copy.BUILD_OPTIONS[build]) } },
        )
    }
}

/** One row of „Bauvorhaben wechseln“ (S1): the project's title, „<Rolle> · Baubeginn …“ and whether it is the active one. */
data class ProjectRowModel(val id: String, val title: String, val subtitle: String, val active: Boolean)

/** One member of „Beteiligte einladen“ (S1); [pending] until the invitation is accepted. */
data class MemberRowModel(
    val title: String,
    val subtitle: String,
    val pending: Boolean,
    /** An open invitation for who may invite: its choices (change, send again, withdraw). */
    val onClick: (() -> Unit)? = null,
)

/** „Einladung ändern“: the open invitation „Senden“ replaces, and the form's e-mail and role index. */
data class InviteEdit(val membershipId: String, val email: String, val role: Int)

/**
 * M10 N3 „Bauvorhaben wechseln“ as the sheet of docs/ux-review-2-navigation.md NV-7/NV-7a (AndProjektWechseln.dc.html):
 * scrim 0.32 over the screen below, `surfaceContainerLow` with radius 28 and drag handle, own projects (active one ticked),
 * „Neues Bauvorhaben anlegen“ as their last row, then the invitations. The scrim and system back close it ([onDismiss]).
 */
@Composable
fun ProjectsSheet(
    onDismiss: () -> Unit = {},
    onNew: (() -> Unit)? = null,
    projects: List<ProjectRowModel>? = null,
    onOpen: ((String) -> Unit)? = null,
    /** docs/ux-review-2-erster-start.md ES-7: the example mode: only the example project, „Eigenes Bauvorhaben anlegen“ ([onNew]). */
    example: Boolean = false,
) {
    // `null`: the prototype's content (snapshots); a live list has no invitation section (invitations come by e-mail).
    val rows = if (example) {
        listOf(ProjectRowModel("example", FirstRun.SHEET_TITLE, FirstRun.SHEET_ROW_SUB, true))
    } else {
        projects ?: Copy.PROJECTS.mapIndexed { index, (title, sub) -> ProjectRowModel("sample-$index", title, sub, index == 0) }
    }
    val sheetLabel = Copy.SHEET_LABEL
    Box(Modifier.fillMaxSize().testTag("projects.sheet")) {
        Box(Modifier.fillMaxSize().background(Tokens.scrim.color()).pointerInput(onDismiss) { detectTapGestures { onDismiss() } })
        Column(
            Modifier.align(Alignment.BottomCenter).padding(top = SHEET_TOP_GAP).fillMaxWidth()
                .background(Tokens.surfaceContainerLow.color(), RoundedCornerShape(topStart = 28.dp, topEnd = 28.dp))
                .pointerInput(Unit) { detectTapGestures { } }
                .semantics { paneTitle = sheetLabel }
                .verticalScroll(rememberScrollState())
                .padding(bottom = 24.dp),
        ) {
            Box(
                Modifier.align(Alignment.CenterHorizontally).padding(top = 22.dp, bottom = 14.dp).width(32.dp).height(4.dp)
                    .background(Tokens.outline.color(), RoundedCornerShape(2.dp)),
            )
            Column(Modifier.padding(start = 24.dp, end = 24.dp, bottom = 8.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                BaupilotText(text = Copy.LIST_TITLE, size = 22.sp, lineHeight = 28.sp, color = Tokens.text, modifier = Modifier.semantics { heading() })
                BaupilotText(text = if (example) FirstRun.SHEET_SUB else Copy.count(rows.size), size = 14.sp, color = Tokens.muted)
            }
            if (!example) SheetHeader(Copy.MINE)
            rows.forEachIndexed { index, row ->
                Divided(index > 0) {
                    BaupilotListItem(
                        title = row.title, subtitle = row.subtitle, leading = Leading.Icon(BaupilotIcon.Home),
                        trailing = if (row.active) Trailing.Switch { Icon(BaupilotIcon.CheckW22, 24.dp, Tokens.primary.color()) } else null,
                        minHeight = ListItemHeight.H40,
                        horizontalPadding = 24.dp,
                        subtitleLineHeight = M10_SUB_LINE_HEIGHT,
                        modifier = Modifier.padding(vertical = 8.dp).testTag("projects.row.$index")
                            .then(if (row.active) Modifier.semantics { selected = true } else Modifier),
                        onClick = onOpen?.let { open -> { open(row.id) } },
                    )
                }
            }
            Divided(true) {
                Row(
                    Modifier.fillMaxWidth().heightIn(min = 56.dp).testTag("projects.new")
                        .then(if (onNew != null) Modifier.clickable(role = Role.Button, onClick = onNew) else Modifier)
                        .padding(horizontal = 24.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(16.dp),
                ) {
                    Icon(BaupilotIcon.PlusW22, 22.dp, Tokens.primary.color())
                    BaupilotText(text = if (example) FirstRun.CREATE_OWN else Copy.NEW, size = 16.sp, weight = 500, color = Tokens.primary)
                }
            }
            if (projects == null && !example) {
                SheetHeader(Copy.INVITES)
                BaupilotListItem(
                    title = Copy.INVITE_PROJECT, subtitle = Copy.INVITE_SUB, leading = Leading.Icon(BaupilotIcon.Mail),
                    trailing = Trailing.Switch { StatusChip(Copy.ACCEPT, StatusChipColors.Running, StatusChipSize.Auto) },
                    minHeight = ListItemHeight.H40,
                    horizontalPadding = 24.dp,
                    subtitleLineHeight = M10_SUB_LINE_HEIGHT,
                    modifier = Modifier.padding(vertical = 8.dp),
                )
            }
        }
    }
}

/** The sheet keeps at least this much of the screen below visible. */
private val SHEET_TOP_GAP = 72.dp

/** h2 of the sheet: padding 12 24 4, 14 / 500 `primary`. */
@Composable
private fun SheetHeader(text: String) {
    BaupilotText(
        text = text, size = 14.sp, weight = 500, color = Tokens.primary,
        modifier = Modifier.padding(start = 24.dp, end = 24.dp, top = 12.dp, bottom = 4.dp).semantics { heading() },
    )
}

/** M10 N3 „Beteiligte einladen“ (AndMitgliedEinladen.dc.html): e-mail, role chips, note and the members. */
@Composable
fun InviteScreen(
    onClose: () -> Unit = {},
    onSend: ((email: String, roleIndex: Int) -> Unit)? = null,
    members: List<MemberRowModel>? = null,
    membersTitle: String = Copy.MEMBERS,
    /** docs/ux-review-rollen.md RO-24d: not the project's creator; the line replaces e-mail, role, note and „Senden“. */
    inviteLocked: String? = null,
    /** „Einladung ändern“: fills the form; back to `null` (the invitation was replaced) empties it again. */
    editing: InviteEdit? = null,
) {
    var email by rememberSaveable { mutableStateOf(if (members == null) Copy.EMAIL_VALUE else "") }
    var role by rememberSaveable { mutableIntStateOf(if (members == null) 1 else 2) }
    var edited by remember { mutableStateOf<InviteEdit?>(null) }
    LaunchedEffect(editing) {
        if (editing != null) {
            email = editing.email
            role = editing.role
        } else if (edited != null) {
            email = ""
            role = 2
        }
        edited = editing
    }
    // `null`: the prototype's content (snapshots).
    val rows = members ?: Copy.MEMBER_ROWS.mapIndexed { index, (title, sub, _) -> MemberRowModel(title, sub, index == Copy.MEMBER_ROWS.lastIndex) }
    val icons = if (members == null) Copy.MEMBER_ROWS.map { it.third } else rows.map { if (it.pending) BaupilotIcon.Mail else BaupilotIcon.User }
    val checks = rememberFieldChecks(1)
    fun errors() = listOf(FieldRules.email(email))
    Frame("screen.project.invite") {
        BaupilotTopAppBar(
            title = Copy.INVITE_TITLE, padding = BarPadding.Modal, navigation = Nav.Close(onClick = onClose),
            actions = if (inviteLocked != null) emptyList() else listOf(
                Action.Text(Copy.SEND, testTag = "invite.send", onClick = onSend?.let { send -> { if (checks.submit(errors())) send(email, role) } }),
            ),
        )
        Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState())) {
            Column(Modifier.padding(start = 16.dp, end = 16.dp, top = 8.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
                if (inviteLocked != null) {
                    de.baupilot.designsystem.components.QuietLine(inviteLocked, Modifier.testTag("invite.locked"))
                } else {
                    Field(Copy.EMAIL, email, { email = it }, "invite.email", required = true, error = checks.shown(0, errors()[0]), check = checks.field(0))
                    Chips(Copy.ROLE, Copy.ROLES, role, below = Copy.ROLE_LINES[role]) { role = it }
                    if (editing != null) {
                        de.baupilot.designsystem.components.QuietLine(
                            stringResource(R.string.projekte_invite_replacing, editing.email), Modifier.testTag("invite.replacing"),
                        )
                    }
                    Note(Copy.INVITE_NOTE, BaupilotIcon.Mail)
                }
            }
            Column(Modifier.fillMaxWidth().padding(vertical = 4.dp)) {
                SectionHeader(membersTitle, SectionHeaderStyle.Settings)
                rows.forEachIndexed { index, row ->
                    BaupilotListItem(
                        title = row.title, subtitle = row.subtitle, leading = Leading.Icon(icons[index]),
                        trailing = if (row.pending) {
                            Trailing.Switch { StatusChip(Copy.PENDING, StatusChipColors.Warn(), StatusChipSize.Auto) }
                        } else {
                            null
                        },
                        minHeight = ListItemHeight.H40,
                        subtitleLineHeight = M10_SUB_LINE_HEIGHT,
                        // The whole 56 dp row (with its padding) is the touch target.
                        modifier = Modifier.testTag("invite.member.$index")
                            .then(row.onClick?.let { Modifier.clickable(onClick = it) } ?: Modifier)
                            .padding(vertical = 8.dp),
                    )
                }
            }
        }
    }
}

/** S4 (R26): no project yet (AndLeerzustand.dc.html). */
@Composable
fun EmptyStateScreen(
    onCreate: (() -> Unit)? = null,
    onSignOut: (() -> Unit)? = null,
    /** docs/ux-review-3.md UX3-12: „Beispiel ansehen“ opens the example mode (shown always, null without action). */
    onExample: (() -> Unit)? = null,
) {
    Frame("screen.empty") {
        Column(
            Modifier.weight(1f).fillMaxWidth().padding(start = 32.dp, end = 32.dp, top = 200.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            Box(Modifier.size(96.dp).background(Tokens.primaryContainer.color(), CircleShape), contentAlignment = Alignment.Center) {
                Icon(BaupilotIcon.House, 48.dp, Tokens.onPrimaryContainer.color())
            }
            BaupilotText(text = Copy.EMPTY_TITLE, size = 24.sp, color = Tokens.text, textAlign = TextAlign.Center)
            BaupilotText(text = Copy.EMPTY_TEXT, size = 16.sp, color = Tokens.muted, lineHeight = 24.sp, textAlign = TextAlign.Center)
            // UX3-12 (AndLeerzustand.dc.html:25): outlined 40 high, padding 0 24, radius 20; the touch area is 48 high
            // (4 above and below) without moving the layout.
            val example = de.baupilot.screens.ScreenCopy.FirstRun.EXAMPLE
            Box(
                Modifier.layout { measurable, constraints ->
                    val touch = 4.dp.roundToPx()
                    val placeable = measurable.measure(constraints)
                    layout(placeable.width, placeable.height - 2 * touch) { placeable.place(0, -touch) }
                }
                    .heightIn(min = 48.dp)
                    .clip(RoundedCornerShape(24.dp))
                    .then(if (onExample != null) Modifier.clickable(role = Role.Button, onClick = onExample) else Modifier)
                    .testTag("empty.example"),
                contentAlignment = Alignment.Center,
            ) {
                Box(
                    Modifier.height(40.dp).border(1.dp, Tokens.outline.color(), RoundedCornerShape(20.dp)).padding(horizontal = 24.dp),
                    contentAlignment = Alignment.Center,
                ) {
                    BaupilotText(text = example, size = 14.sp, weight = 500, color = Tokens.primary)
                }
            }
        }
        Column(
            Modifier.fillMaxWidth().background(Tokens.surfaceContainer.color()).padding(start = 16.dp, end = 16.dp, top = 12.dp, bottom = 24.dp),
            verticalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            FilledButton(
                Copy.CREATE_TITLE, ButtonSize.Regular, FilledContainer.Primary,
                Modifier.fillMaxWidth().testTag("empty.create"), onClick = onCreate,
            )
            TextButton(Copy.SIGN_OUT, size = TextButtonSize.Compact40, onClick = onSignOut, modifier = Modifier.fillMaxWidth().testTag("empty.signout"))
        }
    }
}

/**
 * docs/ux-review-onboarding.md OB-41a „Ihr Plan steht“ (AndPlanSteht.dc.html, screen 67, `project/new/done`): the
 * check in its circle, title and text, „Angebote für <Gewerk> einholen“ ([trade], opens its Gewerk page) and
 * „Zur Übersicht“. Without an open trade: „Alle Gewerke sind erledigt.“ and only „Zur Übersicht“.
 */
@Composable
fun PlanDoneScreen(trade: String?, onTrade: (() -> Unit)? = null, onHome: (() -> Unit)? = null) {
    val house = de.baupilot.screens.ScreenCopy.HouseQuestions
    Frame("screen.house.done") {
        Column(
            Modifier.weight(1f).fillMaxWidth().padding(start = 32.dp, end = 32.dp, top = 200.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            Box(Modifier.size(96.dp).background(Tokens.primaryContainer.color(), CircleShape), contentAlignment = Alignment.Center) {
                Icon(BaupilotIcon.Check, 48.dp, Tokens.onPrimaryContainer.color())
            }
            BaupilotText(text = house.DONE_TITLE, size = 24.sp, color = Tokens.text, textAlign = TextAlign.Center)
            BaupilotText(
                text = if (trade == null) house.DONE_ALL else house.DONE_TEXT,
                size = 16.sp, color = Tokens.muted, lineHeight = 24.sp, textAlign = TextAlign.Center,
            )
        }
        Column(
            Modifier.fillMaxWidth().background(Tokens.surfaceContainer.color()).padding(start = 16.dp, end = 16.dp, top = 12.dp, bottom = 24.dp),
            verticalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            if (trade != null) {
                FilledButton(
                    house.doneOffers(trade), ButtonSize.Regular, FilledContainer.Primary,
                    Modifier.fillMaxWidth().testTag("house.done.trade"), onClick = onTrade,
                )
            }
            TextButton(house.DONE_HOME, size = TextButtonSize.Compact40, onClick = onHome, modifier = Modifier.fillMaxWidth().testTag("house.done.home"))
        }
    }
}
