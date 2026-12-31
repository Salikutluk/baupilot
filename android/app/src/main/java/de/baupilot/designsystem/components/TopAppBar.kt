package de.baupilot.designsystem.components

import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.Density

import androidx.compose.ui.platform.LocalDensity

import androidx.compose.runtime.CompositionLocalProvider

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.R
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.ColorToken
import de.baupilot.designsystem.Icon
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.wholeDpCentered

/** Leading navigation button of the bar. A null [onClick] draws the button and does nothing. */
sealed interface Nav {
    val onClick: (() -> Unit)?

    /** The accessibility label; `null` is the bar's own „Zurück“ or „Schließen“ (strings.xml). */
    val label: String?

    data class Back(override val onClick: (() -> Unit)? = null) : Nav {
        override val label: String? get() = null
    }

    /** [label] is "Schließen" (null) or "Abbrechen"; [testTag] replaces `nav.close` (docs/ux-review-3.md UX3-11). */
    data class Close(
        override val label: String? = null,
        override val onClick: (() -> Unit)? = null,
        val testTag: String? = null,
    ) : Nav

    /** UX-34: a text button in place of the arrow (14 / 500 action colour, 48 high, padding 0 12), e.g. „Später“. */
    data class Text(
        override val label: String,
        override val onClick: (() -> Unit)? = null,
    ) : Nav
}

/** Title typography of the bar. */
sealed interface TitleStyle {
    val size: TextUnit
    val lineHeight: TextUnit

    /** 22 / 400. */
    object Large : TitleStyle {
        override val size = 22.sp
        override val lineHeight = TextUnit.Unspecified
    }

    /** 22 / 400 with line height 28 (Home, Zeitplan). */
    object LargeTall : TitleStyle {
        override val size = 22.sp
        override val lineHeight = 28.sp
    }

    /** 20 with a 13 `muted` subtitle. */
    object Detail : TitleStyle {
        override val size = 20.sp
        override val lineHeight = TextUnit.Unspecified
    }

    /** 18, one line, ellipsis. */
    object Compact : TitleStyle {
        override val size = 18.sp
        override val lineHeight = TextUnit.Unspecified
    }
}

/** Trailing action of the bar. A null [onClick] draws the action and does nothing. */
sealed interface Action {
    val onClick: (() -> Unit)?

    /** 48 round button, icon 22 `muted`. A non-null [testTag] identifies the button for UI tests. */
    data class Icon(
        val icon: BaupilotIcon,
        val label: String,
        override val onClick: (() -> Unit)? = null,
        val testTag: String? = null,
        /** AndZeitplan:23 draws its „+“ at 24 in `text`. */
        val size: Dp = 22.dp,
        val tint: ColorToken? = null,
        /** docs/ux-review-rollen.md RO-24b: shown at the disabled opacity, without a click. */
        val locked: Boolean = false,
    ) : Action

    /** 48 round bell, icon 24 `muted`, optional badge; [label] is the aria-label (AndHome:23). */
    data class Bell(
        val label: String,
        val badge: String? = null,
        override val onClick: (() -> Unit)? = null,
    ) : Action

    /** Text button, 14 / 500 `primary`, [height] 40 or 48. A non-null [testTag] identifies the button for UI tests. */
    data class Text(
        val label: String,
        val height: Int = 40,
        override val onClick: (() -> Unit)? = null,
        val testTag: String? = null,
        /** docs/ux-review-3.md UX3-2: an accessibility label in place of [label] („Bericht Behobene Mängel als PDF“). */
        val description: String? = null,
    ) : Action
}

/** Horizontal padding and gap of the header row. */
enum class BarPadding(val start: Dp, val end: Dp, val gap: Dp) {
    Nav(4.dp, 4.dp, 4.dp),
    NavCounter(4.dp, 16.dp, 4.dp),
    TopLevelAction(16.dp, 4.dp, 0.dp),
    TitleOnly(16.dp, 16.dp, 0.dp),
    Modal(4.dp, 8.dp, 4.dp),

    /** UX-Review 2 NV-4: a tab root's header (padding 0 4 0 16, gap 8). */
    TabRoot(16.dp, 4.dp, 8.dp),
}

/**
 * UX-Review 2 NV-4/NV-5 (docs/ux-review-2-navigation.md): the project switcher and the avatar of every tab root.
 * [project] stands under the title with a chevron, the whole title block opens [onProject]; the avatar shows [initials]
 * (`ic_user` when [name] is blank) and opens [onAvatar].
 */
data class TabHeader(
    val project: String = "",
    val initials: String = "",
    val name: String = "",
    val onProject: (() -> Unit)? = null,
    val onAvatar: (() -> Unit)? = null,
)

/** NV-4: the Small Top App Bar of a tab root: title 22/28, the switcher, [actions], then the avatar. */
@Composable
fun TabRootTopAppBar(title: String, header: TabHeader, actions: List<Action> = emptyList()) {
    baupilotTopAppBarMeasured(
        title = title, padding = BarPadding.TabRoot, titleStyle = TitleStyle.LargeTall, actions = actions, header = header,
    )
}

