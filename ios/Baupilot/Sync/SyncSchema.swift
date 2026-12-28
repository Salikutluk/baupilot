import Foundation

enum SyncSchema {
    static let databaseId = "baupilot"

    enum Table: String, CaseIterable, Sendable {
        case projects, members, trades, offers, documents, inspections
        case steps, defects, signatures, notifications, photos, protocols
        /// M9 (backend, Android): firm contacts and the mails `firm-mail` sends. iOS syncs them; nothing reads them yet.
        case firms, outgoing
        /// M10 (approved 06.12.2026): defect text templates of a project („Vorlage anlegen“).
        case templates
        /// docs/kosten-endpreis.md (KO-D4): own expenses and the project's budget, lead roles only.
        case expenses, budget
        /// docs/abschlagszahlungen.md: the installments of a trade, lead roles only.
        case payments
        /// docs/finanzierung.md: the Geldquellen of the project, lead roles only.
        case funding
    }

    enum Bucket: String, Sendable {
        case photos, pdfs
    }

    /// Remote column type. Sizes are the minimum the backend column must offer.
    enum Kind: Equatable, Sendable {
        case text(Int)
        case json(Int)
        case long
        case bool
        case longText(maxBytes: Int)
    }

    struct Column: Equatable, Sendable {
        let name: String
        let kind: Kind

        init(_ name: String, _ kind: Kind) {
            self.name = name
            self.kind = kind
        }
    }

    /// Columns present on every remote row.
    static let commonColumns: [Column] = [
        Column("projectId", .text(64)),
        Column("sortKey", .long),
        Column("stamps", .longText(maxBytes: 1_000_000)),
        Column("deleted", .bool),
    ]

    private static let id = Kind.text(64)
    private static let timestamp = Kind.text(40)
    private static let longText = Kind.longText(maxBytes: 1_000_000)

    /// Exactly the stored property names of the fixture record type, in declaration order.
    static func fixtureColumns(_ t: Table) -> [Column] {
        switch t {
        case .projects:
            [
                Column("id", id),
                Column("buildingType", .text(64)),
                Column("address", .text(255)),
                Column("constructionStart", .text(32)),
                Column("moveIn", .text(32)),
                Column("phase", .json(512)),
                Column("unreadNotifications", .long),
                Column("owner", .json(1024)),
            ]
        case .members:
            [
                Column("userId", id),
                Column("role", .text(16)),
            ]
        case .trades:
            [
                Column("id", id),
                Column("name", .text(128)),
                Column("phase", .long),
                Column("window", .json(128)),
                Column("scheduleState", .text(32)),
                Column("askNow", .bool),
                Column("weekLabel", .text(64)),
                Column("statusLabel", .text(128)),
                Column("detail", longText),
            ]
        case .offers:
            [
                Column("id", id),
                Column("tradeId", id),
                Column("firm", .text(128)),
                Column("price", .text(64)),
                Column("best", .bool),
                Column("pending", .bool),
                Column("meta", .json(512)),
                Column("documentId", id),
                Column("firmId", id),
            ]
        case .documents:
            [
                Column("id", id),
                Column("kind", .text(32)),
                Column("tradeId", id),
                Column("title", .text(255)),
                Column("meta", .json(512)),
                Column("amount", .text(64)),
                Column("viewer", longText),
                Column("statusLabel", .text(128)),
                Column("due", .text(64)),
            ]
        case .inspections:
            [
                Column("tradeId", id),
                Column("name", .text(128)),
                Column("sub", .json(512)),
                Column("status", .text(32)),
                Column("route", .text(255)),
            ]
        case .steps:
            [
                Column("stepKey", .text(128)),
                Column("tradeId", id),
                Column("status", .text(16)),
                Column("values", .json(2048)),
                Column("capturedAt", timestamp),
            ]
        case .defects:
            [
                Column("id", id),
                Column("tradeId", id),
                Column("trade", .json(512)),
                Column("title", .text(255)),
                Column("deadline", .text(32)),
                Column("deadlineLabel", .text(64)),
                Column("dueLabel", .text(64)),
                Column("urgency", .text(32)),
                Column("meta", .text(255)),
                Column("photos", .long),
                Column("severity", .text(32)),
                Column("description", .text(2048)),
                Column("elementId", id),
                Column("responsible", .text(128)),
                Column("notifyByEmail", .bool),
            ]
        case .signatures:
            [
                Column("inspectionId", id),
                Column("role", .text(16)),
                Column("name", .text(128)),
                Column("strokes", longText),
                Column("signedAt", timestamp),
            ]
        case .notifications:
            [
                Column("id", id),
                Column("kind", .text(32)),
                Column("title", .text(255)),
                Column("text", .text(512)),
                Column("when", .text(64)),
                Column("unread", .bool),
                Column("target", .text(255)),
            ]
        case .photos:
            [
                Column("ownerTable", .text(16)),
                Column("ownerId", id),
                Column("fileId", id),
                Column("sha256", .text(64)),
                Column("takenAt", timestamp),
                Column("bytes", .long),
            ]
        case .protocols:
            [
                Column("inspectionId", id),
                Column("fileId", id),
                Column("fileSha256", .text(64)),
                Column("contentSha256", .text(64)),
                Column("contentJson", longText),
                Column("createdAt", timestamp),
            ]
        case .firms:
            [
                Column("id", id),
                Column("name", .text(128)),
                Column("email", .text(254)),
                Column("phone", .text(32)),
            ]
        case .outgoing:
            [
                Column("kind", .text(32)),
                Column("refId", id),
                Column("firmId", id),
                Column("createdBy", id),
                Column("sentAt", timestamp),
                Column("error", .text(64)),
            ]
        case .templates:
            [Column("id", id), Column("title", .text(128)), Column("text", .text(1000)), Column("tradeId", id)]
        case .expenses:
            [
                Column("id", id), Column("title", .text(255)), Column("vendor", .text(128)), Column("amountCents", .long),
                Column("date", .text(10)), Column("tradeId", id),
                // Backend column of P4 (docs/ux-review-2-felder.md); no screen reads it yet.
                Column("documentId", id),
            ]
        case .budget:
            [Column("ownCents", .long), Column("loanCents", .long), Column("otherCents", .long)]
        case .payments:
            [
                Column("id", id), Column("tradeId", id), Column("title", .text(255)), Column("percentBp", .long),
                Column("amountCents", .long), Column("paidAt", .text(10)),
                // docs/rechnungen.md: the assigned invoice, its amount (cents) and the split over the Geldquellen (JSON).
                Column("documentId", id), Column("invoiceCents", .long), Column("splits", longText),
                // docs/ux-review-2-felder.md FE-4.
                Column("dueDate", .text(10)),
            ]
        case .funding:
            [
                Column("id", id), Column("kind", .text(16)), Column("title", .text(255)), Column("amountCents", .long),
                Column("committed", .bool), Column("interestBp", .long), Column("drawnCents", .long), Column("freeUntil", .text(10)),
            ]
        }
    }

