package de.baupilot.designsystem.components

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.wrapContentHeight
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.testTag
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Icon
import de.baupilot.designsystem.Tokens

/** One row of [FirstStepsCard]: its title and whether it is done. */
data class FirstStep(val title: String, val done: Boolean)

/**
 * docs/ux-review-2-erster-start.md ES-1 (AndHome.dc.html:53): like „Heute wichtig“, `surfaceContainer`, radius 16,
 * padding 8 0. Head (padding 0 4 0 16, gap 8): [title] 14 / 500 `primary`, [progress] 14 `muted`, the text button
 * [hide] (48 target, −10 margin). Rows (padding 0 16, gap 16, no chevron): open min. 48 with a 24 ring (2 `outline`),
 * 16 `text`; done min. 56 with a 24 `primary` circle and a 16 check (`onPrimary`), 16 / 24 title and [doneLabel]
 * 14 / 20, both `muted`. Labels „<done|open>: <Titel>“ (FA-2: state also as text). Tags `home.firstSteps`,
 * `home.firstSteps.<1…n>`, `home.firstSteps.hide`.
 */
@Composable
fun FirstStepsCard(
    title: String,
    progress: String,
    hide: String,
    hideLabel: String,
    doneLabel: String,
    openLabel: String,
    steps: List<FirstStep>,
    onStep: ((Int) -> Unit)?,
    onHide: (() -> Unit)?,
    modifier: Modifier = Modifier,
) {
    BaupilotCard(
        modifier = modifier.fillMaxWidth().semantics(mergeDescendants = false) { contentDescription = de.baupilot.a11y("$title, $progress") }.testTag("home.firstSteps"),
        padding = PaddingValues(vertical = 8.dp),
    ) {
        Row(
            Modifier.fillMaxWidth().padding(start = 16.dp, end = 4.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            BaupilotText(text = title, size = 14.sp, weight = 500, color = Tokens.primary)
            BaupilotText(text = progress, size = 14.sp, color = Tokens.muted, modifier = Modifier.weight(1f))
            // `min-height: 48px; margin: -10px 0`: the head stays 28 high, the target 48.
            Box(Modifier.height(28.dp), contentAlignment = Alignment.Center) {
                TextButton(
                    hide,
                    Modifier.wrapContentHeight(unbounded = true).semantics { contentDescription = de.baupilot.a11y(hideLabel) }.testTag("home.firstSteps.hide"),
                    onClick = onHide,
                )
            }
        }
        steps.forEachIndexed { index, step ->
            Row(
                Modifier.fillMaxWidth().heightIn(min = if (step.done) 56.dp else 48.dp)
                    .then(if (onStep != null) Modifier.clickable(role = Role.Button) { onStep(index) } else Modifier)
                    .clearAndSetSemantics {
                        contentDescription = de.baupilot.a11y("${if (step.done) doneLabel else openLabel}: ${step.title}")
                        role = Role.Button
                        testTag = "home.firstSteps.${index + 1}"
                    }
                    .padding(horizontal = 16.dp),
                horizontalArrangement = Arrangement.spacedBy(16.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                if (step.done) {
                    Box(Modifier.size(24.dp).background(Tokens.primary.color(), CircleShape), contentAlignment = Alignment.Center) {
                        Icon(BaupilotIcon.CheckW22, 16.dp, Tokens.onPrimary.color())
                    }
                    Column(Modifier.weight(1f)) {
                        BaupilotText(text = step.title, size = 16.sp, lineHeight = 24.sp, color = Tokens.muted)
                        BaupilotText(text = doneLabel, size = 14.sp, lineHeight = 20.sp, color = Tokens.muted)
                    }
                } else {
                    Box(Modifier.size(24.dp).border(2.dp, Tokens.outline.color(), CircleShape))
                    BaupilotText(text = step.title, size = 16.sp, color = Tokens.text, modifier = Modifier.weight(1f))
                }
            }
        }
    }
}
