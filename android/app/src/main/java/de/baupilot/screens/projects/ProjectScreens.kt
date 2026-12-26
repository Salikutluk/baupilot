package de.baupilot.screens.projects

import androidx.compose.foundation.background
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
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.screens.MonthYearDialog
import de.baupilot.screens.PickerField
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
data class MemberRowModel(val title: String, val subtitle: String, val pending: Boolean)

/** M10 N3 „Bauvorhaben wechseln“ (AndProjektWechseln.dc.html): own projects (active one ticked) and invitations. */
@Composable
fun ProjectsScreen(
    onBack: () -> Unit = {},
    onNew: (() -> Unit)? = null,
    projects: List<ProjectRowModel>? = null,
    onOpen: ((String) -> Unit)? = null,
) {
    // `null`: the prototype's content (snapshots); a live list has no invitation section (invitations come by e-mail).
    val rows = projects ?: Copy.PROJECTS.mapIndexed { index, (title, sub) -> ProjectRowModel("sample-$index", title, sub, index == 0) }
    Frame("screen.projects") {
        BaupilotTopAppBar(title = Copy.LIST_TITLE, padding = BarPadding.Nav, navigation = Nav.Back(onClick = onBack))
        Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState())) {
            Column(Modifier.fillMaxWidth().padding(vertical = 4.dp)) {
                SectionHeader(Copy.MINE, SectionHeaderStyle.Settings)
                rows.forEachIndexed { index, row ->
                    Divided(index > 0) {
                        BaupilotListItem(
                            title = row.title, subtitle = row.subtitle, leading = Leading.Icon(BaupilotIcon.Home),
                            trailing = if (row.active) Trailing.Switch { Icon(BaupilotIcon.CheckW22, 24.dp, Tokens.primary.color()) } else null,
                            minHeight = ListItemHeight.H40,
                            subtitleLineHeight = M10_SUB_LINE_HEIGHT,
                            modifier = Modifier.padding(vertical = 8.dp).testTag("projects.row.$index"),
                            onClick = onOpen?.let { open -> { open(row.id) } },
                        )
                    }
                }
            }
            if (projects == null) {
                Column(Modifier.fillMaxWidth().padding(vertical = 4.dp)) {
                    SectionHeader(Copy.INVITES, SectionHeaderStyle.Settings)
                    BaupilotListItem(
                        title = Copy.INVITE_PROJECT, subtitle = Copy.INVITE_SUB, leading = Leading.Icon(BaupilotIcon.Mail),
                        trailing = Trailing.Switch { StatusChip(Copy.ACCEPT, StatusChipColors.Running, StatusChipSize.Auto) },
                        minHeight = ListItemHeight.H40,
                        subtitleLineHeight = M10_SUB_LINE_HEIGHT,
                        modifier = Modifier.padding(vertical = 8.dp),
                    )
                }
            }
        }
        Bar(Copy.NEW, "projects.new", onNew)
    }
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
) {
    var email by rememberSaveable { mutableStateOf(if (members == null) Copy.EMAIL_VALUE else "") }
    var role by rememberSaveable { mutableIntStateOf(if (members == null) 1 else 2) }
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
                        modifier = Modifier.padding(vertical = 8.dp),
                    )
                }
            }
        }
    }
}

/** S4 (R26): no project yet (AndLeerzustand.dc.html). */
@Composable
fun EmptyStateScreen(onCreate: (() -> Unit)? = null, onSignOut: (() -> Unit)? = null) {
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
