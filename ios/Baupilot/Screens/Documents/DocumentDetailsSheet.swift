import SwiftUI

/// A document that is being filed: right after an import, or from its opened PDF.
struct DocumentDraft: Identifiable, Equatable {
    let id: String
    var details: DocumentDetails
    /// Firm and/or price came from the PDF's text (docs/angebot-auslesen.md); the sheet asks to check them.
    var readFromDocument = false
    /// Right after an import: the PDF is still being read; the sheet shows that and fills the fields when done.
    var reading = false

    /// The end of reading: the found firm and price fill the empty fields, and the form replaces the reading state.
    mutating func finishReading(with suggestion: DocumentSuggestion?) {
        if let suggestion, !suggestion.isEmpty {
            details = suggestion.filling(details)
            readFromDocument = true
        }
        reading = false
    }
}

/// „Zuordnen“: kind, trade and, for an offer, firm and price. Not in the prototype; built from the form parts
/// of the M10 screens.
struct DocumentDetailsSheet: View {
    static let kinds: [(DocumentKind, String)] = [
        (.offer, String(localized: "Angebot")), (.contract, String(localized: "Vertrag")), (.invoice, String(localized: "Rechnung")), (.plan, String(localized: "Plan")),
    ]

    static let readNote = String(localized: "Aus dem PDF übernommen. Bitte kurz prüfen.")
    static let readingTitle = String(localized: "PDF wird gelesen …")
    static let readingText = String(localized: "Firma und Preis werden aus dem Dokument übernommen. Das dauert nur einen Moment.")

    @State var draft: DocumentDraft
    let trades: [(id: String, name: String)]
    /// Reads firm and price while `draft.reading`; `nil` (snapshots, demo) never reads.
    var read: (() async -> DocumentSuggestion?)? = nil
    let onCancel: () -> Void
    let onSave: (DocumentDraft) -> Void
    /// docs/ux-review-rollen.md RO-24b: a Handwerker sees the offer price read-only, with the quiet line under it.
    var priceLocked = false
    @State private var showsPriceError = false

    private var isOffer: Bool { draft.details.kind == DocumentKind.offer.rawValue }
    private var hasAmount: Bool { draft.details.kind != DocumentKind.plan.rawValue }
    private var tradeName: String { trades.first { $0.id == draft.details.tradeId }?.name ?? String(localized: "Kein Gewerk") }

    private func save() {
        guard !draft.reading else { return }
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
                    cancel: String(localized: "Abbrechen"), title: String(localized: "Zuordnen"), confirm: String(localized: "Sichern"), onCancel: onCancel, onConfirm: save,
                    cancelIdentifier: "document.details.cancel", confirmIdentifier: "document.details.save")
                if draft.reading {
                    readingState
                } else {
                    form
                }
            }
            .padding(20)
        }
        .scrollDismissesKeyboard(.interactively)
        .foregroundStyle(Tokens.text.color)
        .background(Tokens.bg.color)
        .accessibilityIdentifier("screen.document.details")
        .task {
            guard draft.reading else { return }
            draft.finishReading(with: await read?())
        }
    }

    /// docs/angebot-auslesen.md AA-6: what the user sees while the PDF is read (a scan can take a few seconds).
    private var readingState: some View {
        VStack(spacing: 12) {
            ProgressView()
                .controlSize(.large)
                .tint(Tokens.accent.color)
            Text(Self.readingTitle)
                .interText(17, .semibold)
                .foregroundStyle(Tokens.text.color)
            Text(Self.readingText)
                .interText(14, .regular, lineHeight: .factor(1.4), lines: .greedy)
                .foregroundStyle(Tokens.muted.color)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 80)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("document.details.reading")
    }

    @ViewBuilder private var form: some View {
        M10Segments(
            label: String(localized: "Typ"), options: Self.kinds.map(\.1),
            selected: Self.kinds.firstIndex { $0.0.rawValue == draft.details.kind } ?? 0
        ) { draft.details.kind = Self.kinds[$0].0.rawValue }
        tradeMenu
        if isOffer {
            M10Field(label: String(localized: "Firma"), value: "", text: $draft.details.firm, identifier: "document.details.firm")
        }
        if hasAmount {
            let locked = priceLocked && isOffer
            M10Field(
                label: isOffer ? String(localized: "Preis brutto") : String(localized: "Betrag brutto"), value: "", text: $draft.details.amount,
                identifier: "document.details.amount", hint: locked ? nil : String(localized: "Zum Beispiel 9.800 €"))
            .locked(locked)
            if locked { QuietLine(ScreenCopy.Roles.offerPrice, identifier: "document.details.price.locked") }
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
            .accessibilityLabel("Gewerk, \(ContentText.shared.display(tradeName))")
            .accessibilityIdentifier("document.details.trade")
        }
    }
}
