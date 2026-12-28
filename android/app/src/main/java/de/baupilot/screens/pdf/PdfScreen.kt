package de.baupilot.screens.pdf

import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.R
import de.baupilot.app.AppRoute
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.Action
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotListItem
import de.baupilot.designsystem.components.ListItemHeight
import de.baupilot.designsystem.components.Trailing
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.DetailScreenScaffold
import de.baupilot.designsystem.components.Nav
import de.baupilot.designsystem.components.TitleStyle
import java.io.File
import java.io.IOException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** The text under the pages while the file loads or when it cannot be shown (not in the prototype, M9 W9). */
internal object PdfTexts {
    val LOADING @Composable get() = stringResource(R.string.pdf_loading)
    val FAILED @Composable get() = stringResource(R.string.pdf_failed)
    @Composable fun page(n: Int, of: Int) = stringResource(R.string.pdf_page, n, of)
    val CHECK_INVOICE @Composable get() = stringResource(R.string.pdf_check_invoice)
}

/** Width the pages are rendered at, in pixels; Compose scales them to the screen width. */
private const val RENDER_WIDTH = 1080

/**
 * W9/W10: a real PDF, page by page through [PdfRenderer], on the well colour below a back bar with the share action.
 * [load] fetches the file (null when there is none or the download failed); the prototype has no such screen, so it is
 * built only from design-system parts and the page bitmaps.
 */
@Composable
fun PdfScreen(
    route: AppRoute.Pdf,
    title: String,
    shareLabel: String,
    onBack: () -> Unit,
    load: (AppRoute.Pdf, (File?) -> Unit) -> Unit,
    onShare: () -> Unit,
    /** A document's kind, trade and amount with the action that changes them. */
    filing: Pair<String, () -> Unit>? = null,
    /** docs/rechnungen.md: „Rechnung prüfen“ (screen 71) for an invoice. */
    onInvoice: (() -> Unit)? = null,
) {
    var file by remember(route) { mutableStateOf<File?>(null) }
    var pages by remember(route) { mutableStateOf<List<ImageBitmap>?>(null) }
    var failed by remember(route) { mutableStateOf(false) }
    LaunchedEffect(route) {
        load(route) { loaded -> if (loaded == null) failed = true else file = loaded }
    }
    // Rendering runs off the main thread once the file is there; the state is written back on Main (an unconfined
    // effect dispatcher would otherwise resume on the IO thread).
    LaunchedEffect(file) {
        val current = file ?: return@LaunchedEffect
        withContext(Dispatchers.Main.immediate) {
            val rendered = withContext(Dispatchers.IO) { render(current) }
            if (rendered == null) failed = true else pages = rendered
        }
    }
    DetailScreenScaffold(
        topBar = {
            BaupilotTopAppBar(
                title = title,
                padding = BarPadding.Nav,
                navigation = Nav.Back(onClick = onBack),
                titleStyle = TitleStyle.Compact,
                actions = listOf(Action.Icon(BaupilotIcon.ShareNetwork, shareLabel, onShare, testTag = "pdf.share")),
            )
        },
        contentPadding = PaddingValues(0.dp),
        spacing = 0.dp,
        modifier = Modifier.testTag("screen.pdf.${route.source.name.lowercase()}.${route.id}"),
    ) {
        filing?.let { (text, change) ->
            BaupilotListItem(
                title = text,
                trailing = Trailing.Text(stringResource(R.string.pdf_aendern), 14.sp, Tokens.primary),
                minHeight = ListItemHeight.H56,
                onClick = change,
                modifier = Modifier.testTag("pdf.filing"),
            )
        }
        onInvoice?.let { check ->
            BaupilotListItem(
                title = PdfTexts.CHECK_INVOICE,
                trailing = Trailing.Text(stringResource(R.string.pdf_oeffnen), 14.sp, Tokens.primary),
                minHeight = ListItemHeight.H56,
                onClick = check,
                modifier = Modifier.testTag("pdf.invoice"),
            )
        }
        Column(
            Modifier.fillMaxWidth().background(Tokens.well.color()).padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            val shown = pages
            when {
                shown != null -> shown.forEachIndexed { index, page ->
                    Image(
                        bitmap = page,
                        contentDescription = PdfTexts.page(index + 1, shown.size),
                        contentScale = ContentScale.FillWidth,
                        modifier = Modifier.fillMaxWidth().testTag("pdf.page.$index"),
                    )
                }
                failed -> BaupilotText(PdfTexts.FAILED, 14.sp, color = Tokens.muted, modifier = Modifier.testTag("pdf.failed"))
                else -> BaupilotText(PdfTexts.LOADING, 14.sp, color = Tokens.muted)
            }
        }
    }
}

/** The first [count] pages on white at [width] px; null when the file is no readable PDF. */
internal fun render(file: File, width: Int = RENDER_WIDTH, count: Int = Int.MAX_VALUE): List<ImageBitmap>? = try {
    ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY).use { descriptor ->
        PdfRenderer(descriptor).use { renderer ->
            (0 until minOf(renderer.pageCount, count)).map { index ->
                renderer.openPage(index).use { page ->
                    val height = width * page.height / page.width.coerceAtLeast(1)
                    val bitmap = Bitmap.createBitmap(width, height.coerceAtLeast(1), Bitmap.Config.ARGB_8888)
                    bitmap.eraseColor(Color.WHITE)
                    page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                    bitmap.asImageBitmap()
                }
            }
        }
    }
} catch (e: IOException) {
    null
} catch (e: SecurityException) {
    null
} catch (e: IllegalStateException) {
    null
} catch (e: IllegalArgumentException) {
    null
} catch (e: LinkageError) {
    // Robolectric's JVM has no native PdfRenderer; the screen then shows its failure text.
    null
}
