import Foundation

/// What the user says about an imported document: kind, trade and, for an offer, the firm and its price.
struct DocumentDetails: Equatable, Sendable {
    /// Price text of an offer without an amount; it is listed but never compared.
    static let missingPrice = "Preis fehlt" // stored data: German, shown through ContentText
    /// The status of a trade whose order is placed (written by `awardOffer`).
    static let awarded = "Beauftragt" // stored data: German, shown through ContentText

    var kind: String
    var tradeId: String?
    var firm = ""
    var amount = ""
}
