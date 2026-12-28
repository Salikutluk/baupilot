package de.baupilot.screens.profile

import androidx.compose.foundation.clickable
import androidx.compose.ui.layout.layout
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.saveable.listSaver
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.snapshots.SnapshotStateList
import androidx.compose.runtime.toMutableStateList
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.app.ProfileModel
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.AvatarSize
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotAvatar
import de.baupilot.designsystem.components.rememberPhoto
import de.baupilot.designsystem.components.BaupilotListItem
import de.baupilot.designsystem.components.BaupilotSwitch
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.Leading
import de.baupilot.designsystem.components.Nav
import de.baupilot.designsystem.components.ListItemHeight
import de.baupilot.designsystem.components.SectionHeader
import de.baupilot.designsystem.components.SectionHeaderStyle
import de.baupilot.designsystem.components.TitleStyle
import de.baupilot.designsystem.components.TonalButton
import de.baupilot.designsystem.components.Trailing
import de.baupilot.screens.ScreenCopy

/** Flat row index of "Abmelden" (ScreenCopy.kt:175-186): the only row that raises `onSignOut`. */
private const val SIGN_OUT_ROW = 7

/** M10 A-P3: „Design“ in the App group. */
private const val DESIGN_ROW = 5

/** M10 A-P1: „Daten exportieren“ in the App group. */
private const val EXPORT_ROW = 6

private val TOGGLE_SAVER = listSaver<SnapshotStateList<Boolean>, Boolean>(
    save = { it.toList() },
    restore = { it.toMutableStateList() },
)

/**
 * Profil (AndProfil.dc.html): title bar with back arrow (NV-8), profile row and three settings sections. The switches flip local,
 * non-persisted state (D16); the settings rows and "Bearbeiten" have no action; only row 6, "Abmelden", raises [onSignOut].
 */
@Composable
fun ProfileScreen(
    model: ProfileModel,
    /** docs/ux-review-2-navigation.md NV-8: pushed from the avatar, the back arrow closes it. */
    onBack: (() -> Unit)? = null,
    onSignOut: () -> Unit = {},
    onToggle: (key: String, on: Boolean) -> Unit = { _, _ -> },
    onEdit: (() -> Unit)? = null,
    onProject: (() -> Unit)? = null,
    onMembers: (() -> Unit)? = null,
    onNotifications: (() -> Unit)? = null,
    onExport: (() -> Unit)? = null,
    onDesign: (() -> Unit)? = null,
    onHouseQuestions: (() -> Unit)? = null,
    /** docs/ux-review-feedback.md FB-17a: „Zuletzt synchronisiert …“ under the list; null in the demo. */
    syncLine: String? = null,
) {
    // Keyed by the flat row index; starts from the fixture's `checked` value and survives tab switches and
    // activity recreation (M1).
    val toggles = rememberSaveable(saver = TOGGLE_SAVER) {
        model.groups.flatMap { it.rows }.map { it.isToggle && it.checked == true }.toMutableStateList()
    }
    Box(Modifier.fillMaxSize().background(Tokens.bg.color()).testTag("screen.profile")) {
        Column(Modifier.fillMaxSize()) {
            BaupilotTopAppBar(
                title = ScreenCopy.Profil.TITLE,
                padding = BarPadding.Nav,
                navigation = Nav.Back(onClick = onBack),
                titleStyle = TitleStyle.Large,
            )
            Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState())) {
                ProfileRow(model, onEdit)
                var index = 0
                model.groups.forEach { group ->
                    Column(
                        Modifier
                            .fillMaxWidth()
                            .background(Tokens.divider.color())
                            .padding(top = 1.dp)
                            .background(Tokens.bg.color())
                            .padding(vertical = 4.dp),
                    ) {
                        val link = group.link
                        if (link != null) {
                            HeaderWithLink(group.title, link, onNotifications)
                        } else {
                            SectionHeader(group.title, SectionHeaderStyle.Settings)
                        }
                        group.rows.forEach { row ->
                            val position = index++
                            val signOut = row.label == ScreenCopy.Profil.SIGN_OUT
                            BaupilotListItem(
                                title = row.label,
                                subtitle = row.sub?.takeIf { it.isNotEmpty() },
                                leading = Leading.Icon(
                                    ScreenCopy.Profil.ROW_ICONS[position],
                                    if (signOut) Tokens.error else Tokens.muted,
                                ),
                                trailing = if (row.isToggle) {
                                    Trailing.Switch {
                                        BaupilotSwitch(
                                            checked = toggles[position],
                                            contentDescription = row.label,
                                            modifier = Modifier.testTag("profile.switch.$position"),
                                            onCheckedChange = { on ->
                                                toggles[position] = on
                                                row.prefKey?.let { onToggle(it, on) }
                                            },
                                        )
                                    }
                                } else {
                                    null
                                },
                                minHeight = ListItemHeight.H56,
                                titleColor = if (signOut) Tokens.error else Tokens.text,
                                // M10 N3: the project row switches the project, "Beteiligte" invites.
                                onClick = when (position) {
                                    SIGN_OUT_ROW -> onSignOut
                                    0 -> onProject
                                    1 -> onMembers
                                    EXPORT_ROW -> onExport
                                    DESIGN_ROW -> onDesign
                                    else -> null
                                },
                                modifier = if (row.isToggle) Modifier else Modifier.testTag("ph.Profil.row.$position"),
                            )
                        }
                        // docs/ux-review-onboarding.md OB-35c: in a real project's group, after its rows (never in the demo).
                        if (onHouseQuestions != null && group.title == ScreenCopy.RealProject.PROFILE_GROUP) {
                            BaupilotListItem(
                                title = ScreenCopy.HouseQuestions.PROFILE_ROW,
                                leading = Leading.Icon(BaupilotIcon.Calendar, Tokens.muted),
                                minHeight = ListItemHeight.H56,
                                titleColor = Tokens.text,
                                onClick = onHouseQuestions,
                                modifier = Modifier.testTag("profile.house"),
                            )
                        }
                    }
                }
                if (syncLine != null) {
                    BaupilotText(
                        // Bottom 96: clear of the navigation bar (80) when the list scrolls to its end.
                        text = syncLine, size = 12.sp, color = Tokens.muted,
                        modifier = Modifier.padding(start = 16.dp, end = 16.dp, top = 12.dp, bottom = 96.dp).testTag("profile.sync"),
                    )
                }
            }
        }
    }
}