    /// Sync-only columns that never reach a fixture decoder.
    static func extraColumns(_ t: Table) -> [Column] {
        switch t {
        case .documents:
            [
                Column("fileId", id),
                Column("fileSha256", .text(64)),
                Column("sizeBytes", .long),
                Column("origin", .text(16)),
                Column("importedAt", timestamp),
                // docs/rechnungen.md: what was read from an invoice PDF.
                Column("invoiceNumber", .text(64)),
                Column("invoiceDate", .text(10)),
                Column("invoiceFinal", .bool),
            ]
        case .inspections:
            [
                Column("signedAt", timestamp),
                Column("protocolId", id),
            ]
        case .defects:
            [
                Column("stepKey", .text(128)),
                Column("origin", .text(16)),
                Column("status", .text(16)),
                Column("resolvedAt", timestamp),
                Column("resolvedBy", id),
                // docs/ux-review-2-felder.md FE-7: the fileId of the resolution's photo.
                Column("resolvedPhotoId", .text(64)),
            ]
        case .notifications:
            [Column("group", .text(128)), Column("readAt", timestamp)]
        case .offers:
            // `analysis`: what the function `offer-analysis` read from the offer's PDF (JSON text).
            [Column("state", .text(16)), Column("awardedAt", timestamp), Column("analysis", longText)]
        case .projects:
            // M10 N3: the name and the Bauweise of „Bauvorhaben anlegen“ (Android; iOS syncs them).
            // docs/haus-fragen.md: the answer to „Bekommt Ihr Haus einen Keller?“ („yes“, „no“, „open“).
            [Column("name", .text(128)), Column("construction", .text(32)), Column("basement", .text(8))]
        case .trades:
            // M10 (approved 06.12.2026): „Termine bearbeiten“ (ISO dates and the two switches).
            [
                Column("startDate", .text(10)), Column("endDate", .text(10)), Column("acceptanceDate", .text(10)),
                Column("showInSchedule", .bool), Column("remind", .bool),
                // The AI comparison of the trade's offers, written by `offer-analysis` (JSON text).
                Column("offerComparison", longText),
                // docs/kosten-endpreis.md: the price paid in the end (cents) and the day it was entered (ISO).
                Column("finalPriceCents", .long), Column("finalPriceAt", .text(10)),
                // docs/eigenleistung.md: the owners do the trade themselves; only material counts, estimated in cents.
                Column("selfPerformed", .bool), Column("materialEstimateCents", .long),
                // docs/haus-fragen.md: an optional trade (dashed in the Zeitplan, not counted in phase and forecast).
                Column("optional", .bool),
            ]
        case .firms:
            // M10 (approved 06.12.2026): contact person and trade of „Firma hinzufügen“.
            [Column("contact", .text(128)), Column("tradeId", id)]
        case .expenses, .payments, .funding:
            [Column("createdBy", id)]
        case .members, .steps, .signatures, .photos, .protocols, .outgoing, .templates, .budget:
            []
        }
    }
}
