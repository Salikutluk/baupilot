package de.baupilot.screens.documents

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.foundation.layout.Box
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.R
import de.baupilot.app.DocumentKind
import de.baupilot.data.DocumentDetails
import de.baupilot.data.Money
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.Action
import de.baupilot.designsystem.components.locked
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotListItem
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.ListItemHeight
import de.baupilot.designsystem.components.Nav
import de.baupilot.designsystem.components.Trailing
import de.baupilot.screens.projects.Body
import de.baupilot.screens.projects.Chips
import de.baupilot.screens.projects.Field
import de.baupilot.screens.projects.Frame
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.Alignment
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import de.baupilot.data.DocumentSuggestion

/** The document kinds with their singular names. */
val DOCUMENT_KIND_NAMES = listOf(
    DocumentKind.Offer to R.string.doc_details_angebot,
    DocumentKind.Contract to R.string.doc_details_vertrag,
    DocumentKind.Invoice to R.string.doc_details_rechnung,
    DocumentKind.Plan to R.string.doc_details_plan,
)

/** Under the fields when firm and/or price were read from the PDF. */
val READ_NOTE @Composable get() = stringResource(R.string.doc_details_aus_dem_pdf_uebernommen)

/** docs/angebot-auslesen.md AA-6: while the PDF is read. */
val READING_TITLE @Composable get() = stringResource(R.string.doc_details_pdf_wird_gelesen)
val READING_TEXT @Composable get() = stringResource(R.string.doc_details_firma_und_preis_werden)

/** „Zuordnen“: kind, trade and, for an offer, firm and price. Not in the prototype; built from the M10 form parts. */
@Composable
fun DocumentDetailsScreen(
    details: DocumentDetails,
    trades: List<Pair<String, String>>,
    /** Reads firm and price right after an import; null (snapshots, opened later) never reads. */
    read: (suspend () -> DocumentSuggestion?)? = null,
    onClose: () -> Unit,
    onSave: (DocumentDetails) -> Unit,
    /** docs/ux-review-rollen.md RO-24b: the role may not enter an offer's price; the field is locked with this line. */
    offerLocked: String? = null,
) {
    var kind by rememberSaveable { mutableStateOf(details.kind) }
    var tradeId by rememberSaveable { mutableStateOf(details.tradeId) }
    var firm by rememberSaveable { mutableStateOf(details.firm) }
    var amount by rememberSaveable { mutableStateOf(details.amount) }
    var priceError by rememberSaveable { mutableStateOf(false) }
    var choosing by rememberSaveable { mutableStateOf(false) }
    var reading by rememberSaveable { mutableStateOf(read != null) }
    var readFromDocument by rememberSaveable { mutableStateOf(false) }
    LaunchedEffect(Unit) {
        if (!reading) return@LaunchedEffect
        read?.invoke()?.let { suggestion ->
            val filled = suggestion.filling(DocumentDetails(kind, tradeId, firm, amount))
            firm = filled.firm
            amount = filled.amount
            readFromDocument = true
        }
        reading = false
    }
    val isOffer = kind == DocumentKind.Offer.key
    val hasAmount = kind != DocumentKind.Plan.key
    Frame("screen.document.details") {
        BaupilotTopAppBar(
            title = stringResource(R.string.doc_details_zuordnen), padding = BarPadding.Modal, navigation = Nav.Close(onClick = onClose),
            actions = listOf(
                Action.Text(stringResource(R.string.doc_details_sichern), testTag = "document.details.save", onClick = {
                    if (!reading) {
                        priceError = hasAmount && amount.isNotBlank() && Money.parse(amount) == null
                        if (!priceError) onSave(DocumentDetails(kind, tradeId, if (isOffer) firm else "", if (hasAmount) amount else ""))
                    }
                }),
            ),
        )
        if (reading) {
            Reading(Modifier.weight(1f))
            return@Frame
        }
        Body(Modifier.weight(1f)) {
            Chips(stringResource(R.string.doc_details_typ), DOCUMENT_KIND_NAMES.map { stringResource(it.second) }, DOCUMENT_KIND_NAMES.indexOfFirst { it.first.key == kind }) {
                kind = DOCUMENT_KIND_NAMES[it].first.key
            }
            Box {
                BaupilotListItem(
                    title = stringResource(R.string.doc_details_gewerk),
                    subtitle = trades.firstOrNull { it.first == tradeId }?.second ?: stringResource(R.string.doc_details_kein_gewerk),
                    trailing = Trailing.Text(stringResource(R.string.doc_details_waehlen), 14.sp, Tokens.primary),
                    minHeight = ListItemHeight.H56,
                    horizontalPadding = 0.dp,
                    onClick = { choosing = true },
                    modifier = Modifier.testTag("document.details.trade"),
                )
                DropdownMenu(expanded = choosing, onDismissRequest = { choosing = false }) {
                    (listOf(null to stringResource(R.string.doc_details_kein_gewerk)) + trades).forEach { (id, name) ->
                        DropdownMenuItem(
                            text = { BaupilotText(text = name, size = 16.sp, color = Tokens.text) },
                            onClick = {
                                tradeId = id
                                choosing = false
                            },
                            modifier = Modifier.testTag("document.details.trade.${id ?: "none"}"),
                        )
                    }
                }
            }
            if (isOffer) Field(stringResource(R.string.doc_details_firma), firm, { firm = it }, "document.details.firm")
            if (hasAmount) {
                val priceLocked = isOffer && offerLocked != null
                Field(
                    if (isOffer) stringResource(R.string.doc_details_preis_brutto) else stringResource(R.string.doc_details_betrag_brutto), amount, { amount = it }, "document.details.amount",
                    readOnly = priceLocked, modifier = Modifier.locked(priceLocked),
                )
            }
            // docs/angebot-auslesen.md: firm and/or price came from the PDF's text.
            if (readFromDocument && hasAmount) {
                BaupilotText(
                    text = READ_NOTE,
                    size = 14.sp,
                    lineHeight = 20.sp,
                    color = Tokens.muted,
                    modifier = Modifier.fillMaxWidth().testTag("document.details.read"),
                )
            }
            BaupilotText(
                text = if (priceError) stringResource(R.string.doc_details_bitte_einen_betrag_wie)
                else if (isOffer && offerLocked != null) offerLocked
                else if (isOffer) stringResource(R.string.doc_details_ab_zwei_angeboten_mit) else "",
                size = 14.sp,
                lineHeight = 20.sp,
                color = if (priceError) Tokens.err else Tokens.muted,
                modifier = Modifier.fillMaxWidth().testTag("document.details.note"),
            )
        }
    }
}

/** docs/angebot-auslesen.md AA-6: what the user sees while the PDF is read (a scan can take a few seconds). */
@Composable
private fun Reading(modifier: Modifier) {
    Column(
        modifier.fillMaxWidth().padding(start = 32.dp, end = 32.dp, top = 96.dp).testTag("document.details.reading")
            .semantics(mergeDescendants = true) {},
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        CircularProgressIndicator(color = Tokens.primary.color(), modifier = Modifier.size(40.dp))
        BaupilotText(text = READING_TITLE, size = 17.sp, weight = 600, color = Tokens.text)
        BaupilotText(
            text = READING_TEXT, size = 14.sp, lineHeight = 20.sp, color = Tokens.muted, textAlign = TextAlign.Center,
        )
    }
}