private fun Modifier.optionalClick(onClick: (() -> Unit)?): Modifier =
    if (onClick != null) clickable(onClick = onClick) else this

private fun Modifier.optionalTestTag(tag: String?): Modifier = if (tag != null) testTag(tag) else this

/** Top bar: status bar spacer 32 plus a 64 high header. */
@Composable
fun BaupilotTopAppBar(
    title: String,
    padding: BarPadding,
    navigation: Nav? = null,
    subtitle: String? = null,
    titleStyle: TitleStyle = TitleStyle.Large,
    actions: List<Action> = emptyList(),
    trailingText: String? = null,
    iconColor: ColorToken = Tokens.text,
    titleColor: ColorToken = Tokens.text,
    mutedColor: ColorToken = Tokens.muted,
    actionColor: ColorToken = Tokens.primary,
    badgeColor: ColorToken = Tokens.error,
    onBadgeColor: ColorToken = Tokens.onError,
) {
    baupilotTopAppBarMeasured(
        title = title,
        padding = padding,
        navigation = navigation,
        subtitle = subtitle,
        titleStyle = titleStyle,
        actions = actions,
        trailingText = trailingText,
        iconColor = iconColor,
        titleColor = titleColor,
        mutedColor = mutedColor,
        actionColor = actionColor,
        badgeColor = badgeColor,
        onBadgeColor = onBadgeColor,
    )
}

/**
 * The status bar the top bar keeps free. docs/ux-review-2-erster-start.md ES-6/ES-9: a strip above a tab root (Sync-Banner,
 * „Beispielprojekt“) sits under the status bar itself, so the bar below it starts at 0.
 */
val LocalStatusBarInset = androidx.compose.runtime.compositionLocalOf { Tokens.Layout.statusBar }

/** Same bar with layout hooks for the metric tests: [headerModifier] sits on the 64 high header, [titleModifier] on the title column. */
@Composable
internal fun baupilotTopAppBarMeasured(
    title: String,
    padding: BarPadding,
    headerModifier: Modifier = Modifier,
    titleModifier: Modifier = Modifier,
    navigation: Nav? = null,
    subtitle: String? = null,
    titleStyle: TitleStyle = TitleStyle.Large,
    actions: List<Action> = emptyList(),
    trailingText: String? = null,
    iconColor: ColorToken = Tokens.text,
    titleColor: ColorToken = Tokens.text,
    mutedColor: ColorToken = Tokens.muted,
    actionColor: ColorToken = Tokens.primary,
    badgeColor: ColorToken = Tokens.error,
    onBadgeColor: ColorToken = Tokens.onError,
    header: TabHeader? = null,
) {
    Column(Modifier.fillMaxWidth()) {
        Spacer(Modifier.height(LocalStatusBarInset.current))
        Row(
            modifier = headerModifier
                .fillMaxWidth()
                .heightIn(min = Tokens.Layout.topAppBar)
                .padding(PaddingValues(start = padding.start, end = padding.end)),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(padding.gap),
        ) {
            if (navigation is Nav.Text) TextAction(navigation.label, 48, navigation.onClick, "nav.text", actionColor)
            else if (navigation != null) NavButton(navigation, iconColor)
            if (header != null) {
                SwitcherBlock(title, header, Modifier.weight(1f).then(titleModifier), titleColor, mutedColor)
            } else Column(Modifier.weight(1f).then(titleModifier).then(wholeDpCentered())) {
                BaupilotText(
                    text = title,
                    size = titleStyle.size,
                    lineHeight = titleStyle.lineHeight,
                    color = titleColor,
                    maxLines = if (titleStyle == TitleStyle.Compact) 1 else Int.MAX_VALUE,
                    overflow = if (titleStyle == TitleStyle.Compact) TextOverflow.Ellipsis else TextOverflow.Clip,
                )
                if (subtitle != null) {
                    BaupilotText(text = subtitle, size = 13.sp, color = mutedColor)
                }
            }
            if (trailingText != null) {
                BaupilotText(
                    text = trailingText, size = 14.sp, weight = 500, color = mutedColor,
                    modifier = wholeDpCentered(),
                )
            }
            actions.forEach { action ->
                when (action) {
                    is Action.Icon -> RoundButton(
                        action.label, action.onClick.takeUnless { action.locked }, Modifier.optionalTestTag(action.testTag).locked(action.locked),
                    ) {
                        Icon(action.icon, action.size, (action.tint ?: mutedColor).color())
                    }

                    is Action.Bell -> RoundButton(action.label, action.onClick) {
                        Icon(BaupilotIcon.Bell, 24.dp, mutedColor.color())
                        if (action.badge != null) {
                            Badge(action.badge, badgeColor, onBadgeColor)
                        }
                    }

                    is Action.Text -> TextAction(action.label, action.height, action.onClick, action.testTag, actionColor, action.description)
                }
            }
            if (header != null) AvatarButton(header)
        }
    }
}

