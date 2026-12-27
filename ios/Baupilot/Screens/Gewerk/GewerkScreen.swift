import SwiftUI

enum GewerkAction {
    /// A document's viewer, or its PDF (M9 W9).
    case openDocument(AppRoute)
    case openCompare(String)
    case importOffer(tradeId: String)
    /// A real project's single offer, after the confirmation.
    case award(String)
}

/// Gewerk-Detail (IosGewerk.dc.html): back bar, title block, fact strip, offers, next steps, action bar.
struct GewerkScreen: View {
    let model: GewerkModel
    let backLabel: String
    let onBack: () -> Void
    let onAction: (GewerkAction) -> Void
    /// M10 N9: „…“ opens the trade menu.
    var onM10: ((M10Screen) -> Void)?
    /// DM-6 (Entscheidung G): no ⋯ when the trade menu would be empty (Handwerker).
    var showsMore = true
    @State private var confirmingAward = false

    /// The single offer the bottom button awards; a comparison wins once there are two.
    private var awardOfferId: String? { model.compareTarget == nil ? model.awardOfferId : nil }

    var body: some View {
        ScreenScaffold(kind: .detail, sectionSpacing: .medium) {
            BackBar(
                label: backLabel, action: onBack,
                trailing: showsMore
                    ? .icon(.moreHorizontal, size: 22, label: model.moreLabel, action: onM10.map { open in { open(.gewerkMenue) } })
                    : .none,
                trailingIdentifier: "ph.Gewerk.more")
            titleBlock
            FactStrip(items: model.facts.map { (label: $0.label, value: $0.value) }, style: .divided)
            offers
            steps
        } bottomBar: {
            BottomActionBar {
                PrimaryButton(
                    awardOfferId == nil ? model.compareLabel : ScreenCopy.Gewerk.awardLabel,
                    action: awardOfferId == nil ? compareAction : { confirmingAward = true })
                    .accessibilityIdentifier("trade.compare")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen.trade.\(model.tradeId)")
        .confirmationDialog(
            model.awardTitle ?? ScreenCopy.Gewerk.awardLabel + "?", isPresented: $confirmingAward, titleVisibility: .visible
        ) {
            Button("Beauftragen") { if let id = awardOfferId { onAction(.award(id)) } }
                .accessibilityIdentifier("trade.award.confirm")
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Die Firma erhält eine Auftragsmitteilung.")
        }
    }

    private var compareAction: (() -> Void)? {
        guard case let .compare(tradeId)? = model.compareTarget else { return nil }
        return { onAction(.openCompare(tradeId)) }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(model.title)
                .interText(32, .bold, tracking: -0.6)
                .foregroundStyle(Tokens.text.color)
                .accessibilityAddTraits(.isHeader)
            FlowLayout(spacing: 8, lineSpacing: 8) {
                if let firm = model.awardedFirm {
                    // FA-3: „Beauftragt“ is running/open (blue), like on the Übersicht.
                    StatusChip("\(DocumentDetails.awarded): \(firm)", kind: .running, size: .header)
                } else {
                    StatusChip(model.statusLabel, kind: .running, size: .header)
                }
                Chip(model.phaseLabel, tone: .neutral())
            }
        }
    }

    private var offers: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(model.offersHeading, style: .title(note: model.offersSummary))
            Card(padding: EdgeInsets()) {
                VStack(spacing: 0) {
                    if model.offers.isEmpty {
                        Text(ScreenCopy.Gewerk.noOffers)
                            .interText(15, .regular)
                            .foregroundStyle(Tokens.muted.color)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .padding(.horizontal, 14)
                    }
                    ForEach(Array(model.offers.enumerated()), id: \.element.id) { index, offer in
                        offerRow(offer, index: index)
                    }
                    addOfferRow
                }
            }
        }
    }

    /// UX-11: the last row of the offers card, „Angebot hinzufügen“ in `accent` beside a 38 `aSoft` tile with the 22 plus
    /// (IosGewerk.dc.html:74-80); it replaces the unlabelled „+“ of the action bar.
    private var addOfferRow: some View {
        Button(action: { onAction(.importOffer(tradeId: model.tradeId)) }) {
            HStack(spacing: 12) {
                Icon(.plusW22, size: 22, color: Tokens.accent.color)
                    .frame(width: 38, height: 38)
                    .background(Tokens.aSoft.color, in: RoundedRectangle(cornerRadius: 10))
                Text(model.addLabel)
                    .interText(15, .semibold)
                    .foregroundStyle(Tokens.accent.color)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            // CSS: 1 pt `border-top` + 12 padding = 13. The offer rows above sit 3 pt lower here than Chrome draws them
            // (fact strip and list rows are tuned to the canvas renders), so the row starts at 10 to land where the
            // rendered design (IosGewerk, IosPlanAnpassen) draws its text (UX-I5).
            .padding(EdgeInsets(top: 10, leading: 14, bottom: 12, trailing: 14))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .top) { Rectangle().fill(Tokens.border.color).frame(height: 1) }
        .accessibilityLabel(model.addLabel)
        .accessibilityIdentifier("ph.Gewerk.add")
    }

    private func offerRow(_ offer: GewerkModel.OfferRow, index: Int) -> some View {
        ListRow(
            title: offer.firm, subtitle: offer.meta,
            leading: .iconTile(.document, size: .s38),
            trailing: .amount(
                offer.price, size: 15, weight: .bold,
                color: offer.pending ? Tokens.muted : Tokens.text,
                badge: model.awardedFirm != nil && offer.firm == model.awardedFirm
                    ? StatusBadge(DocumentDetails.awarded, tone: .info, size: .mini, weight: .bold)
                    : offer.best ? StatusBadge(model.bestLabel, tone: .tag(), size: .mini, weight: .bold) : nil),
            density: .padded(v: 12), showsDivider: index > 0,
            action: documentAction(offer.target)
        )
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("trade.offer.\(offer.id)")
    }

    private func documentAction(_ target: AppRoute?) -> (() -> Void)? {
        guard let target else { return nil }
        return { onAction(.openDocument(target)) }
    }

    private var steps: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(model.stepsHeading)
                .interText(20, .bold)
                .foregroundStyle(Tokens.text.color)
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(model.steps.enumerated()), id: \.offset) { _, step in
                    ChecklistRow(title: step.label, done: step.done)
                }
            }
        }
    }
}
