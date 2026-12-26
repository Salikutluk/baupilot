import SwiftUI

enum HomeAction {
    case openNotifications, openScheduleTab, openTrade(String)
    /// UX-7: a document tile opens the Dokumente tab filtered to its category (the tile label).
    case openDocuments(category: String)
    /// docs/kosten-endpreis.md: the Kosten row (live only).
    case openCosts
}

/// Übersicht (IosHome.dc.html): header with bell, phase card, trade list and document grid.
struct HomeScreen: View {
    let model: HomeModel
    let onAction: (HomeAction) -> Void
    /// docs/kosten-endpreis.md (KO-D2): „176.348 € bezahlt“ shows the Kosten row under the documents; `nil` (snapshots,
    /// demo without actions, Handwerker) keeps the reference screen.
    var costsLabel: String?
    /// docs/ux-review-maengel.md MA-21a (real projects only): „Heute wichtig“ above the phase card; empty shows none.
    var important: [String] = []
    var onImportant: (Int) -> Void = { _ in }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var phaseCard: some View {
        Card(style: .hero, padding: EdgeInsets(top: 18, leading: 18, bottom: 18, trailing: 18)) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(ScreenCopy.Home.currentPhase)
                    Spacer(minLength: 0)
                    Text(model.phaseLabel)
                }
                .interText(13, .semibold)
                .foregroundStyle(Tokens.muted.color)
                Text(model.phaseTitle)
                    .interText(24, .bold, tracking: -0.4)
                    .foregroundStyle(Tokens.text.color)
                ProgressBar(value: model.progress, style: .phase, track: Tokens.track.home)
                HStack {
                    Text(model.constructionLabel)
                    Spacer(minLength: 0)
                    Text(model.moveInLabel)
                }
                .interText(13, .regular)
                .foregroundStyle(Tokens.muted.color)
            }
        }
    }

    private var tradeList: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(
                ScreenCopy.Home.nextNeeded,
                style: .title(
                    link: SectionHeader.Link(
                        title: ScreenCopy.Home.scheduleLink, action: { onAction(.openScheduleTab) },
                        identifier: "home.schedule")))
            Card(style: .hero, padding: EdgeInsets()) {
                VStack(spacing: 0) {
                    // M10 A-P8: a real project without asks shows one muted line.
                    if model.trades.isEmpty {
                        Text(ScreenCopy.Home.nothingNeeded)
                            .interText(15, .regular)
                            .foregroundStyle(Tokens.muted.color)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .accessibilityIdentifier("home.nothingNeeded")
                    }
                    ForEach(Array(model.trades.enumerated()), id: \.offset) { index, trade in
                        ListRow(
                            title: trade.name, subtitle: trade.when,
                            leading: .textTile(trade.kw, .s48x40),
                            trailing: .badgeAndChevron(
                                StatusBadge(trade.statusLabel, tone: trade.tone.badgeTone, size: .roomy),
                                .regular),
                            titleSize: .large,
                            showsDivider: index > 0,
                            action: { onAction(.openTrade(trade.tradeId)) })
                        .accessibilityIdentifier("home.trade.\(trade.tradeId)")
                    }
                }
            }
        }
    }

    private var documents: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(ScreenCopy.Home.documents, style: .title())
            Grid(horizontalSpacing: 10, verticalSpacing: 10) {
                ForEach(0..<((model.docs.count + 1) / 2), id: \.self) { row in
                    GridRow {
                        ForEach(model.docs[(row * 2)..<min(row * 2 + 2, model.docs.count)].indices, id: \.self) { index in
                            let doc = model.docs[index]
                            DocumentTile(
                                icon: doc.icon.symbol, label: doc.label, count: doc.count,
                                action: { onAction(.openDocuments(category: doc.label)) })
                            .accessibilityIdentifier("home.doc.\(index)")
                        }
                    }
                }
            }
            if let costsLabel {
                Button { onAction(.openCosts) } label: {
                    HStack(spacing: 10) {
                        Icon(.euro, size: 20, color: Tokens.accent.color)
                        Text(CostCopy.homeRow).interText(15, .semibold).foregroundStyle(Tokens.text.color)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(costsLabel).interText(15, .semibold).foregroundStyle(Tokens.muted.color)
                        Icon(.chevronRightW22, size: 16, color: Tokens.muted.color)
                    }
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity, minHeight: 52, maxHeight: 52)
                    .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 14))
                    .contentShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("home.costs")
            }
        }
    }

    /// Kicker, title and bell. The header row (44, title bottom-aligned with the bell) is pulled up under the
    /// kicker: the stack is as tall as the header with its own kicker.
    private var header: some View {
        let titleRow: CGFloat = 44
        // Above `.large` the title's line box grows (and may pass the 44 pt row); the pull-up follows it so the kicker's
        // box and the title's box do not overlap. At `.large` this is `titleRow - lineBox(32)`, as before.
        let titleBox = LineHeight.normal.box(for: 32, category: UIContentSizeCategory(dynamicTypeSize)).box
        return VStack(alignment: .leading, spacing: 2 - (max(titleRow, titleBox) - titleBox)) {
            Text(model.projectLabel)
                .interText(13, .semibold)
                .foregroundStyle(Tokens.muted.color)
            LargeTitleHeader(
                title: ScreenCopy.Home.title,
                trailing: .bell(
                    unread: model.hasUnreadNotifications, label: model.notificationsAria,
                    action: { onAction(.openNotifications) }))
        }
    }

    /// MA-21a: a 13/600 `muted` heading over a r14 `surface` card, one 48 pt row per entry (8 pt `err` dot, 15/600
    /// text, chevron), 1 pt `border` between rows.
    private var importantCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(TodayImportant.title).interText(13, .semibold).foregroundStyle(Tokens.muted.color)
                .padding(.horizontal, 4)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(Array(important.enumerated()), id: \.offset) { index, text in
                    Button { onImportant(index) } label: {
                        HStack(spacing: 10) {
                            Circle().fill(Tokens.err.color).frame(width: 8, height: 8)
                            Text(text).interText(15, .semibold, lines: .multi).foregroundStyle(Tokens.text.color)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Icon(.chevronRightW22, size: 16, color: Tokens.muted.color)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .frame(minHeight: 48)
                        .contentShape(Rectangle())
                        .overlay(alignment: .top) {
                            if index > 0 { Rectangle().fill(Tokens.border.color).frame(height: 1) }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("home.important.\(index)")
                }
            }
            .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 14))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    var body: some View {
        ScreenScaffold(kind: .tabRoot, sectionSpacing: .loose) {
            header
            if !important.isEmpty { importantCard }
            phaseCard
            tradeList
            documents
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen.home")
    }
}
