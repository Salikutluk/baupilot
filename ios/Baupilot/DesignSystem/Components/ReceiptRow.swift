import PDFKit
import SwiftUI

/// SC-4: a receipt row – the first PDF page (56 × 56, r10; `chip` with the document icon until it is drawn), title and
/// `meta`, and „Beleg entfernen“ (44 × 44).
struct ReceiptRow: View {
    let title: String
    let meta: String
    /// The PDF bytes for the preview; `nil`: the placeholder stays.
    var pdf: (() async -> Data?)?
    var onOpen: (() -> Void)?
    var onRemove: (() -> Void)?
    @State private var preview: UIImage?

    var body: some View {
        HStack(spacing: 4) {
            Button { onOpen?() } label: {
                HStack(spacing: 12) {
                    thumbnail
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).interText(16, .regular).foregroundStyle(Tokens.text.color).lineLimit(1)
                        Text(meta).interText(13, .regular).foregroundStyle(Tokens.muted.color)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(DocumentSourceCopy.receiptOpen(title))
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("expense.receipt.open")
            Button { onRemove?() } label: {
                Icon(.x, size: 20, color: Tokens.muted.color).frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(DocumentSourceCopy.receiptRemove)
            .accessibilityIdentifier("expense.receipt.remove")
        }
        .padding(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 6))
        .frame(minHeight: 72)
        .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 16))
        .task(id: title) {
            guard let pdf, let data = await pdf() else { return }
            preview = PDFDocument(data: data)?.page(at: 0)?.thumbnail(of: CGSize(width: 112, height: 112), for: .mediaBox)
        }
    }

    private var thumbnail: some View {
        ZStack {
            Tokens.chip.color
            if let preview {
                Image(uiImage: preview).resizable().scaledToFill()
            } else {
                Icon(.document, size: 22, color: Tokens.muted.color)
            }
        }
        .frame(width: 56, height: 56)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}
