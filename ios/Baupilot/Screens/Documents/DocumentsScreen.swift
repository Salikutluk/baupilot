import SwiftUI

enum DocumentsAction {
    /// A document's viewer, or its PDF (M9 W9).
    case openDocument(AppRoute)
    case importDocument(kind: DocumentKind)
}

/// Dokumente (IosDokumente.dc.html): title with add button, search, type filters, invoice hint and the document list.
struct DocumentsScreen: View {
    let model: DocumentsModel
    @Binding var filter: Int
    let onAction: (DocumentsAction) -> Void

    /// D8: the search field starts empty and filters nothing.
    @State private var query = ""
    /// M9 W1: the query filters the rows only with live actions; the snapshots ignore it.
    var live = false
    /// M10 N8: „Nach Gewerk“.
    var onM10: ((M10Screen) -> Void)?

    private var filterIdentifiers: [String] {
        model.filters.map { "documents.filter.\($0.kind?.rawValue ?? "all")" }
    }

    /// D20: the import takes the active filter's category, `plan` for "Alle".
    private var importKind: DocumentKind {
        guard model.filters.indices.contains(filter) else { return .plan }
        return model.filters[filter].kind ?? .plan
    }

    private struct Style {
        let icon: BaupilotIcon
        let background: ColorToken
        let foreground: ColorToken
    }

    private func style(_ kind: DocumentKind) -> Style {
        switch kind {
        case .offer: return Style(icon: DocIcon.document.symbol, background: Tokens.iSoft, foreground: Tokens.iFg)
        case .contract: return Style(icon: DocIcon.contract.symbol, background: Tokens.oSoft, foreground: Tokens.oFg)
        case .invoice: return Style(icon: DocIcon.receipt.symbol, background: Tokens.aSoft, foreground: Tokens.aFg)
        case .plan: return Style(icon: DocIcon.map.symbol, background: Tokens.pSoft, foreground: Tokens.pFg)
        }
    }

    @ViewBuilder private var banner: some View {
        // M10 A-P8: a real project has no hint card.
        if let banner = model.banner {
        HintCard(
            icon: .clockW22, title: banner.title, subtitle: banner.sub, amount: banner.amount,
            // docs/ux-review-2-farbe.md FA-3: the due invoice is amber, not accent.
            background: Tokens.wSoft, tileBackground: Tokens.wFg.core, tileForeground: Tokens.wSoft,
            subtitleColor: Tokens.wFg.core, action: live ? { openBanner() } : nil)
        .accessibilityIdentifier("ph.Dokumente.hint")
        }
    }

    /// M10 A-P5 (live only): the hint opens its invoice when it has a viewer or a file, else the „Rechnungen“ filter.
    private func openBanner() {
        if let target = model.rows.first(where: { $0.id == model.banner?.documentId })?.target {
            onAction(.openDocument(target))
        } else if let invoices = model.filters.firstIndex(where: { $0.kind == .invoice }) {
            filter = invoices
        }
    }

    private func row(_ row: DocumentsModel.Row, index: Int) -> some View {
        let style = style(row.kind)
        var action: (() -> Void)?
        if let target = row.target {
            action = { onAction(.openDocument(target)) }
        }
        return ListRow(
            title: row.title, subtitle: row.meta,
            leading: .iconTile(style.icon, size: .s38, bg: style.background, fg: style.foreground),
            trailing: row.amount.map {
                .amount($0, size: 14, weight: .semibold, color: row.kind == .invoice ? Tokens.aFg : Tokens.text)
            } ?? .none,
            density: .padded(v: 11),
            showsDivider: index > 0,
            action: action
        )
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("documents.row.\(row.id)")
    }

    private var recent: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(
                model.recentLabel,
                style: .title(link: SectionHeader.Link(title: model.byTradeLabel, action: onM10.map { open in { open(.dokumenteNachGewerk) } }, identifier: "ph.Dokumente.bytrade")))
            // docs/ux-review-feedback.md FB-19b: no document at all, or none of the chosen kind (a search is left alone).
            if model.rows.isEmpty {
                EmptyState(
                    ScreenCopy.Empty.documents, action: ScreenCopy.Empty.documentsAction, identifier: "documents.empty",
                    onAction: { onAction(.importDocument(kind: importKind)) })
            } else if model.filters[safe: filter]?.kind != nil, model.rows(filter: filter).isEmpty {
                EmptyState(
                    ScreenCopy.Empty.filter, action: ScreenCopy.Empty.filterAction, identifier: "documents.empty",
                    onAction: { filter = model.filters.firstIndex { $0.kind == nil } ?? 0 })
            } else {
                Card(padding: EdgeInsets()) {
                    VStack(spacing: 0) {
                        let rows = model.rows(filter: filter, query: live ? query : "")
                        ForEach(Array(rows.enumerated()), id: \.element.id) { index, item in
                            row(item, index: index)
                        }
                    }
                }
            }
        }
    }

    var body: some View {
        ScreenScaffold(kind: .tabRoot) {
            // NV-12: the count line under the title, the filled „+“ beside the avatar (IosDokumente:18-31).
            TabRootHeader(title: model.title, sub: model.kicker) {
                AddButton(label: model.addLabel, iconSize: 20, action: { onAction(.importDocument(kind: importKind)) })
                    .accessibilityIdentifier("ph.Dokumente.add")
            }
            SearchField(
                text: $query, placeholder: model.searchPlaceholder, accessibilityLabel: model.searchLabel,
                background: Tokens.chip.dokumente)
            .accessibilityIdentifier("documents.search")
            FilterChips(
                items: model.filters.map(\.text), selection: filter, accessibilityLabel: model.filtersLabel,
                inactive: Tokens.chip.dokumente, identifiers: filterIdentifiers
            ) { filter = $0 }
            banner
            recent
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen.documents")
    }
}