/** NV-4: title and project with chevron 18 in one ≥ 64 high button (a11y: „<Titel>, Bauvorhaben wechseln, aktuell <Projekt>“). */
@Composable
private fun SwitcherBlock(title: String, header: TabHeader, modifier: Modifier, titleColor: ColorToken, mutedColor: ColorToken) {
    val switcherLabel = stringResource(R.string.ds_top_bar_bauvorhaben_wechseln_aktuell, title, header.project)
    Row(
        modifier
            .heightIn(min = Tokens.Layout.topAppBar)
            .testTag("nav.project")
            .optionalClick(header.onProject)
            .clearAndSetSemantics {
                contentDescription = de.baupilot.a11y(switcherLabel)
                role = Role.Button
            },
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(wholeDpCentered()) {
            BaupilotText(text = title, size = 22.sp, lineHeight = 28.sp, color = titleColor)
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(2.dp)) {
                BaupilotText(
                    text = header.project, size = 13.sp, color = mutedColor, maxLines = 1, overflow = TextOverflow.Ellipsis,
                    modifier = Modifier.weight(1f, fill = false).testTag("nav.project.name"),
                )
                Icon(BaupilotIcon.ChevronDown, 18.dp, mutedColor.color())
            }
        }
    }
}

/** NV-5: a 32 circle in `primaryContainer` with the initials 14/500 in a 48 target; a11y „Profil, <Name>“. */
@Composable
private fun AvatarButton(header: TabHeader) {
    val avatarLabel = if (header.name.isBlank()) stringResource(R.string.ds_top_bar_profil) else stringResource(R.string.ds_top_bar_profil_2, header.name)
    Box(
        Modifier
            .size(48.dp)
            .testTag("nav.avatar")
            .clip(RoundedCornerShape(24.dp))
            .optionalClick(header.onAvatar)
            .clearAndSetSemantics {
                contentDescription = de.baupilot.a11y(avatarLabel)
                role = Role.Button
            },
        contentAlignment = Alignment.Center,
    ) {
        Box(Modifier.size(32.dp).background(Tokens.primaryContainer.color(), RoundedCornerShape(16.dp)), contentAlignment = Alignment.Center) {
            if (header.name.isBlank() || header.initials.isBlank()) Icon(BaupilotIcon.User, 18.dp, Tokens.onPrimaryContainer.color())
            // The initials sit in a fixed 32-dp disc (NV-5) and do not grow with the font scale; the label carries the name.
            else CompositionLocalProvider(LocalDensity provides Density(LocalDensity.current.density, fontScale = 1f)) {
                BaupilotText(text = header.initials, size = 14.sp, weight = 500, color = Tokens.onPrimaryContainer, maxLines = 1)
            }
        }
    }
}

@Composable
private fun TextAction(label: String, height: Int, onClick: (() -> Unit)?, testTag: String?, color: ColorToken, description: String? = null) {
    Box(
        modifier = Modifier
            .optionalTestTag(testTag)
            .then(
                if (description == null) Modifier else Modifier.clearAndSetSemantics {
                    contentDescription = de.baupilot.a11y(description)
                    role = Role.Button
                    if (onClick != null) onClick { onClick(); true }
                },
            )
            .heightIn(min = height.dp)
            .clip(RoundedCornerShape((height / 2).dp))
            .optionalClick(onClick)
            .padding(horizontal = 12.dp),
        contentAlignment = Alignment.Center,
    ) {
        BaupilotText(text = label, size = 14.sp, weight = 500, color = color)
    }
}

@Composable
private fun NavButton(nav: Nav, iconColor: ColorToken) {
    val label = nav.label ?: stringResource(if (nav is Nav.Back) R.string.ds_top_bar_zurueck else R.string.ds_top_bar_schliessen)
    RoundButton(label, nav.onClick, Modifier.testTag(if (nav is Nav.Back) "nav.back" else (nav as? Nav.Close)?.testTag ?: "nav.close")) {
        Icon(
            icon = if (nav is Nav.Back) BaupilotIcon.ArrowLeft else BaupilotIcon.X,
            size = 24.dp,
            tint = iconColor.color(),
        )
    }
}

@Composable
private fun RoundButton(
    label: String,
    onClick: (() -> Unit)?,
    modifier: Modifier = Modifier,
    content: @Composable BoxScope.() -> Unit,
) {
    Box(
        modifier = modifier
            .size(48.dp)
            .clip(RoundedCornerShape(24.dp))
            .optionalClick(onClick)
            .semantics { contentDescription = de.baupilot.a11y(label) },
        contentAlignment = Alignment.Center,
        content = content,
    )
}

@Composable
private fun BoxScope.Badge(
    text: String,
    background: ColorToken,
    foreground: ColorToken,
) {
    Box(
        modifier = Modifier
            .align(Alignment.TopEnd)
            .padding(top = 11.dp, end = 12.dp)
            .widthIn(min = 16.dp)
            .heightIn(min = 16.dp)
            .background(background.color(), RoundedCornerShape(8.dp)),
        contentAlignment = Alignment.Center,
    ) {
        BaupilotText(text = text, size = 11.sp, weight = 500, color = foreground)
    }
}
