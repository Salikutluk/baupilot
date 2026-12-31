import SwiftUI

/// docs/ux-review-maengel.md MA-16b, screen 69 „Protokoll prüfen“ (IosProtokollPruefen.dc.html): what the protocol
/// will hold, between screen 14 and the sign-off. The finish button („Protokoll abschließen“ since UX4-D) is never disabled.
struct ProtocolReviewModel: Equatable {
    struct Signature: Equatable {
        let role: String
        let name: String
        let present: Bool
    }

    let inspectionId: String
    let subtitle: String
    let checked: String
    let result: String
    let defects: [SignOffModel.ReservedDefect]
    let signatures: [Signature]

    static let title = String(localized: "Protokoll prüfen")
    static let checks = String(localized: "Prüfpunkte")
    static let signaturesTitle = String(localized: "Unterschriften")
    static let present = String(localized: "vorhanden")
    static let missing = String(localized: "fehlt")
    /// docs/ux-review-4.md UX4-D (VORLÄUFIG): was „Verbindlich abschließen“.
    static let finish = String(localized: "Protokoll abschließen")
    static let back = String(localized: "Zurück")
    static func defectsTitle(_ count: Int) -> String { String(localized: "Offene Mängel (\(count))") }

    /// `checkedTotal` (real projects) reads „12 von 14 geprüft“; the demo keeps „13 geprüft“.
    init(signOff: SignOffModel, tradeName: String, today: String, owner: Bool, craftsman: Bool) {
        inspectionId = signOff.inspectionId
        let date = signOff.subtitle.range(of: #"\d{2}\.\d{2}\.\d{4}"#, options: .regularExpression).map { String(signOff.subtitle[$0]) }
        subtitle = "\(tradeName) · \(date ?? today)"
        let stat = { (i: Int) in signOff.stats[safe: i].map { "\($0.value) \($0.label)" } ?? "" }
        let done = signOff.stats.first?.value ?? "0"
        checked = signOff.checkedTotal.map { String(localized: "\(done) von \($0) geprüft") } ?? stat(0)
        result = [stat(1), stat(2)].filter { !$0.isEmpty }.joined(separator: " · ")
        defects = signOff.defects
        signatures = [
            Signature(role: signOff.craftsmanLabel, name: signOff.craftsmanName, present: signOff.craftsmanSample || craftsman),
            Signature(role: signOff.ownerLabel, name: signOff.ownerName, present: owner),
        ]
    }
}

struct ProtocolReviewScreen: View {
    let model: ProtocolReviewModel
    let backLabel: String
    let onBack: () -> Void
    let onFinish: () -> Void

    var body: some View {
        ScreenScaffold(kind: .detail) {
            BackBar(label: backLabel, action: onBack)
            DetailTitle(ProtocolReviewModel.title, subtitle: model.subtitle, style: .size28)
            section(ProtocolReviewModel.checks) {
                HStack(spacing: 10) {
                    Icon(.checkW35, size: 12, color: Tokens.okInk.core.color)
                        .frame(width: 22, height: 22)
                        .background(Tokens.ok.core.color, in: Circle())
                        .accessibilityHidden(true)
                    twoLines(model.checked, model.result)
                }
                .padding(.horizontal, 14)
                .frame(minHeight: 52)
                .accessibilityElement(children: .combine)
            }
            section(ProtocolReviewModel.defectsTitle(model.defects.count)) {
                ForEach(Array(model.defects.enumerated()), id: \.offset) { index, defect in
                    DotRow(
                        dot: Tokens.err.abnSignatur, title: defect.title, subtitle: defect.meta,
                        trailing: defect.due, showsDivider: index > 0, divider: Tokens.border.abnSignatur)
                }
            }
            section(ProtocolReviewModel.signaturesTitle) {
                ForEach(Array(model.signatures.enumerated()), id: \.offset) { index, signature in
                    HStack(spacing: 10) {
                        twoLines(signature.role, signature.name)
                        StatusBadge(
                            signature.present ? ProtocolReviewModel.present : ProtocolReviewModel.missing,
                            tone: signature.present ? .ok : .error(), weight: .bold)
                    }
                    .padding(.horizontal, 14)
                    .frame(minHeight: 52)
                    // CSS border-top: the 1 pt line sits above the 52 pt row.
                    .padding(.top, index > 0 ? 1 : 0)
                    .overlay(alignment: .top) {
                        if index > 0 { Rectangle().fill(Tokens.border.abnSignatur.color).frame(height: 1) }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("review.signature.\(index)")
                }
            }
        } bottomBar: {
            BottomActionBar(border: Tokens.border.abnSignatur) {
                VStack(spacing: 8) {
                    PrimaryButton(ProtocolReviewModel.finish, action: onFinish)
                        .accessibilityIdentifier("review.finish")
                    SecondaryButton(ProtocolReviewModel.back, action: onBack)
                        .accessibilityIdentifier("review.back")
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen.inspection.\(model.inspectionId).review")
    }

    private func twoLines(_ title: String, _ subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title).interText(15, .semibold, lines: .block).foregroundStyle(Tokens.text.color)
            Text(subtitle).interText(13, .regular, lines: .block).foregroundStyle(Tokens.muted.color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// A 13/600 `muted` heading, 6 pt over a r14 `surface` card.
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).interText(13, .semibold).foregroundStyle(Tokens.muted.color)
                .padding(.horizontal, 4)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) { content() }
                .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 14))
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }
}
