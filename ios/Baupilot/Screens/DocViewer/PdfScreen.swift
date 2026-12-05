import PDFKit
import SwiftUI

/// M9 W9/W10: a real PDF (imported, synced or a signed protocol). The prototype has no viewer for real PDFs: back bar
/// with the share icon of the Dokument-Viewer, the title, then the pages in PDFKit on `well`. The loading and failure
/// texts are not in the prototype.
struct PdfScreen: View {
    static let loadingText = "PDF wird geladen …"
    static let failedText = "Die PDF-Datei kann nicht angezeigt werden."

    let route: AppRoute
    let title: String
    let backLabel: String
    let onBack: () -> Void
    let load: () async -> URL?
    let onShare: () -> Void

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
