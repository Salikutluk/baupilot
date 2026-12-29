package de.baupilot.gallery

import androidx.compose.runtime.Composable
import de.baupilot.designsystem.components.Action
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotNavigationBar
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.Nav
import de.baupilot.designsystem.components.Tab
import de.baupilot.designsystem.components.TabHeader
import de.baupilot.designsystem.components.TabRootTopAppBar
import de.baupilot.designsystem.components.TitleStyle
import de.baupilot.designsystem.BaupilotIcon

@Composable
internal fun BarsPage() {
    Caption("TopAppBar · top-level, Glocke mit Badge")
    BaupilotTopAppBar(
        title = "Übersicht",
        subtitle = "Einfamilienhaus · Musterweg 12",
        padding = BarPadding.TopLevelAction,
        titleStyle = TitleStyle.LargeTall,
        actions = listOf(Action.Bell(label = "Mitteilungen, 2 neu", badge = "2")),
    )
    Caption("TopAppBar · Zurück, Aktion")
    BaupilotTopAppBar(
        title = "Estrich",
        padding = BarPadding.Nav,
        navigation = Nav.Back(),
        actions = listOf(Action.Icon(BaupilotIcon.MoreVertical, "Weitere Optionen")),
    )
    Caption("TopAppBar · Schließen, Detail mit Untertitel und Zähler")
    BaupilotTopAppBar(
        title = "F8 · Schlafen",
        subtitle = "OG · Dreh-Kipp-Fenster, 1-flügelig",
        padding = BarPadding.NavCounter,
        navigation = Nav.Close(),
        titleStyle = TitleStyle.Detail,
        trailingText = "3 / 6",
    )
    Caption("TopAppBar · top-level, Textaktion (40)")
    BaupilotTopAppBar(
        title = "Prüfungen",
        padding = BarPadding.TopLevelAction,
        actions = listOf(Action.Text("Vorlagen", height = 40)),
    )
    Caption("NavigationBar · Übersicht aktiv")
    BaupilotNavigationBar(selected = Tab.Overview, onSelect = {})
    Caption("NavigationBar · Abnahmen aktiv")
    BaupilotNavigationBar(selected = Tab.Acceptance, onSelect = {})
}

@Composable
internal fun BarsMorePage() {
    Caption("TopAppBar · top-level, Textaktion (48)")
    BaupilotTopAppBar(
        title = "Prüfungen",
        padding = BarPadding.TopLevelAction,
        actions = listOf(Action.Text("Vorlagen", height = 48)),
    )
    Caption("TopAppBar · kompakter Titel mit Ellipse, Teilen")
    BaupilotTopAppBar(
        title = "Angebot Estrichbau Wagner",
        subtitle = "PDF · 2 Seiten · 10.12.2026",
        padding = BarPadding.Nav,
        navigation = Nav.Back(),
        titleStyle = TitleStyle.Compact,
        actions = listOf(Action.Icon(BaupilotIcon.Share, "Teilen")),
    )
    Caption("TopAppBar · modal, Abbrechen und Sichern")
    BaupilotTopAppBar(
        title = "Mangel erfassen",
        padding = BarPadding.Modal,
        navigation = Nav.Close(label = "Abbrechen"),
        titleStyle = TitleStyle.Detail,
        actions = listOf(Action.Text("Sichern", height = 40)),
    )
    Caption("TopAppBar · Textnavigation ohne Titel (Fragen zum Bauvorhaben, UX-34)")
    BaupilotTopAppBar(
        title = "",
        padding = BarPadding.Nav,
        navigation = Nav.Text("Später"),
        actions = listOf(Action.Text("Überspringen", height = 48)),
    )
    Caption("NavigationBar · Abnahmen mit Fällig-Badge (MA-21b)")
    BaupilotNavigationBar(selected = Tab.Overview, onSelect = {}, badges = mapOf(Tab.Acceptance to ("9+" to "Prüfungen, 12 fällig")))
}

/** docs/ux-review-2-navigation.md: the header of every tab root (NV-4/NV-5) and the bar with Kosten (NV-1/NV-2). */
@Composable
internal fun NavigationPage() {
    val header = TabHeader(project = "Einfamilienhaus · Musterweg 12", initials = "MM", name = "Max Mustermann")
    Caption("TabRootTopAppBar · Übersicht: Wechsler, Glocke, Avatar")
    TabRootTopAppBar(title = "Übersicht", header = header, actions = listOf(Action.Bell(label = "Mitteilungen, 2 neu", badge = "2")))
    Caption("TabRootTopAppBar · Abnahmen: Vorlagen (48), Avatar")
    TabRootTopAppBar(title = "Prüfungen", header = header, actions = listOf(Action.Text("Vorlagen", height = 48)))
    Caption("TabRootTopAppBar · ohne Namen (ic_user), langer Projektname mit Ellipse")
    TabRootTopAppBar(title = "Kosten", header = TabHeader(project = "Mehrfamilienhaus mit Tiefgarage · Lange Straße 123, Musterstadt"))
    Caption("NavigationBar · Kosten aktiv")
    BaupilotNavigationBar(selected = Tab.Costs, onSelect = {})
    Caption("NavigationBar · ohne Kosten (Handwerker, vier Tabs)")
    BaupilotNavigationBar(selected = Tab.Overview, onSelect = {}, tabs = Tab.entries - Tab.Costs)
}
