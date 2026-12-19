import SwiftUI

enum StepAction {
    case open(AppRoute)
    case record(status: StepStatus?, values: [String: WireJSON])
    case photo(part: String?)
}

/// Prüfschritt F8 (IosAbnPruefung.dc.html:18-70).
struct InspectionStepScreen: View {
    let model: StepModel
    let backLabel: String
    let onBack: () -> Void
    let onAction: (StepAction) -> Void

    private var identifier: String {
        guard case let .inspectionStep(tradeId, elementId, step) = model.route else { return "screen.inspection.step" }
        return "screen.inspection.\(tradeId).\(elementId).step.\(step)"
    }

    var body: some View {
        ScreenScaffold(kind: .detailNoBar) {
            BackBar(label: backLabel, action: onBack, trailing: .counter(model.counter))
            DetailTitle(model.title, subtitle: model.subtitle, style: .size28)
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(model.done.enumerated()), id: \.offset) { index, step in
                    StepRow(number: index + 1, title: step.label, state: .done, meta: .text(step.meta))
                }
                currentCard
                ForEach(model.next, id: \.n) { step in
                    nextRow(step)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier)
    }

    /// IosAbnPruefung:61-65: an open step whose label wraps (`StepRow` keeps one line, and is outside this task).
    private func nextRow(_ step: StepModel.Next) -> some View {
        HStack(spacing: 12) {
            StepRow.OpenRing(number: step.n, track: Tokens.track.abnPruefung)
            Text(step.label)
                .interText(15, .regular, lines: .block)
                .foregroundStyle(Tokens.text.color)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 44)
        .accessibilityElement(children: .combine)
    }

    /// IosAbnPruefung:43-69: the tile grid (3 columns, gap 8) and the two buttons (2 columns, gap 10).
    private var currentCard: some View {
        CurrentStepCard(number: model.current.n, title: model.current.title) {
            // IosAbnPruefung:47: `line-height: 1.45` is 21.75 pt a line, but Chrome puts the baselines of the three lines
            // 22 pt apart inside a 65 pt block (same case as `EsEbenheitScreen.swift:84-90`): a 22 pt line box with
            // 1 pt trimmed off the bottom reproduces both.
            GreedyLabel(
                text: model.current.text, size: 15, weight: .regular, color: Tokens.muted,
                lineHeight: .factor(22.0 / 15.0)
            )
            .padding(.bottom, -1)
            HStack(spacing: 8) {
                if let photos = model.photos {
                    ForEach(0..<min(photos, 2), id: \.self) { index in
                        let file = model.photoFiles.indices.contains(index) ? model.photoFiles[index] : nil
                        PhotoTile(
                            kind: file.map { .file($0) } ?? .icon(.image), height: .h84, chip: Tokens.chip.abnMangel,
                            accessibilityLabel: "Foto \(index + 1) von \(photos)")
                    }
                } else {
                    PhotoTile(
                        kind: .guide(
                            title: model.guideLabel,
                            illustration: AnyView(
                                WindowLevelSketchView(
                                    stroke: Tokens.muted, level: Tokens.accent, bubble: Tokens.chip.core))),
                        height: .h84)
                    PhotoTile(
                        kind: .scene(AnyView(PhotoPlaceholder()), caption: model.current.photoCaption, checked: true),
                        height: .h84)
                }
                PhotoTile(
                    kind: .add(label: model.current.addPhotoLabel), height: .h84,
                    identifier: "step.photo.add", action: { onAction(.photo(part: nil)) })
            }
            HStack(alignment: .top, spacing: 10) {
                DefectButton(
                    model.defectLabel, size: .medium, showsIcon: true,
                    action: {
                        onAction(.record(status: .defect, values: [:]))
                        onAction(.open(model.defectTarget))
                    }
                )
                .accessibilityIdentifier("step.defect")
                OkButton(
                    model.okLabel, size: .medium, showsIcon: true,
                    action: { onAction(.record(status: .ok, values: [:])) }
                )
                .accessibilityIdentifier("ph.AbnPruefung.ok")
            }
        }
    }
}