/**
 * M10 A-P1: the settings header with a text link at the end (AndProfil.dc.html `h2` with „Alle“). The link's touch box
 * is 48 high and centred on the header line (`margin: -12px 0`), so the header keeps its height.
 */
@Composable
private fun HeaderWithLink(title: String, link: String, onClick: (() -> Unit)?) {
    Row(
        Modifier.fillMaxWidth().padding(start = 16.dp, top = 12.dp, end = 16.dp, bottom = 4.dp),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        BaupilotText(text = title, size = 14.sp, weight = 500, color = Tokens.primary)
        Box(
            Modifier
                .layout { measurable, constraints ->
                    // Zero height in the row: the 48 box is centred on the header line and adds nothing to it.
                    val placeable = measurable.measure(constraints.copy(minHeight = 0))
                    layout(placeable.width, 0) { placeable.place(0, -placeable.height / 2) }
                }
                .heightIn(min = 48.dp)
                .then(if (onClick != null) Modifier.clickable(onClick = onClick) else Modifier)
                .testTag("profile.notifications.all"),
            contentAlignment = Alignment.Center,
        ) {
            BaupilotText(text = link, size = 14.sp, weight = 500, color = Tokens.primary)
        }
    }
}

@Composable
private fun ProfileRow(model: ProfileModel, onEdit: (() -> Unit)?) {
    Row(
        modifier = Modifier.fillMaxWidth().heightIn(min = 80.dp).padding(horizontal = 16.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        BaupilotAvatar(
            model.initials, AvatarSize.S56, Tokens.primaryContainer, Tokens.onPrimaryContainer,
            photo = rememberPhoto(model.photo, model.photoStamp),
        )
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            BaupilotText(text = model.name, size = 18.sp, color = Tokens.text)
            BaupilotText(
                text = model.email,
                size = 14.sp,
                color = Tokens.muted,
            )
        }
        // M10 N4: "Bearbeiten" opens "Profil bearbeiten".
        TonalButton(ScreenCopy.Profil.EDIT, Modifier.testTag("ph.Profil.card"), onClick = onEdit)
    }
}
