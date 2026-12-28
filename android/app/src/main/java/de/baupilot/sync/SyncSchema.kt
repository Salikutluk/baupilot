package de.baupilot.sync

enum class SyncTable(val id: String) {
    Projects("projects"),
    Members("members"),
    Trades("trades"),
    Offers("offers"),
    Documents("documents"),
    Inspections("inspections"),
    Steps("steps"),
    Defects("defects"),
    Signatures("signatures"),
    Notifications("notifications"),
    Photos("photos"),
    Protocols("protocols"),
    Firms("firms"),
    Outgoing("outgoing"),

    /** M10 (approved 06.12.2026): defect text templates of a project („Vorlage anlegen“). */
    Templates("templates"),

    /** docs/kosten-endpreis.md: own expenses and the budget; only bauherr and architekt read and write them. */
    Expenses("expenses"),
    Budget("budget"),

    /** docs/abschlagszahlungen.md: installments per trade; same rights as [Expenses]. */
    Payments("payments"),

    /** docs/finanzierung.md: the project's Geldquellen; same rights as [Budget]. */
    Funding("funding"),
}

enum class SyncBucket(val id: String) {
    Photos("photos"),
    Pdfs("pdfs"),
}

/** Remote column type. Sizes are the minimum the backend column must offer. */
sealed interface ColumnKind {
    data class Text(val size: Int) : ColumnKind
    data class Json(val size: Int) : ColumnKind
    data object Long_ : ColumnKind
    data object Double_ : ColumnKind
    data object Bool : ColumnKind
    data class LongText(val maxBytes: Int) : ColumnKind
}

/**
 * Columns of one remote table. `fixtureFields` are exactly the serial names of the record DTO;
 * `extraFields` are sync-only columns that never reach a fixture decoder (invariant I7).
 */
data class TableSpec(
    val table: SyncTable,
    val fixtureFields: Map<String, ColumnKind>,
    val extraFields: Map<String, ColumnKind>,
)

object SyncSchema {
    const val DATABASE_ID = "baupilot"

    /** Columns present on every remote row. */
    val commonColumns: Map<String, ColumnKind> = linkedMapOf(
        "projectId" to ColumnKind.Text(64),
        "sortKey" to ColumnKind.Long_,
        "stamps" to ColumnKind.LongText(1_000_000),
        "deleted" to ColumnKind.Bool,
    )

    private val ID = ColumnKind.Text(64)
    private val TIMESTAMP = ColumnKind.Text(40)
    private val LONG_TEXT = ColumnKind.LongText(1_000_000)

