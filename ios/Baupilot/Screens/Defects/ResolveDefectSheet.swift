import SwiftUI

/// docs/ux-review-maengel.md MA-22c: „Mangel als behoben markieren?“ with „Behoben am“ (today; a tap opens the UX-5
/// date picker), „Als behoben markieren“ and „Abbrechen“. A day after today is refused in place.
/// Screen 73 (IosBehobenMarkieren.dc.html, docs/ux-review-2-felder.md FE-6/FE-7): the 422 pt panel over a 40 % scrim,
/// laid over the app like the mail preview (so the photo source and the camera can open above it), with the optional
/// „Foto hinzufügen“; a taken photo shows as „Foto der Behebung“ with „Foto entfernen“.
struct ResolveDefectSheet: View {
    let title: String
    let now: Date
    /// The held photo (JPEG); it is written only by `onConfirm`.
    var photo: Data?
    var onAddPhoto: () -> Void = {}
    var onRemovePhoto: () -> Void = {}
    /// docs/ux-review-3.md UX3-11: the held photo opens screen 76.
    var onOpenPhoto: (() -> Void)?
    let onConfirm: (Date) -> Void
    let onCancel: () -> Void

    @State private var text: String
    @State private var error: String?

    init(
        title: String, now: Date, photo: Data? = nil, onAddPhoto: @escaping () -> Void = {},
        onRemovePhoto: @escaping () -> Void = {}, onOpenPhoto: (() -> Void)? = nil, onConfirm: @escaping (Date) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.onOpenPhoto = onOpenPhoto
        self.title = title
        self.now = now
        self.photo = photo
        self.onAddPhoto = onAddPhoto
        self.onRemovePhoto = onRemovePhoto
        self.onConfirm = onConfirm
        self.onCancel = onCancel
        _text = State(initialValue: DateEntry.day(removable: false).text(now))
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Tokens.scrim.color
                .onTapGesture(perform: onCancel)
                .accessibilityHidden(true)
            panel
        }
        .ignoresSafeArea()
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(DefectResolve.title).interText(20, .bold, lines: .multi).foregroundStyle(Tokens.text.color)
                    .accessibilityAddTraits(.isHeader)
                Text(title).interText(15, .regular, lines: .multi).foregroundStyle(Tokens.muted.color)
            }
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 12) {
                    Text(DefectResolve.dateLabel).interText(16, .regular).foregroundStyle(Tokens.text.color)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    DateEntryButton(
                        title: DefectResolve.dateLabel, entry: .day(removable: false), text: $text,
                        identifier: "defect.resolve.date"
                    ) {
                        Text(text).interText(16, .regular).foregroundStyle(Tokens.accent.color)
                            .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                    }
                }
                .padding(.horizontal, 14)
                .frame(minHeight: 50)
                .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 14))
                if let error {
                    Text(error).interText(13, .regular, lines: .multi).foregroundStyle(Tokens.eFg.color)
                        .padding(.horizontal, 4)
                        .accessibilityIdentifier("defect.resolve.error")
                }
            }
            photoRow
            VStack(spacing: 8) {
                PrimaryButton(DefectResolve.confirm) { confirm() }
                    .accessibilityIdentifier("defect.resolve.confirm")
                SecondaryButton(DefectResolve.cancel) { onCancel() }
                    .accessibilityIdentifier("defect.resolve.cancel")
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.top, 24)
        .frame(height: 422, alignment: .top)
        .background(Tokens.bg.color, in: UnevenRoundedRectangle(topLeadingRadius: 14, topTrailingRadius: 14))
        .onChange(of: text) { error = nil }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityIdentifier("defect.resolve")
    }

    /// FE-7: „Foto hinzufügen“ (min 50, gap 10) or the held photo (min 72, 56 pt thumbnail, × 44 pt).
    @ViewBuilder private var photoRow: some View {
        if let photo {
            HStack(spacing: 12) {
                Group {
                    if let image = UIImage(data: photo) {
                        Image(uiImage: image).resizable().scaledToFill()
                    } else {
                        Icon(.image, size: 22, color: Tokens.muted.color)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(Tokens.chip.core.color)
                    }
                }
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .contentShape(Rectangle())
                .onTapGesture { onOpenPhoto?() }
                .accessibilityElement()
                .accessibilityLabel(DefectResolve.photo)
                .accessibilityAddTraits(onOpenPhoto == nil ? .isImage : [.isImage, .isButton])
                .accessibilityIdentifier("defect.resolve.photo")
                Text(DefectResolve.photo).interText(16, .regular).foregroundStyle(Tokens.text.color)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityHidden(true)
                Button(action: onRemovePhoto) {
                    Icon(.x, size: 20, color: Tokens.muted.color).frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(DefectResolve.removePhoto)
                .accessibilityIdentifier("defect.resolve.removePhoto")
            }
            .padding(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 6))
            .frame(minHeight: 72)
            .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 14))
        } else {
            Button(action: onAddPhoto) {
                HStack(spacing: 10) {
                    Icon(.plusW24, size: 20, color: Tokens.accent.color)
                    Text(DefectResolve.addPhoto).interText(16, .semibold).foregroundStyle(Tokens.accent.color)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 14)
                .frame(minHeight: 50)
                .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 14))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("defect.resolve.addPhoto")
        }
    }

    private func confirm() {
        guard let day = DateEntry.day(removable: false).date(text) else { return }
        if DefectResolve.isFuture(day, now: now) {
            error = DefectResolve.future
            return
        }
        onConfirm(day)
    }
}
