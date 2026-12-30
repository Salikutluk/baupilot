#if DEBUG
import SwiftUI

/// docs/ux-review-feedback.md FB-17b, FB-18a/b, FB-19a: the empty state, the sync banner and a checked form field;
/// docs/ux-review-2-erster-start.md ES-9: the failed banner.
/// docs/ux-review-2-erster-start.md: „Erste Schritte“, the example strip and the example link.
struct GalleryFirstStartPage: View {
    var body: some View {
        GalleryGroup("FirstStepsCard · 13/600 heading, 48 pt rows, done oSoft tick / open off ring (ES-1)") {
            FirstStepsCard(titles: FirstStepsCopy.steps, done: FirstStepsCopy.sample.done)
        }
        GalleryGroup("ExampleBanner · aSoft, 13/600 aFg, accent capsule 32 (ES-6)") {
            ExampleBanner().padding(.horizontal, -20)
        }
        GalleryGroup("ExampleLink · 14 muted, link 600 accent, min 44 (ES-5)") {
            ExampleLink(identifier: "gallery.example")
        }
    }
}

/// docs/ux-review-2-scannen.md SC-1/SC-4: the receipt row (placeholder, with remove) and screen 74's source sheet rows.
struct GalleryReceiptPage: View {
    var body: some View {
        GalleryGroup("ReceiptRow · surface r16, min 72, thumb 56 r10 chip + document 22, 16 text / 13 muted, remove 44") {
            ReceiptRow(title: DocumentSourceCopy.sampleReceipt.title, meta: DocumentSourceCopy.sampleReceipt.meta)
        }
        GalleryGroup("AddRow · „Beleg hinzufügen“, plus 20 (2.4), 16/600 accent, gap 10, surface r16, min 50") {
            AddRow(DocumentSourceCopy.receiptAdd, spacing: 10, action: nil)
                .padding(.horizontal, 14)
                .frame(minHeight: 50)
                .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 16))
        }
    }
}

/// docs/ux-review-2-messschritte.md MS-3/MS-5: the measure field empty, with a value and with a format error.
struct GalleryMeasureFieldPage: View {
    var body: some View {
        GalleryGroup("MeasureField · 13/600 muted label, 48 pt r12 fieldBorder, 16 value + muted unit") {
            HStack(alignment: .top, spacing: 10) {
                MeasureField(label: "Gemessen", unit: "%", sample: "1,4").frame(maxWidth: .infinity)
                MeasureField(label: "Soll laut Installateur", unit: "%").frame(maxWidth: .infinity)
            }
        }
        GalleryGroup("MeasureField · error: 2 pt err border, 13 err text") {
            HStack(alignment: .top, spacing: 10) {
                MeasureField(label: "Gemessen", unit: "%", sample: "1,45", error: MeasureInput.tooManyDecimals(1))
                    .frame(maxWidth: .infinity)
                MeasureField(label: "Größter Spalt", unit: "mm", sample: "3,5", error: MeasureInput.wholeNumber)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

struct GalleryStatesPage: View {
    var body: some View {
        GalleryGroup("EmptyState · 15 muted centred, SecondaryButton medium, gap 16, padding 32 24") {
            EmptyState(
                ScreenCopy.Empty.notifications, action: ScreenCopy.Empty.notificationsAction, identifier: "gallery.empty",
                onAction: nil)
        }
        GalleryGroup("SyncBanner · offline wSoft/wFg, waiting iSoft/iFg, 13, padding 7 20") {
            VStack(spacing: 8) {
                SyncBanner(SyncText.banner(offline: true, pending: 3) ?? "", offline: true)
                SyncBanner(SyncText.banner(offline: false, pending: 1) ?? "", offline: false)
                // docs/ux-review-2-erster-start.md ES-9: failed changes with „Erneut senden“.
                SyncBanner(SyncText.banner(offline: false, pending: 0, failed: 2) ?? "", offline: false, onRetry: {})
            }
            .padding(.horizontal, -20)
        }
        GalleryGroup("M10Field · required „ *“, error 13 danger, border danger") {
            VStack(alignment: .leading, spacing: 16) {
                M10Field(label: "Name", value: "Einfamilienhaus Musterweg 12", required: true)
                M10Field(
                    label: "Betrag", value: "", text: .constant("12,3,4"), identifier: "gallery.amount", required: true,
                    error: FieldRules.Copy.amount)
            }
        }
    }
}
#endif

#if DEBUG
/// docs/ux-review-3.md UX3-11: the PhotoViewer of screen 76 (one photo without its file: the symbol, no dots).
struct GalleryPhotoViewerPage: View {
    var body: some View {
        GalleryGroup("PhotoViewer · header 44 from 50, 560 well, dots 28 (none with 1 photo), 17/600 title, 14 muted") {
            PhotoViewer(content: PhotoViewerContent(
                photos: [.missing], index: 0, title: "Ortgang links nicht verklebt", sub: PhotoViewerCopy.defect("Dachdecker")))
                .frame(height: 760)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}
#endif
