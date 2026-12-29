import SwiftUI

/// The inspection of a trade in a created project: its checks and the sign-off (list style of `FlUebersichtScreen`).
struct ProjectInspectionScreen: View {
    let model: ProjectInspectionModel
    let backLabel: String
    let onBack: () -> Void
    let onAction: (ProtocolAction) -> Void

    var body: some View {
        ScreenScaffold(kind: .protocol, sectionSpacing: .regular) {
            BackBar(label: backLabel, action: onBack)
            DetailTitle(model.title, subtitle: model.subtitle, style: .size30)
            VStack(alignment: .leading, spacing: 8) {
                SectionHeader(String(localized: "Prüfungen"), style: .caps(inset: 4, link: nil))
                Card(style: .row, padding: EdgeInsets()) {
                    VStack(spacing: 0) {
                        ForEach(Array(model.rows.enumerated()), id: \.element.id) { index, row in
                            ListRow(
                                title: row.name, subtitle: row.sub, leading: .none,
                                trailing: .chip(StatusChip(row.statusLabel, kind: kind(row.status))),
                                density: .minHeight(56), showsDivider: index > 0, subtitleLines: .greedy, textGap: 1,
                                action: { onAction(.open(.push(row.target))) }
                            )
                            .accessibilityIdentifier("project.inspection.\(row.id)")
                        }
                    }
                }
            }
            if !model.signed || !model.ownPoints.isEmpty {
                OwnPointsSection(
                    rows: model.ownPoints, onOpen: { onAction(.open(.push($0))) },
                    onAdd: model.signed ? nil : {
                        onAction(.open(.push(.ownPoint(tradeId: model.tradeId, pointId: OwnPoint.newId()))))
                    })
            }
            if model.signed {
                PrimaryButton(String(localized: "Protokoll ansehen"), action: { onAction(.pdf(tradeId: model.tradeId)) })
                    .accessibilityIdentifier("project.inspection.protocol")
            } else if model.canSign {
                PrimaryButton(String(localized: "Abnahme abschließen"), action: { onAction(.open(.push(.signOff(inspectionId: model.tradeId)))) })
                    .accessibilityIdentifier("project.inspection.sign")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen.inspection.\(model.tradeId)")
    }

    /// docs/ux-review-2-farbe.md FA-5, as on AbnElemente.
    private func kind(_ status: ElementStatus) -> StatusChip.Kind {
        switch status {
        case .defect: .finding
        case .now: .running
        case .ok: .done
        case .open: .neutral
        }
    }
}
