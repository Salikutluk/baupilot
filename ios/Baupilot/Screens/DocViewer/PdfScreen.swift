import PDFKit
import SwiftUI

/// M9 W9/W10: a real PDF (imported, synced or a signed protocol). The prototype has no viewer for real PDFs: back bar
/// with the share icon of the Dokument-Viewer, the title, then the pages in PDFKit on `well`. The loading and failure
/// texts are not in the prototype.
struct PdfScreen: View {
    static let loadingText = String(localized: "PDF wird geladen …")
    static let failedText = String(localized: "Die PDF-Datei kann nicht angezeigt werden.")

    let route: AppRoute
    let title: String
    let backLabel: String
    let onBack: () -> Void
    let load: () async -> URL?
    let onShare: () -> Void
    /// What the document is filed under („Angebot · Estrich · 9.800 €“); a tap changes it. `nil` for a protocol.
    var filing: (text: String, action: () -> Void)?
    /// docs/rechnungen.md: „Rechnung prüfen“ for an invoice (opens screen 71); `nil` otherwise.
    var checkInvoice: (() -> Void)?

    @State private var document: PDFDocument?
    @State private var failed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                BackBar(
                    label: backLabel, action: onBack,
                    trailing: .icon(.share, size: 22, label: ScreenCopy.DokViewer.shareLabel, action: onShare),
                    trailingIdentifier: "pdf.share")
                DetailTitle(title, subtitle: nil, style: .size22)
                if let filing {
                    Button(action: filing.action) {
                        HStack(spacing: 8) {
                            Text(filing.text)
                                .interText(15, .semibold)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text("Bearbeiten").interText(15, .semibold).foregroundStyle(Tokens.accent.color).fixedSize()
                        }
                        .padding(.horizontal, 14)
                        .frame(minHeight: 48)
                        .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("pdf.details")
                }
                if let checkInvoice {
                    Button(action: checkInvoice) {
                        Text(CostCopy.invoiceTitle)
                            .interText(15, .semibold)
                            .foregroundStyle(Tokens.accent.color)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("pdf.invoice")
                }
            }
            .padding(EdgeInsets(top: 50, leading: 20, bottom: 14, trailing: 20))
            ZStack {
                Tokens.well.color
                if let document {
                    PdfKitView(document: document)
                        .accessibilityLabel("Seite 1 von \(document.pageCount)")
                        .accessibilityIdentifier("pdf.page")
                } else {
                    Text(failed ? Self.failedText : Self.loadingText)
                        .interText(14, .regular)
                        .foregroundStyle(Tokens.muted.color)
                        .accessibilityIdentifier(failed ? "pdf.failed" : "pdf.loading")
                }
            }
        }
        .background(Tokens.bg.color)
        .foregroundStyle(Tokens.text.color)
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier)
        .task {
            if let url = await load(), let pdf = PDFDocument(url: url), pdf.pageCount > 0 {
                document = pdf
            } else {
                failed = true
            }
        }
    }

    private var identifier: String {
        guard case let .pdf(source, id) = route else { return "screen.pdf" }
        return "screen.pdf.\(source.rawValue).\(id)"
    }
}

private struct PdfKitView: UIViewRepresentable {
    let document: PDFDocument

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.backgroundColor = .clear
        view.document = document
        return view
    }

    func updateUIView(_ view: PDFView, context: Context) {
        if view.document !== document { view.document = document }
    }
}
