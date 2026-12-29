import SwiftUI

/// docs/gewerke-verwalten.md „Gewerk hinzufügen“ (IosGewerkHinzufuegen.dc.html, screen 63) and the Zeitplan „+“.
enum TradeNewCopy {
    static let addLabel = String(localized: "Gewerk hinzufügen")
    static let title = String(localized: "Neues Gewerk")
    static let cancel = String(localized: "Abbrechen")
    static let add = String(localized: "Hinzufügen")
    static let name = String(localized: "Name")
    static let suggestions = String(localized: "Vorschläge")
    static let after = String(localized: "Einordnen nach")
    static let start = String(localized: "Beginn (optional)")
    static let end = String(localized: "Ende (optional)")
    static let open = String(localized: "offen")
    static let note = String(localized: "Das Gewerk startet als „geplant“. Angebote, Firma und Termine tragen Sie danach im Gewerk ein, ")
        + String(localized: "Prüfpunkte legen Sie in der Prüfung selbst an.")
    /// The suggestions after the deleted and the missing standard trades.
    static let extra = [String(localized: "Photovoltaik"), String(localized: "Trockenbau"), String(localized: "Bodenleger"), String(localized: "Gerüstbau"), String(localized: "Küche"), String(localized: "Treppe")]
    /// The prototype's sample (snapshots, gallery).
    static let sampleName = String(localized: "Photovoltaik")
    static let sampleAfter = String(localized: "Dachdecker")
    static let sampleStart = "01.12.2026"
    /// „Gewerk löschen“ (GV-I2: the alert iOS lacked so far; Android's system dialog has the same texts).
    static let deleteTitle = String(localized: "Gewerk löschen?")
    static let deleteConfirm = String(localized: "Löschen")
    static func deleteMessage(_ name: String) -> String {
        String(localized: "„\(name)“ verschwindet aus Zeitplan, Kosten und Prüfungen. Angebote und Dokumente bleiben unter Dokumente, ")
            + String(localized: "Ausgaben unter Kosten. Über „Gewerk hinzufügen“ holen Sie es mit allen Daten zurück.")
    }
}

/// Name, suggestions (a tap fills the name), „Einordnen nach“ over `trades`, optional Beginn/Ende („TT.MM.JJJJ“), note.
struct TradeNewScreen: View {
    var suggestions: [String] = TradeNewCopy.extra
    var trades: [String] = [TradeNewCopy.sampleAfter]
    /// `after` is an index into `trades`, -1 without trades. `nil`: the prototype's fixed sample (snapshots).
    var onAdd: ((_ name: String, _ after: Int, _ start: String, _ end: String) -> Void)?
    var onCancel: () -> Void = {}

    @State private var name = ""
    @State private var start = ""
    @State private var end = ""
    @State private var after: Int?

    private var live: Bool { onAdd != nil }

    var body: some View {
        let shownName = live ? name : TradeNewCopy.sampleName
        let index = after ?? trades.count - 1
        M10Frame(screen: .gewerkHinzufuegen) {
            BackBar.modal(
                cancel: TradeNewCopy.cancel, title: TradeNewCopy.title, confirm: TradeNewCopy.add, onCancel: onCancel,
                onConfirm: onAdd.map { add in { add(name, trades.isEmpty ? -1 : index, start, end) } },
                cancelIdentifier: "m10.cancel", confirmIdentifier: "trade.new.add")
            if live {
                M10Field(label: TradeNewCopy.name, value: "", text: $name, identifier: "trade.new.name")
            } else {
                M10Field(label: TradeNewCopy.name, value: shownName)
            }
            VStack(alignment: .leading, spacing: 8) {
                Text(TradeNewCopy.suggestions).interText(13, .semibold).foregroundStyle(Tokens.muted.color)
                FlowLayout(spacing: 8, lineSpacing: 8) {
                    ForEach(Array(suggestions.enumerated()), id: \.offset) { offset, suggestion in
                        chip(suggestion, on: suggestion.lowercased() == shownName.trimmingCharacters(in: .whitespaces).lowercased())
                            .accessibilityIdentifier("trade.new.chip.\(offset)")
                    }
                }
                .accessibilityElement(children: .contain)
                .accessibilityLabel(TradeNewCopy.suggestions)
            }
            picker(trades.indices.contains(index) ? trades[index] : "")
            HStack(spacing: 12) {
                dateField(TradeNewCopy.start, live ? nil : TradeNewCopy.sampleStart, $start, "trade.new.start")
                dateField(TradeNewCopy.end, live ? nil : "", $end, "trade.new.end")
            }
            M10Note(text: TradeNewCopy.note)
        }
    }

    /// 36 high, padding 0 14, radius 18; `chip`, or `aSoft`/`aFg` 600 when chosen (IosGewerkHinzufuegen:31).
    private func chip(_ text: String, on: Bool) -> some View {
        Button {
            if live { name = text }
        } label: {
            Text(text).interText(14, on ? .semibold : .medium)
                .foregroundStyle((on ? Tokens.aFg : Tokens.text).color)
                .fixedSize()
                .padding(.horizontal, 14)
                .frame(height: 36)
                .background((on ? Tokens.aSoft : Tokens.chip.core).color, in: Capsule())
                .contentShape(Rectangle().inset(by: -4))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    /// „Einordnen nach“: the chosen trade and a 14 `muted` arrow; live a menu over the trades.
    private func picker(_ value: String) -> some View {
        let box = HStack {
            Text(value).interText(16, .regular).foregroundStyle(Tokens.text.color)
            Spacer(minLength: 8)
            Icon(.chevronDown, size: 14, color: Tokens.muted.color)
        }
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity, minHeight: 48)
        .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Tokens.fieldBorder.color, lineWidth: 1))
        .contentShape(Rectangle())
        return VStack(alignment: .leading, spacing: 6) {
            Text(TradeNewCopy.after).interText(13, .semibold).foregroundStyle(Tokens.muted.color)
            if live {
                Menu {
                    ForEach(Array(trades.enumerated()), id: \.offset) { offset, trade in
                        Button(trade) { after = offset }
                    }
                } label: { box }
                .accessibilityLabel(TradeNewCopy.after)
                .accessibilityValue(value)
                .accessibilityIdentifier("trade.new.after")
            } else {
                box.accessibilityElement(children: .combine)
            }
        }
    }

    /// A Beginn/Ende field: live editable with „offen“ as prompt; the sample shows `sample`, or a muted „offen“.
    private func dateField(_ label: String, _ sample: String?, _ text: Binding<String>, _ identifier: String) -> some View {
        Group {
            if let sample {
                M10Field(label: label, value: sample.isEmpty ? TradeNewCopy.open : sample, muted: sample.isEmpty)
            } else {
                M10Field(label: label, value: "", text: text, identifier: identifier, prompt: TradeNewCopy.open, date: .day(removable: true))
            }
        }
        .frame(maxWidth: .infinity)
    }
}
