import SwiftUI

enum DefectFormAction {
    case cancel
    case save(tradeId: String, values: DefectFormValues)
    case photo
}

/// Mangel erfassen (IosAbnMangel.dc.html:18-83). Every control keeps local state (D9) and writes nothing (I8).
struct DefectFormScreen: View {
    let model: DefectFormModel
    let onAction: (DefectFormAction) -> Void
    /// MA-22a (live only): the choices of „Vorlage einfügen“; `nil` (snapshots, demo without actions) shows no button.
    var templates: [(String, String)]?

    @State private var severity: Int
    @State private var deadline: Int
    @State private var deadlineText: String
    @State private var notify: Bool
    @State private var description: String
    /// docs/ux-review-3.md UX3-11: a photo of the defect opens screen 76.
    @Environment(\.showPhotos) private var showPhotos

    init(model: DefectFormModel, templates: [(String, String)]? = nil, onAction: @escaping (DefectFormAction) -> Void) {
        self.model = model
        self.templates = templates
        self.onAction = onAction
        _severity = State(initialValue: model.initialSeverity)
        _deadline = State(initialValue: model.initialDeadline)
        _deadlineText = State(initialValue: model.deadlineText(option: model.initialDeadline) ?? "")
        _notify = State(initialValue: model.notifyInitial)
        _description = State(initialValue: model.description)
    }

    var body: some View {
        ScreenScaffold(kind: .modal, sectionSpacing: .medium) {
            BackBar.modal(
                cancel: model.cancelLabel, title: model.title, confirm: model.saveLabel,
                onCancel: { onAction(.cancel) }, onConfirm: { onAction(.save(tradeId: model.tradeId, values: formValues)) },
                cancelIdentifier: "defect.cancel", confirmIdentifier: "defect.save")
            AlertBanner(
                icon: .alertTriangleW22, title: model.context, subtitle: model.finding,
                background: Tokens.wSoft, foreground: Tokens.wFg.core)
            if let templates, !templates.isEmpty {
                Menu {
                    ForEach(Array(templates.enumerated()), id: \.offset) { _, template in
                        Button(template.0) { description = TemplateOrder.insert(description, template.1) }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Icon(.plusW24, size: 18, color: Tokens.accent.color)
                        Text(TemplateOrder.button).interText(15, .semibold).foregroundStyle(Tokens.accent.color)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .accessibilityIdentifier("defect.template")
            }
            TextAreaField(
                label: model.descriptionLabel, text: $description, border: Tokens.fieldBorder,
                accessibilityLabel: model.descriptionLabel)
            photos
            VStack(alignment: .leading, spacing: 6) {
                Text(model.severityLabel)
                    .interText(13, .semibold)
                    .foregroundStyle(Tokens.muted.color)
                SegmentedControl(
                    segments: model.severities, selection: severity, height: .medium, background: .seg,
                    accessibilityLabel: model.severityLabel,
                    identifiers: model.severities.indices.map { "defect.severity.\($0)" }
                ) { severity = $0 }
            }
            VStack(alignment: .leading, spacing: 8) {
                DisplayField(
                    label: model.deadlineLabel, value: deadlineText, border: Tokens.fieldBorder,
                    valueIdentifier: "defect.deadline.value")
                OptionChips(
                    items: model.deadlineOptions.map(\.label), selection: deadline,
                    border: Tokens.fieldBorder,
                    identifiers: model.deadlineOptions.indices.map { "defect.deadline.\($0)" },
                    enabled: model.deadlineOptions.map { $0.offsetDays != nil }
                ) { selectDeadline($0) }
            }
            Card(style: .grouped, padding: EdgeInsets()) {
                VStack(spacing: 0) {
                    FormRow(
                        title: model.responsibleLabel, trailing: .value(model.responsible), showsDivider: false,
                        divider: Tokens.border.abnMangel)
                    FormRow(
                        title: model.notifyLabel,
                        trailing: .toggle(
                            isOn: notify, onColor: Tokens.ok.abnMangel, accessibilityLabel: model.notifyLabel
                        ) { notify.toggle() },
                        showsDivider: true, divider: Tokens.border.abnMangel, toggleIdentifier: "defect.notify")
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen.defect.new")
    }

    /// IosAbnMangel:38-48: a 4-column grid of 8 pt gaps holding the photo tiles and the add tile.
    private var photos: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(model.photosLabel)
                .interText(13, .semibold)
                .foregroundStyle(Tokens.muted.color)
            HStack(spacing: 8) {
                ForEach(Array(model.photoLabels.enumerated()), id: \.element) { index, label in
                    let file = model.photoFiles.indices.contains(index) ? model.photoFiles[index] : nil
                    PhotoTile(
                        kind: file.map { .file($0) } ?? .icon(.image), height: .h76, chip: Tokens.chip.abnMangel,
                        accessibilityLabel: label, identifier: "defect.photo.\(index)",
                        action: showPhotos.map { show in
                            {
                                show(PhotoRequest(
                                    files: model.photoLabels.indices.map { model.photoFiles.indices.contains($0) ? model.photoFiles[$0] : nil },
                                    index: index, title: model.finding, kind: .defect, tradeId: model.tradeId))
                            }
                        })
                }
                PhotoTile(
                    kind: .add(label: nil), height: .h76, accessibilityLabel: model.addPhotoLabel,
                    identifier: "defect.photo.add", action: { onAction(.photo) })
                Color.clear
                    .frame(maxWidth: .infinity, maxHeight: 0)
            }
        }
    }

    /// The local state at the moment of the tap, handed out on "Sichern".
    private var formValues: DefectFormValues {
        DefectFormValues(
            severity: severity, deadlineIndex: deadline, deadlineText: deadlineText, notify: notify,
            description: description, title: model.fixedTitle ?? (model.ownProject ? ownTitle : nil),
            responsible: model.ownProject ? model.responsible : nil)
    }

    /// The first line of the description, else the step that was not in order.
    private var ownTitle: String {
        let first = description.split(whereSeparator: \.isNewline).first.map { $0.trimmingCharacters(in: .whitespaces) } ?? ""
        return first.isEmpty ? String(localized: "\(model.finding) – nicht in Ordnung") : String(first.prefix(120))
    }

    /// A chip without an offset ("Eigenes Datum") changes nothing: the date picker is out of scope.
    private func selectDeadline(_ index: Int) {
        guard let text = model.deadlineText(option: index) else { return }
        deadline = index
        deadlineText = text
    }
}
