package de.baupilot.designsystem.components

import androidx.annotation.StringRes
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.R
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.ColorToken
import de.baupilot.designsystem.Icon
import de.baupilot.designsystem.Tokens

/** The five top-level destinations of the bottom navigation bar (UX-Review 2 NV-1: Kosten in place of Profil). */
enum class Tab(val icon: BaupilotIcon, @StringRes val label: Int) {
    Overview(BaupilotIcon.Home, R.string.nav_tab_overview),
    Schedule(BaupilotIcon.Calendar, R.string.nav_tab_schedule),
    Costs(BaupilotIcon.Euro, R.string.nav_tab_costs),
    Acceptance(BaupilotIcon.ClipboardCheck, R.string.nav_tab_acceptance),
    Documents(BaupilotIcon.Folder, R.string.nav_tab_documents),
}

/** UI-test identifier of the tab item (§5.6); the strings equal the iOS identifiers. */
private val Tab.testTag: String
    get() = when (this) {
        Tab.Overview -> "tab.home"
        Tab.Schedule -> "tab.schedule"
        Tab.Costs -> "tab.costs"
        Tab.Acceptance -> "tab.inspections"
        Tab.Documents -> "tab.documents"
    }

/** Bottom navigation: 80 high, one equal column per tab of [tabs], 56 x 32 pill behind the active icon. */
@Composable
fun BaupilotNavigationBar(
    selected: Tab,
    onSelect: (Tab) -> Unit,
    background: ColorToken = Tokens.surfaceContainer,
    pill: ColorToken = Tokens.secondaryContainer,
    activeColor: ColorToken = Tokens.text,
    inactiveColor: ColorToken = Tokens.muted,
    /** MA-21b: a tab's badge text („3“, „9+“) and the tab's accessibility label with it („Prüfungen, 3 fällig“). */
    badges: Map<Tab, Pair<String, String>> = emptyMap(),
    /** NV-2: without Kosten for a role that may not see costs (four tabs). */
    tabs: List<Tab> = Tab.entries,
) {
    baupilotNavigationBarMeasured(
        tabs = tabs,
        selected = selected,
        onSelect = onSelect,
        background = background,
        pill = pill,
        activeColor = activeColor,
        inactiveColor = inactiveColor,
        badges = badges,
    )
}

/** Same bar with layout hooks for the metric tests: [modifier] on the bar, [activePillModifier] on the pill. */
@Composable
internal fun baupilotNavigationBarMeasured(
    selected: Tab,
    onSelect: (Tab) -> Unit,
    modifier: Modifier = Modifier,
    activePillModifier: Modifier = Modifier,
    background: ColorToken = Tokens.surfaceContainer,
    pill: ColorToken = Tokens.secondaryContainer,
    activeColor: ColorToken = Tokens.text,
    inactiveColor: ColorToken = Tokens.muted,
    badges: Map<Tab, Pair<String, String>> = emptyMap(),
    tabs: List<Tab> = Tab.entries,
) {
    val mainNavigation = stringResource(R.string.nav_main)
    Row(
        modifier = modifier
            .fillMaxWidth()
            .heightIn(min = Tokens.Layout.navigationBar)
            .background(background.color())
            .padding(top = 12.dp)
            .semantics { contentDescription = de.baupilot.a11y(mainNavigation) },
    ) {
        tabs.forEach { tab ->
            val active = tab == selected
            val badge = badges[tab]
            Column(
                modifier = Modifier
                    .weight(1f)
                    .testTag(tab.testTag)
                    .clickable { onSelect(tab) }
                    .then(
                        if (badge == null) Modifier.semantics { this.selected = active }
                        else Modifier.clearAndSetSemantics { this.selected = active; contentDescription = de.baupilot.a11y(badge.second) },
                    ),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(4.dp),
            ) {
                Box(
                    modifier = (if (active) activePillModifier else Modifier)
                        .size(Tokens.Layout.navPill)
                        .background(
                            if (active) pill.color() else Color.Transparent,
                            RoundedCornerShape(16.dp),
                        ),
                    contentAlignment = Alignment.Center,
                ) {
                    Icon(
                        icon = tab.icon,
                        size = 24.dp,
                        tint = (if (active) activeColor else inactiveColor).color(),
                    )
                    // MA-21b: the M3 small badge spot, 16 high, over the icon's top end.
                    if (badge != null) {
                        Box(
                            Modifier.align(Alignment.TopEnd).padding(end = 6.dp).widthIn(min = 16.dp).heightIn(min = 16.dp)
                                .background(Tokens.error.color(), RoundedCornerShape(8.dp)).padding(horizontal = 4.dp),
                            contentAlignment = Alignment.Center,
                        ) {
                            BaupilotText(text = badge.first, size = 11.sp, weight = 500, color = Tokens.onError)
                        }
                    }
                }
                BaupilotText(
                    text = stringResource(tab.label),
                    size = 12.sp,
                    weight = if (active) 700 else 500,
                    color = if (active) activeColor else inactiveColor,
                )
            }
        }
    }
}
