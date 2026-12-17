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
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.app.DocumentKind
import de.baupilot.data.DocumentDetails
import de.baupilot.data.Money
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.Action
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

/** The document kinds with their singular names. */
val DOCUMENT_KIND_NAMES = listOf(
    DocumentKind.Offer to "Angebot",
    DocumentKind.Contract to "Vertrag",
    DocumentKind.Invoice to "Rechnung",
    DocumentKind.Plan to "Plan",
)

/** Under the fields when firm and/or price were read from the PDF. */
const val READ_NOTE = "Aus dem PDF übernommen. Bitte kurz prüfen."

/** „Zuordnen“: kind, trade and, for an offer, firm and price. Not in the prototype; built from the M10 form parts. */
@Composable
fun DocumentDetailsScreen(
    details: DocumentDetails,
    trades: List<Pair<String, String>>,
    readFromDocument: Boolean = false,
    onClose: () -> Unit,
    onSave: (DocumentDetails) -> Unit,
) {
    var kind by rememberSaveable { mutableStateOf(details.kind) }
    var tradeId by rememberSaveable { mutableStateOf(details.tradeId) }
    var firm by rememberSaveable { mutableStateOf(details.firm) }
    var amount by rememberSaveable { mutableStateOf(details.amount) }
    var priceError by rememberSaveable { mutableStateOf(false) }
    var choosing by rememberSaveable { mutableStateOf(false) }
    val isOffer = kind == DocumentKind.Offer.key
    val hasAmount = kind != DocumentKind.Plan.key
    Frame("screen.document.details") {
        BaupilotTopAppBar(
            title = "Zuordnen", padding = BarPadding.Modal, navigation = Nav.Close(onClick = onClose),
            actions = listOf(
                Action.Text("Sichern", testTag = "document.details.save", onClick = {
                    priceError = hasAmount && amount.isNotBlank() && Money.parse(amount) == null
                    if (!priceError) onSave(DocumentDetails(kind, tradeId, if (isOffer) firm else "", if (hasAmount) amount else ""))
                }),
            ),
        )
        Body(Modifier.weight(1f)) {
            Chips("Typ", DOCUMENT_KIND_NAMES.map { it.second }, DOCUMENT_KIND_NAMES.indexOfFirst { it.first.key == kind }) {
                kind = DOCUMENT_KIND_NAMES[it].first.key
            }
            Box {
                BaupilotListItem(
                    title = "Gewerk",
                    subtitle = trades.firstOrNull { it.first == tradeId }?.second ?: "Kein Gewerk",
                    trailing = Trailing.Text("Wählen", 14.sp, Tokens.primary),
                    minHeight = ListItemHeight.H56,
                    horizontalPadding = 0.dp,
                    onClick = { choosing = true },
                    modifier = Modifier.testTag("document.details.trade"),
                )
                DropdownMenu(expanded = choosing, onDismissRequest = { choosing = false }) {
                    (listOf(null to "Kein Gewerk") + trades).forEach { (id, name) ->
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
            if (isOffer) Field("Firma", firm, { firm = it }, "document.details.firm")
            if (hasAmount) {
                Field(if (isOffer) "Preis brutto" else "Betrag brutto", amount, { amount = it }, "document.details.amount")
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
                text = if (priceError) "Bitte einen Betrag wie 9.800 oder 9.800,50 eingeben."
                else if (isOffer) "Ab zwei Angeboten mit Preis können Sie die Angebote eines Gewerks vergleichen." else "",
                size = 14.sp,
                lineHeight = 20.sp,
                color = if (priceError) Tokens.err else Tokens.muted,
                modifier = Modifier.fillMaxWidth().testTag("document.details.note"),
            )
        }
    }
}
