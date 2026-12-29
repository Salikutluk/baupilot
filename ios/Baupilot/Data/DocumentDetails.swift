import Foundation

/// What the user says about an imported document: kind, trade and, for an offer, the firm and its price.
struct DocumentDetails: Equatable, Sendable {
    /// Price text of an offer without an amount; it is listed but never compared.
    static let missingPrice = String(localized: "Preis fehlt")
    /// The status of a trade whose order is placed (written by `awardOffer`).
    static let awarded = String(localized: "Beauftragt")

    var kind: String
    var tradeId: String?
    var firm = ""
    var amount = ""
}