    val tables: Map<SyncTable, TableSpec> = listOf(
        TableSpec(
            SyncTable.Projects,
            fixtureFields = linkedMapOf(
                "id" to ID,
                "buildingType" to ColumnKind.Text(64),
                "address" to ColumnKind.Text(255),
                "constructionStart" to ColumnKind.Text(32),
                "moveIn" to ColumnKind.Text(32),
                "phase" to ColumnKind.Json(512),
                "unreadNotifications" to ColumnKind.Long_,
                "owner" to ColumnKind.Json(1024),
            ),
            // M10 N3: the name and the Bauweise of „Bauvorhaben anlegen“.
            extraFields = linkedMapOf(
                "name" to ColumnKind.Text(128),
                "construction" to ColumnKind.Text(32),
                // docs/haus-fragen.md: „yes“, „no“, „open“; empty: unknown.
                "basement" to ColumnKind.Text(8),
            ),
        ),
        TableSpec(
            SyncTable.Members,
            fixtureFields = linkedMapOf(
                "userId" to ID,
                "role" to ColumnKind.Text(16),
            ),
            extraFields = emptyMap(),
        ),
        TableSpec(
            SyncTable.Trades,
            fixtureFields = linkedMapOf(
                "id" to ID,
                "name" to ColumnKind.Text(128),
                "phase" to ColumnKind.Long_,
                "window" to ColumnKind.Json(128),
                "scheduleState" to ColumnKind.Text(32),
                "askNow" to ColumnKind.Bool,
                "weekLabel" to ColumnKind.Text(64),
                "statusLabel" to ColumnKind.Text(128),
                "detail" to LONG_TEXT,
            ),
            // M10 (approved 06.12.2026): „Termine bearbeiten“ (ISO dates yyyy-MM-dd and the two switches).
            extraFields = linkedMapOf(
                "startDate" to ColumnKind.Text(10),
                "endDate" to ColumnKind.Text(10),
                "acceptanceDate" to ColumnKind.Text(10),
                "showInSchedule" to ColumnKind.Bool,
                "remind" to ColumnKind.Bool,
                // Written by the function `offer-analysis`: the AI comparison of the trade's offers (JSON text).
                "offerComparison" to LONG_TEXT,
                // docs/kosten-endpreis.md: the price actually paid, in cents, and the day it was entered (ISO).
                "finalPriceCents" to ColumnKind.Long_,
                "finalPriceAt" to ColumnKind.Text(10),
                // docs/eigenleistung.md: the owners do the trade themselves; only material counts, estimated in cents.
                "selfPerformed" to ColumnKind.Bool,
                "materialEstimateCents" to ColumnKind.Long_,
                // docs/haus-fragen.md: an optional trade (dashed in the Zeitplan, outside phase, progress and forecast).
                "optional" to ColumnKind.Bool,
            ),
        ),
        TableSpec(
            SyncTable.Offers,
            fixtureFields = linkedMapOf(
                "id" to ID,
                "tradeId" to ID,
                "firm" to ColumnKind.Text(128),
                "price" to ColumnKind.Text(64),
                "best" to ColumnKind.Bool,
                "pending" to ColumnKind.Bool,
                "meta" to ColumnKind.Json(512),
                "documentId" to ID,
                "firmId" to ID,
            ),
            // M9 W7: the award state of an offer.
            // `analysis`: what `offer-analysis` read from the offer's PDF (JSON text).
            extraFields = linkedMapOf("state" to ColumnKind.Text(16), "awardedAt" to TIMESTAMP, "analysis" to LONG_TEXT),
        ),
        TableSpec(
            SyncTable.Documents,
            fixtureFields = linkedMapOf(
                "id" to ID,
                "kind" to ColumnKind.Text(32),
                "tradeId" to ID,
                "title" to ColumnKind.Text(255),
                "meta" to ColumnKind.Json(512),
                "amount" to ColumnKind.Text(64),
                "due" to ColumnKind.Text(64),
                "statusLabel" to ColumnKind.Text(128),
                "viewer" to LONG_TEXT,
            ),
            extraFields = linkedMapOf(
                "fileId" to ID,
                "fileSha256" to ColumnKind.Text(64),
                "sizeBytes" to ColumnKind.Long_,
                "origin" to ColumnKind.Text(16),
                "importedAt" to TIMESTAMP,
                // docs/rechnungen.md: what was read from an invoice.
                "invoiceNumber" to ColumnKind.Text(64),
                "invoiceDate" to ColumnKind.Text(10),
                "invoiceFinal" to ColumnKind.Bool,
            ),
        ),
        TableSpec(
            SyncTable.Inspections,
            fixtureFields = linkedMapOf(
                "tradeId" to ID,
                "name" to ColumnKind.Text(128),
                "sub" to ColumnKind.Json(512),
                "status" to ColumnKind.Text(32),
                "route" to ColumnKind.Text(255),
            ),
            extraFields = linkedMapOf(
                "signedAt" to TIMESTAMP,
                "protocolId" to ID,
            ),
        ),
        TableSpec(
            SyncTable.Steps,
            fixtureFields = linkedMapOf(
                "stepKey" to ColumnKind.Text(128),
                "tradeId" to ID,
                "status" to ColumnKind.Text(16),
                "values" to ColumnKind.Json(2048),
                "capturedAt" to TIMESTAMP,
            ),
            extraFields = emptyMap(),
        ),
        TableSpec(
            SyncTable.Defects,
            fixtureFields = linkedMapOf(
                "id" to ID,
                "tradeId" to ID,
                "trade" to ColumnKind.Json(512),
                "title" to ColumnKind.Text(255),
                "deadline" to ColumnKind.Text(32),
                "deadlineLabel" to ColumnKind.Text(64),
                "dueLabel" to ColumnKind.Text(64),
                "urgency" to ColumnKind.Text(32),
                "meta" to ColumnKind.Text(255),
                "photos" to ColumnKind.Long_,
                "severity" to ColumnKind.Text(32),
                "description" to ColumnKind.Text(2048),
                "elementId" to ID,
                "responsible" to ColumnKind.Text(128),
                "notifyByEmail" to ColumnKind.Bool,
            ),
            extraFields = linkedMapOf(
                "stepKey" to ColumnKind.Text(128),
                "origin" to ColumnKind.Text(16),
                // M9 W4: `open` | `resolved`.
                "status" to ColumnKind.Text(16),
                "resolvedAt" to TIMESTAMP,
                "resolvedBy" to ID,
                // docs/ux-review-2-felder.md FE-7 (PR 112): fileId of the `photos` row of the fix.
                "resolvedPhotoId" to ID,
            ),
        ),
        TableSpec(
            SyncTable.Signatures,
            fixtureFields = linkedMapOf(
                "inspectionId" to ID,
                "role" to ColumnKind.Text(16),
                "name" to ColumnKind.Text(128),
                "strokes" to LONG_TEXT,
                "signedAt" to TIMESTAMP,
            ),
            extraFields = emptyMap(),
        ),
        TableSpec(
            SyncTable.Notifications,
            fixtureFields = linkedMapOf(
                "id" to ID,
                "kind" to ColumnKind.Text(32),
                "title" to ColumnKind.Text(255),
                "text" to ColumnKind.Text(512),
                "when" to ColumnKind.Text(64),
                "unread" to ColumnKind.Bool,
                "target" to ColumnKind.Text(255),
            ),
            // M9 W6: `readAt` is the read state; `unread` stays for old clients.
            extraFields = linkedMapOf("group" to ColumnKind.Text(128), "readAt" to TIMESTAMP),
        ),
        TableSpec(
            SyncTable.Photos,
            fixtureFields = linkedMapOf(
                "ownerTable" to ColumnKind.Text(16),
                "ownerId" to ID,
                "fileId" to ID,
                "sha256" to ColumnKind.Text(64),
                "takenAt" to TIMESTAMP,
                "bytes" to ColumnKind.Long_,
            ),
            extraFields = emptyMap(),
        ),
        TableSpec(
            SyncTable.Protocols,
            fixtureFields = linkedMapOf(
                "inspectionId" to ID,
                "fileId" to ID,
                "fileSha256" to ColumnKind.Text(64),
                "contentSha256" to ColumnKind.Text(64),
                "contentJson" to LONG_TEXT,
                "createdAt" to TIMESTAMP,
            ),
            extraFields = emptyMap(),
        ),
        // M9: firm contacts and the mails the apps ask `firm-mail` to send.
        TableSpec(
            SyncTable.Firms,
            fixtureFields = linkedMapOf(
                "id" to ID,
                "name" to ColumnKind.Text(128),
                "email" to ColumnKind.Text(254),
                "phone" to ColumnKind.Text(32),
            ),
            // M10 (approved 06.12.2026): contact person and trade of „Firma hinzufügen“.
            extraFields = linkedMapOf("contact" to ColumnKind.Text(128), "tradeId" to ID),
        ),
        TableSpec(
            SyncTable.Outgoing,
            fixtureFields = linkedMapOf(
                "kind" to ColumnKind.Text(32),
                "refId" to ID,
                "firmId" to ID,
                "createdBy" to ID,
                "sentAt" to TIMESTAMP,
                "error" to ColumnKind.Text(64),
            ),
            extraFields = emptyMap(),
        ),
        TableSpec(
            SyncTable.Templates,
            fixtureFields = linkedMapOf(
                "id" to ID,
                "title" to ColumnKind.Text(128),
                "text" to ColumnKind.Text(1000),
                "tradeId" to ID,
            ),
            extraFields = emptyMap(),
        ),
        TableSpec(
            SyncTable.Expenses,
            fixtureFields = linkedMapOf(
                "id" to ID,
                "title" to ColumnKind.Text(255),
                "vendor" to ColumnKind.Text(128),
                "amountCents" to ColumnKind.Long_,
                "date" to ColumnKind.Text(10),
                "tradeId" to ID,
                "documentId" to ID,
            ),
            extraFields = linkedMapOf("createdBy" to ID),
        ),
        TableSpec(
            SyncTable.Budget,
            fixtureFields = linkedMapOf(
                "ownCents" to ColumnKind.Long_,
                "loanCents" to ColumnKind.Long_,
                "otherCents" to ColumnKind.Long_,
            ),
            extraFields = emptyMap(),
        ),
        TableSpec(
            SyncTable.Payments,
            fixtureFields = linkedMapOf(
                "id" to ID,
                "tradeId" to ID,
                "title" to ColumnKind.Text(255),
                "percentBp" to ColumnKind.Long_,
                "amountCents" to ColumnKind.Long_,
                "paidAt" to ColumnKind.Text(10),
                // docs/rechnungen.md: the assigned invoice and the split over the Geldquellen (JSON text).
                "documentId" to ID,
                "invoiceCents" to ColumnKind.Long_,
                "splits" to LONG_TEXT,
                // docs/ux-review-2-felder.md FE-4 (PR 112): ISO due date.
                "dueDate" to ColumnKind.Text(10),
            ),
            extraFields = linkedMapOf("createdBy" to ID),
        ),
        TableSpec(
            SyncTable.Funding,
            fixtureFields = linkedMapOf(
                "id" to ID,
                "kind" to ColumnKind.Text(16),
                "title" to ColumnKind.Text(255),
                "amountCents" to ColumnKind.Long_,
                "committed" to ColumnKind.Bool,
                "interestBp" to ColumnKind.Long_,
                "drawnCents" to ColumnKind.Long_,
                "freeUntil" to ColumnKind.Text(10),
            ),
            extraFields = linkedMapOf("createdBy" to ID),
        ),
    ).associateBy { it.table }
}
