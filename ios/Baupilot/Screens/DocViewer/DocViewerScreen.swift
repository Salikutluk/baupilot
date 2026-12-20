import SwiftUI

enum DocViewerAction {
    case openCompare(String)
    /// M9 W9: the share button.
    case share
    /// M9 W11: a new trade or kind from the system choice of a fact row.
    case change(tradeId: String?, kind: String?)
}

/// Dokument-Viewer (IosDokViewer.dc.html): back bar with share, title, page well, page footer,
/// facts card and the compare action bar. Own layout: the well bleeds the gutter.
struct DocViewerScreen: View {
    let model: DocViewerModel
    let backLabel: String
    let onBack: () -> Void
    let onAction: (DocViewerAction) -> Void
    /// M9: share and the fact rows act only with live actions; otherwise they stay placeholders.
    var live = false
    /// M9 W11: the choices of the „Gewerk“ row (trade id, name) and the „Typ“ row (kind, label).
    var trades: [(id: String, label: String)] = []
    var kinds: [(id: String, label: String)] = []

    @State private var choosingTrade = false
    @State private var choosingKind = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Tokens.bg.color
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 0) {
                    header
                    well
                    footer
                    facts
                }
                .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 110)
            }
            .scrollIndicators(.hidden)
            BottomActionBar {
                PrimaryButton(model.compareLabel, action: compareAction)
                    .accessibilityIdentifier("document.compare")
            }
        }
        .foregroundStyle(Tokens.text.color)
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen.document.\(model.id)")
    }

    private var compareAction: (() -> Void)? {
        guard case let .compare(tradeId)? = model.compareTarget else { return nil }
        return { onAction(.openCompare(tradeId)) }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            BackBar(
                label: backLabel, action: onBack,
                trailing: .icon(.share, size: 22, label: model.shareLabel, action: live ? { onAction(.share) } : nil),
                trailingIdentifier: "ph.DokViewer.share")
            DetailTitle(model.title, subtitle: model.subtitle, style: .size22)
        }
        .padding(EdgeInsets(top: 50, leading: 20, bottom: 0, trailing: 20))
    }

    private var well: some View {
        DocumentPreview(
            issuerName: model.issuerName, issuerAddress: model.issuerAddress,
            number: model.number, reference: model.reference,
            lines: model.lines.map { DocumentPreview.Line(pos: $0.pos, text: $0.text, sum: $0.sum) },
            totalLabel: model.totalLabel, total: model.total, accessibilityLabel: model.pageLabel
        )
        .padding(.vertical, 18)
        .frame(maxWidth: .infinity)
        .background(Tokens.well.color)
        .padding(.top, 14)
    }

    private var footer: some View {
        Text(model.pageFooter)
            .interText(12, .semibold)
            .foregroundStyle(Tokens.muted.color)
            .frame(maxWidth: .infinity)
            .padding(.top, 8)
    }

    private var facts: some View {
        Card(padding: EdgeInsets()) {
            VStack(spacing: 0) {
                ForEach(Array(model.facts.enumerated()), id: \.offset) { index, fact in
                    let row = factRow(fact, isAmount: index == model.facts.count - 1, showsDivider: index > 0)
                    if live, index < 2 {
                        choiceRow(row, fact: fact, choices: index == 0 ? trades : kinds, isTrade: index == 0)
                            .accessibilityIdentifier("ph.DokViewer.fact.\(index)")
                    } else {
                        row.accessibilityIdentifier("ph.DokViewer.fact.\(index)")
                    }
                }
            }
        }
        .padding(EdgeInsets(top: 10, leading: 20, bottom: 0, trailing: 20))
    }

    /// M9 W11: the row opens a system choice; a pick changes the trade (row 0) or the kind (row 1).
    private func choiceRow(
        _ row: some View, fact: LabeledValue, choices: [(id: String, label: String)], isTrade: Bool
    ) -> some View {
        let shown = isTrade ? $choosingTrade : $choosingKind
        return Button { shown.wrappedValue = true } label: { row.contentShape(Rectangle()) }
            .buttonStyle(.plain)
            .confirmationDialog(fact.label, isPresented: shown, titleVisibility: .visible) {
                ForEach(choices, id: \.id) { choice in
                    Button(choice.label) {
                        onAction(isTrade ? .change(tradeId: choice.id, kind: nil) : .change(tradeId: nil, kind: choice.id))
                    }
                }
                Button("Abbrechen", role: .cancel) {}
            }
    }

    /// 15 pt label and value, value 600 (700 on the amount row); ListRow's value is 13 pt muted.
    private func factRow(_ fact: LabeledValue, isAmount: Bool, showsDivider: Bool) -> some View {
        VStack(spacing: 0) {
            if showsDivider {
                Rectangle().fill(Tokens.border.color).frame(height: 1)
            }
            HStack(spacing: 12) {
                Text(fact.label)
                    .interText(15, .regular)
                    .foregroundStyle(Tokens.text.color)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(fact.value)
                    .interText(15, isAmount ? .bold : .semibold)
                    .foregroundStyle(Tokens.text.color)
                    .lineLimit(1)
                    .fixedSize()
                Icon(.chevronRightW24, size: 14, color: Tokens.muted.color)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 46)
        }
        .accessibilityElement(children: .combine)
    }
}
