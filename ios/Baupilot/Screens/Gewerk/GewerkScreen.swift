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
    @State private var confirmingAward = false

    /// The single offer the bottom button awards; a comparison wins once there are two.
    private var awardOfferId: String? { model.compareTarget == nil ? model.awardOfferId : nil }

    var body: some View {
        ScreenScaffold(kind: .detail, sectionSpacing: .medium) {
            BackBar(
                label: backLabel, action: onBack,
                trailing: .icon(.moreHorizontal, size: 22, label: model.moreLabel, action: onM10.map { open in { open(.gewerkMenue) } }),
                trailingIdentifier: "ph.Gewerk.more")
            titleBlock
            FactStrip(items: model.facts.map { (label: $0.label, value: $0.value) }, style: .divided)
            offers
            steps
        } bottomBar: {
            BottomActionBar {
                HStack(spacing: 10) {
                    PrimaryButton(
                        awardOfferId == nil ? model.compareLabel : ScreenCopy.Gewerk.awardLabel,
                        action: awardOfferId == nil ? compareAction : { confirmingAward = true })
                        .accessibilityIdentifier("trade.compare")
                    SecondaryIconButton(
                        icon: .plusW22, label: model.addLabel,
                        action: { onAction(.importOffer(tradeId: model.tradeId)) })
                        .accessibilityIdentifier("ph.Gewerk.add")
                }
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
                    Chip("\(DocumentDetails.awarded): \(firm)", tone: .ok)
                } else {
                    Chip(model.statusLabel, tone: .accent)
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
                }
            }
        }
    }

    private func offerRow(_ offer: GewerkModel.OfferRow, index: Int) -> some View {
        ListRow(
            title: offer.firm, subtitle: offer.meta,
            leading: .iconTile(.document, size: .s38),
            trailing: .amount(
                offer.price, size: 15, weight: .bold,
                color: offer.pending ? Tokens.muted : Tokens.text,
                badge: model.awardedFirm != nil && offer.firm == model.awardedFirm
                    ? StatusBadge(DocumentDetails.awarded, tone: .ok, size: .mini, weight: .bold)
                    : offer.best ? StatusBadge(model.bestLabel, tone: .ok, size: .mini, weight: .bold) : nil),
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
