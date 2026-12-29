package de.baupilot.screens.signoff

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.R
import de.baupilot.app.SignOffModel
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotListItem
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.ButtonSize
import de.baupilot.designsystem.components.DetailScreenScaffold
import de.baupilot.designsystem.components.FilledButton
import de.baupilot.designsystem.components.FilledContainer
import de.baupilot.designsystem.components.Leading
import de.baupilot.designsystem.components.ListItemHeight
import de.baupilot.designsystem.components.Nav
import de.baupilot.designsystem.components.OutlinedButton
import de.baupilot.designsystem.components.SectionHeader
import de.baupilot.designsystem.components.SectionHeaderStyle
import de.baupilot.designsystem.components.StatusChipColors
import de.baupilot.designsystem.components.StatusChipSize
import de.baupilot.designsystem.components.TitleStyle
import de.baupilot.designsystem.components.Trailing
import androidx.compose.foundation.background

/** docs/ux-review-maengel.md MA-16b, AndProtokollPruefen.dc.html. */
object ReviewCopy {
    val TITLE @Composable get() = stringResource(R.string.review_title)
    val CHECKS @Composable get() = stringResource(R.string.review_checks)
    val DEFECTS @Composable get() = stringResource(R.string.review_defects)
    val SIGNATURES @Composable get() = stringResource(R.string.review_signatures)
    val PRESENT @Composable get() = stringResource(R.string.review_present)
    val MISSING @Composable get() = stringResource(R.string.review_missing)
    val FINISH @Composable get() = stringResource(R.string.review_finish)
    val BACK @Composable get() = stringResource(R.string.review_back)
}

/**
 * Protokoll prüfen (Nr. 69, MA-16b): what the protocol will hold before it is finished: the checks, the open defects
 * and which signatures are there. [ownerSigned] and [craftsmanSigned] come from the sign-off's drawing surfaces.
 */
@Composable
fun ProtocolReviewScreen(
    model: SignOffModel,
    ownerSigned: Boolean,
    craftsmanSigned: Boolean,
    onBack: () -> Unit,
    onFinish: () -> Unit,
    modifier: Modifier = Modifier,
) {
    DetailScreenScaffold(
        topBar = {
            BaupilotTopAppBar(
                title = ReviewCopy.TITLE,
                subtitle = model.subtitle,
                padding = BarPadding.Nav,
                navigation = Nav.Back(onClick = onBack),
                titleStyle = TitleStyle.Detail,
            )
        },
        contentPadding = PaddingValues(start = 16.dp, top = 8.dp, end = 16.dp),
        spacing = 14.dp,
        modifier = modifier.testTag("screen.inspection.${model.inspectionId}.review"),
        bottomBar = {
            Column(
                Modifier.fillMaxWidth().background(Tokens.surfaceContainer.color()).padding(Tokens.Layout.bottomBarPadding),
                verticalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                FilledButton(
                    label = ReviewCopy.FINISH,
                    size = ButtonSize.Regular,
                    container = FilledContainer.Primary,
                    modifier = Modifier.fillMaxWidth().testTag("review.finish"),
                    onClick = onFinish,
                )
                OutlinedButton(ReviewCopy.BACK, Modifier.fillMaxWidth().testTag("review.back"), onClick = onBack)
            }
        },
    ) {
        Section(ReviewCopy.CHECKS) {
            BaupilotListItem(
                title = model.checked,
                subtitle = model.stats.drop(1).joinToString(" · ") { "${it.value} ${it.label}" },
                leading = Leading.Icon(BaupilotIcon.CheckW26, Tokens.okFg),
                minHeight = ListItemHeight.H56,
                horizontalPadding = 0.dp,
            )
        }
        Section("${ReviewCopy.DEFECTS} (${model.defects.size})") {
            model.defects.forEach { defect ->
                BaupilotListItem(
                    title = defect.title,
                    subtitle = defect.meta,
                    leading = Leading.Icon(BaupilotIcon.AlertTriangleW22, Tokens.err),
                    trailing = Trailing.Text(defect.due, 13.sp),
                    minHeight = ListItemHeight.H56,
                    horizontalPadding = 0.dp,
                )
            }
        }
        Section(ReviewCopy.SIGNATURES) {
            val owner = model.ownerLabel.split(" · ", limit = 2)
            SignatureRow(model.craftsmanLabel, model.craftsmanName, craftsmanSigned, "review.craftsman")
            SignatureRow(owner[0], owner.getOrElse(1) { "" }, ownerSigned, "review.owner")
        }
    }
}

@Composable
private fun Section(title: String, rows: @Composable () -> Unit) {
    Column {
        SectionHeader(title = title, style = SectionHeaderStyle.Compact(), modifier = Modifier.padding(vertical = 4.dp))
        rows()
    }
}

@Composable
private fun SignatureRow(role: String, name: String, signed: Boolean, tag: String) {
    BaupilotListItem(
        title = role,
        subtitle = name,
        trailing = Trailing.StatusChip(
            if (signed) ReviewCopy.PRESENT else ReviewCopy.MISSING,
            if (signed) StatusChipColors.Ok() else StatusChipColors.Error,
            StatusChipSize.Auto,
        ),
        minHeight = ListItemHeight.H56,
        horizontalPadding = 0.dp,
        modifier = Modifier.testTag(tag),
    )
}
