import SwiftUI

/// Screen 59 „Eigener Prüfpunkt“: a point the owner checks on top of the template.
struct OwnPointModel: Equatable {
    let tradeId: String
    let pointId: String
    /// „Fenster & Türen · Musterweg 12“.
    let subtitle: String
    let title: String
    let text: String
    /// The saved photos: a file, or `nil` for one without (the demo's).
    let photoFiles: [URL?]
    /// The point is stored (opened from screen 14), so „Löschen“ deletes it.
    let saved: Bool
}

enum OwnPointAction {
    case save(StepStatus, title: String, text: String)
    case delete
}

/// IosEigenerPruefpunkt.dc.html: back bar with „Löschen“, title, the two fields, the photo grid (3 columns) with the
/// add tile, the protocol note, and „Mangel“ / „In Ordnung“ in the bottom bar.
struct OwnPointScreen: View {
    let model: OwnPointModel
    let onBack: () -> Void
    let onAction: (OwnPointAction) -> Void
    /// Takes a photo for the point; its file, `nil` when none was taken.
    var takePhoto: () async -> URL? = { nil }

    @State private var title: String
    @State private var text: String
    @State private var taken: [URL] = []
    @State private var confirmingDelete = false
    /// docs/ux-review-3.md UX3-11: a photo of the point opens screen 76.
    @Environment(\.showPhotos) private var showPhotos

    init(
        model: OwnPointModel, onBack: @escaping () -> Void, onAction: @escaping (OwnPointAction) -> Void,
        takePhoto: @escaping () async -> URL? = { nil }
    ) {
        self.model = model
        self.onBack = onBack
        self.onAction = onAction
        self.takePhoto = takePhoto
        _title = State(initialValue: model.title)
        _text = State(initialValue: model.text)
    }

    private var photos: [URL?] { model.photoFiles + taken.map(Optional.some) }

    var body: some View {
        ScreenScaffold(kind: .detail, sectionSpacing: .medium) {
            BackBar(
                label: OwnPointCopy.back, action: onBack,
                trailing: .destructive(OwnPointCopy.delete, action: { confirmingDelete = true }),
                trailingIdentifier: "ownPoint.delete")
            DetailTitle(OwnPointCopy.title, subtitle: model.subtitle, style: .size28)
            M10Field(
                label: OwnPointCopy.what, value: "",
                text: Binding(get: { title }, set: { title = String($0.prefix(OwnPoint.maxTitle)) }),
                identifier: "ownPoint.title", border: Tokens.fieldBorder, labelSpacing: 5, inset: 15)
            TextAreaField(
                label: OwnPointCopy.description,
                text: Binding(get: { text }, set: { text = String($0.prefix(OwnPoint.maxText)) }),
                border: Tokens.fieldBorder, accessibilityLabel: OwnPointCopy.description, minHeight: 120)
            photoGrid
            Text(OwnPointCopy.note)
                .interText(13, .regular, lineHeight: .factor(1.4), lines: .block)
                .foregroundStyle(Tokens.muted.color)
                .padding(.horizontal, 4)
        } bottomBar: {
            BottomActionBar(border: Tokens.border.abnSignatur) {
                HStack(spacing: 10) {
                    DefectButton(
                        OwnPointCopy.defect, size: .medium, showsIcon: true, iconSize: 20, outlineInside: true,
                        action: { onAction(.save(.defect, title: title, text: text)) })
                    .accessibilityIdentifier("ownPoint.defect")
                    OkButton(
                        OwnPointCopy.ok, size: .medium, showsIcon: true, iconSize: 20,
                        action: { onAction(.save(.ok, title: title, text: text)) })
                    .accessibilityIdentifier("ownPoint.ok")
                }
            }
        }
        .confirmationDialog(OwnPointCopy.deleteQuestion, isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button(OwnPointCopy.delete, role: .destructive) { onAction(.delete) }
                .accessibilityIdentifier("ownPoint.delete.confirm")
            Button(OwnPointCopy.cancel, role: .cancel) {}
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen.ownPoint")
    }

    /// IosEigenerPruefpunkt:38-45: „Fotos (n)“, then 84 pt tiles in 3 columns with 8 pt gaps.
    private var photoGrid: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(OwnPointCopy.photos(photos.count))
                .interText(13, .semibold)
                .foregroundStyle(Tokens.muted.color)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                ForEach(Array(photos.enumerated()), id: \.offset) { index, file in
                    PhotoTile(
                        kind: file.map { .file($0) } ?? .scene(AnyView(ShutterPlaceholder(variant: index)), caption: nil, checked: false),
                        height: .h84, accessibilityLabel: String(localized: "Foto \(index + 1)"),
                        identifier: "ownPoint.photo.\(index)",
                        action: showPhotos.map { show in
                            { show(PhotoRequest(files: photos, index: index, title: title, kind: .ownPoint, tradeId: model.tradeId)) }
                        })
                }
                PhotoTile(
                    kind: .add(label: OwnPointCopy.photo), height: .h84, accessibilityLabel: OwnPointCopy.photo,
                    identifier: "ownPoint.photo.add",
                    action: {
                        Task { if let url = await takePhoto() { taken.append(url) } }
                    })
            }
        }
    }
}
