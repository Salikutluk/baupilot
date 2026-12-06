package de.baupilot.screens.profile

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.ColorToken
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotListItem
import de.baupilot.designsystem.components.BaupilotSwitch
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.BottomActionBar
import de.baupilot.designsystem.components.ButtonSize
import de.baupilot.designsystem.components.FilledButton
import de.baupilot.designsystem.components.FilledContainer
import de.baupilot.designsystem.components.InfoCallout
import de.baupilot.designsystem.components.Leading
import de.baupilot.designsystem.components.ListItemHeight
import de.baupilot.designsystem.components.Nav
import de.baupilot.designsystem.components.SectionHeader
import de.baupilot.designsystem.components.SectionHeaderStyle
import de.baupilot.designsystem.components.Trailing
import de.baupilot.screens.ScreenCopy.Einstellungen as Copy

/** M10 prototypes: list subtitles at `line-height: 1.35` (14 sp). */
internal val M10_SUB_LINE_HEIGHT = 18.9.sp

/** M10 N4: the settings pages (AndKonto, AndBenachrichtigungen, AndDatenexport, AndHilfe .dc.html). */
enum class SettingsPage(val tag: String) { Account("account"), Notifications("notifications"), Export("export"), Help("help") }

/** One row of a settings section: icon 22 `muted` (or [color]), title 16, optional subtitle 14 `muted`, optional switch. */
private class Row(
    val title: String,
    val sub: String? = null,
    val icon: BaupilotIcon? = null,
    val color: ColorToken = Tokens.text,
    val switch: Boolean? = null,
    val onClick: (() -> Unit)? = null,
)

@Composable
fun SettingsScreen(
    page: SettingsPage,
    onBack: () -> Unit = {},
    onAction: (SettingsPage) -> Unit = {},
    onPassword: (() -> Unit)? = null,
    onDeleteAccount: (() -> Unit)? = null,
) {
    val title = when (page) {
        SettingsPage.Account -> Copy.KONTO
        SettingsPage.Notifications -> Copy.NOTIFY
        SettingsPage.Export -> Copy.EXPORT
        SettingsPage.Help -> Copy.HELP
    }
    Box(Modifier.fillMaxSize().background(Tokens.bg.color()).testTag("screen.settings.${page.tag}")) {
        Column(Modifier.fillMaxSize()) {
            BaupilotTopAppBar(title = title, padding = BarPadding.Nav, navigation = Nav.Back(onClick = onBack))
            Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState())) {
                when (page) {
                    SettingsPage.Account -> Account(onPassword, onDeleteAccount)
                    SettingsPage.Notifications -> Notifications()
                    SettingsPage.Export -> Export()
                    SettingsPage.Help -> Help()
                }
            }
            if (page == SettingsPage.Export) {
                BottomActionBar {
                    FilledButton(
                        Copy.EXPORT_ACTION, ButtonSize.Regular, FilledContainer.Primary,
                        Modifier.weight(1f).testTag("settings.export.zip"), onClick = { onAction(page) },
                    )
                }
            }
        }
    }
}

@Composable
private fun Section(title: String?, rows: List<Row>) {
    Column(Modifier.fillMaxWidth().padding(vertical = 4.dp)) {
        if (title != null) SectionHeader(title, SectionHeaderStyle.Settings)
        val switches = remember { mutableStateListOf(*rows.map { it.switch == true }.toTypedArray()) }
        rows.forEachIndexed { index, row ->
            BaupilotListItem(
                title = row.title,
                subtitle = row.sub,
                leading = row.icon?.let { Leading.Icon(it, if (row.color == Tokens.text) Tokens.muted else row.color) },
                trailing = row.switch?.let {
                    Trailing.Switch {
                        BaupilotSwitch(
                            checked = switches[index],
                            contentDescription = row.title,
                            onCheckedChange = { on -> switches[index] = on },
                        )
                    }
                },
                minHeight = ListItemHeight.H40,
                subtitleLineHeight = M10_SUB_LINE_HEIGHT,
                modifier = Modifier.padding(vertical = 8.dp),
                titleColor = row.color,
                onClick = row.onClick,
            )
        }
    }
}

@Composable
private fun Note(text: String, padding: PaddingValues) {
    BaupilotText(text = text, size = 14.sp, color = Tokens.muted, lineHeight = 20.sp, modifier = Modifier.padding(padding))
}

@Composable
private fun ColumnScope.Account(onPassword: (() -> Unit)?, onDelete: (() -> Unit)?) {
    Section(
        Copy.KONTO_LOGIN,
        listOf(
            Row(Copy.KONTO_EMAIL, "max@beispiel.de", BaupilotIcon.Mail),
            Row(Copy.KONTO_PASSWORD, icon = BaupilotIcon.Padlock, onClick = onPassword),
            Row(Copy.KONTO_GOOGLE, Copy.KONTO_GOOGLE_SUB, BaupilotIcon.Clock),
        ),
    )
    Section(null, listOf(Row(Copy.KONTO_DELETE, icon = BaupilotIcon.Trash, color = Tokens.error, onClick = onDelete)))
    Note(Copy.KONTO_NOTE, PaddingValues(horizontal = 16.dp))
}

@Composable
private fun ColumnScope.Notifications() {
    Section(
        Copy.NOTIFY_DEADLINES,
        listOf(
            Row(Copy.NOTIFY_DATES, Copy.NOTIFY_DATES_SUB, switch = true),
            Row(Copy.NOTIFY_LEAD, Copy.NOTIFY_LEAD_SUB),
            Row(Copy.NOTIFY_DEFECTS, switch = true),
        ),
    )
    Section(
        Copy.NOTIFY_PROJECT,
        listOf(
            Row(Copy.NOTIFY_DOCS, switch = true),
            Row(Copy.NOTIFY_OFFERS, switch = true),
            Row(Copy.NOTIFY_WEEKLY, Copy.NOTIFY_WEEKLY_SUB, switch = false),
        ),
    )
    Note(Copy.NOTIFY_NOTE, PaddingValues(horizontal = 16.dp, vertical = 8.dp))
}

@Composable
private fun ColumnScope.Export() {
    BaupilotText(
        text = Copy.EXPORT_PROJECT, size = 14.sp, color = Tokens.muted,
        modifier = Modifier.padding(start = 16.dp, end = 16.dp, bottom = 8.dp),
    )
    Section(Copy.EXPORT_PARTS, Copy.EXPORT_ROWS.map { (title, sub, icon) -> Row(title, sub, icon) })
    InfoCallout(
        text = Copy.EXPORT_NOTE,
        icon = BaupilotIcon.Archive,
        container = Tokens.infoBg,
        content = Tokens.infoFg,
        contentPadding = PaddingValues(16.dp),
        modifier = Modifier.padding(horizontal = 16.dp, vertical = 8.dp),
    )
}

@Composable
private fun ColumnScope.Help() {
    Section(
        null,
        listOf(
            Row(Copy.HELP_GUIDES, icon = BaupilotIcon.Book),
            Row(Copy.HELP_FAQ, icon = BaupilotIcon.HelpCircle),
            Row(Copy.HELP_CONTACT, Copy.HELP_CONTACT_SUB, BaupilotIcon.Mail),
        ),
    )
    Section(
        Copy.HELP_LEGAL,
        listOf(Row(Copy.HELP_PRIVACY, icon = BaupilotIcon.Shield), Row(Copy.HELP_IMPRINT, icon = BaupilotIcon.Info)),
    )
    Note(Copy.HELP_NOTE, PaddingValues(horizontal = 16.dp, vertical = 8.dp))
}
