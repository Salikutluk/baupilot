import SwiftUI

/// A document that is being filed: right after an import, or from its opened PDF.
struct DocumentDraft: Identifiable, Equatable {
    let id: String
    var details: DocumentDetails
    /// Firm and/or price came from the PDF's text (docs/angebot-auslesen.md); the sheet asks to check them.
    var readFromDocument = false
}

/// „Zuordnen“: kind, trade and, for an offer, firm and price. Not in the prototype; built from the form parts
/// of the M10 screens.
struct DocumentDetailsSheet: View {
    static let kinds: [(DocumentKind, String)] = [
        (.offer, "Angebot"), (.contract, "Vertrag"), (.invoice, "Rechnung"), (.plan, "Plan"),
    ]

    static let readNote = "Aus dem PDF übernommen. Bitte kurz prüfen."

    @State var draft: DocumentDraft
    let trades: [(id: String, name: String)]
    let onCancel: () -> Void
    let onSave: (DocumentDraft) -> Void
    @State private var showsPriceError = false

    private var isOffer: Bool { draft.details.kind == DocumentKind.offer.rawValue }
    private var hasAmount: Bool { draft.details.kind != DocumentKind.plan.rawValue }
    private var tradeName: String { trades.first { $0.id == draft.details.tradeId }?.name ?? "Kein Gewerk" }

    private func save() {
        var result = draft
        if !hasAmount { result.details.amount = "" }
        let amount = result.details.amount.trimmingCharacters(in: .whitespaces)
        guard amount.isEmpty || Money.parse(amount) != nil else {
            showsPriceError = true
            return
        }
        onSave(result)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                BackBar.modal(
                    cancel: "Abbrechen", title: "Zuordnen", confirm: "Sichern", onCancel: onCancel, onConfirm: save,
                    cancelIdentifier: "document.details.cancel", confirmIdentifier: "document.details.save")
                M10Segments(
                    label: "Typ", options: Self.kinds.map(\.1),
                    selected: Self.kinds.firstIndex { $0.0.rawValue == draft.details.kind } ?? 0
                ) { draft.details.kind = Self.kinds[$0].0.rawValue }
                tradeMenu
                if isOffer {
                    M10Field(label: "Firma", value: "", text: $draft.details.firm, identifier: "document.details.firm")
                }
                if hasAmount {
                    M10Field(
                        label: isOffer ? "Preis brutto" : "Betrag brutto", value: "", text: $draft.details.amount,
                        identifier: "document.details.amount", hint: "Zum Beispiel 9.800 €")
                }
                if draft.readFromDocument, hasAmount {
                    Text(Self.readNote)
                        .interText(13, .regular, lineHeight: .factor(1.4), lines: .greedy)
                        .foregroundStyle(Tokens.muted.color)
                        .accessibilityIdentifier("document.details.read")
                }
                if showsPriceError {
                    Text("Bitte einen Betrag wie 9.800 oder 9.800,50 eingeben.")
                        .interText(13, .semibold)
                        .foregroundStyle(Tokens.danger.color)
                        .accessibilityIdentifier("document.details.error")
                }
                if isOffer {
                    Text("Ab zwei Angeboten mit Preis können Sie die Angebote eines Gewerks vergleichen.")
                        .interText(13, .regular, lineHeight: .factor(1.4), lines: .greedy)
                        .foregroundStyle(Tokens.muted.color)
                }
            }
            .padding(20)
        }
        .scrollDismissesKeyboard(.interactively)
        .foregroundStyle(Tokens.text.color)
        .background(Tokens.bg.color)
        .accessibilityIdentifier("screen.document.details")
    }

    private var tradeMenu: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Gewerk").interText(13, .semibold).foregroundStyle(Tokens.muted.color)
            Menu {
                Picker("Gewerk", selection: $draft.details.tradeId) {
                    Text("Kein Gewerk").tag(String?.none)
                    ForEach(trades, id: \.id) { Text($0.name).tag(String?.some($0.id)) }
                }
            } label: {
                HStack {
                    Text(tradeName).interText(16, .regular)
                        .foregroundStyle((draft.details.tradeId == nil ? Tokens.muted : Tokens.text).color)
                    Spacer(minLength: 0)
                    Icon(.chevronRightW22, size: 16, color: Tokens.muted.color)
                }
                .padding(.horizontal, 14)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Tokens.border.color, lineWidth: 1))
            }
            .accessibilityLabel("Gewerk, \(tradeName)")
            .accessibilityIdentifier("document.details.trade")
        }
    }
}
