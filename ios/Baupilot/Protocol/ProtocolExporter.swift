import CryptoKit
import Foundation

/// A protocol PDF on disk together with the document it was rendered from and both hashes (D17).
struct ExportedProtocol: Equatable, Sendable {
    let doc: ProtocolDocument
    let contentJson: String
    let contentSha256: String
    let fileURL: URL
    let fileSha256: String
}

enum ProtocolExportError: Error, Equatable {
    /// The owner has not drawn a signature; a protocol is never exported without one.
    case missingOwnerSignature
}

/// Builds the `ProtocolDocument` of a sign-off and writes its PDF through `FileStore` (port of Android
/// `ProtocolExporter.kt`). The input is the fixture-built `SignOffModel`, never live defects.
enum ProtocolExporter {
    /// `ownPoints` (docs/eigene-pruefpunkte.md) go into the document with the SHA-256 of each photo file on the device;
    /// the PDF shows up to 4 of them per point as thumbnails.
    static func export(
        signOff: SignOffModel, project: Project, tradeName: String, strokes: SignatureStrokes,
        clock: WallClock, files: FileStore, ownPoints: [OwnPoint] = [], craftsman: SignatureStrokes? = nil
    ) throws -> ExportedProtocol {
        guard !strokes.isEmpty else { throw ProtocolExportError.missingOwnerSignature }

        let seconds = Int64(clock().timeIntervalSince1970.rounded(.down))
        let instant = Date(timeIntervalSince1970: TimeInterval(seconds))
        let createdAt = utcFormatter.string(from: instant)
        let createdLocal = localFormatter.string(from: instant)
        let protocolId = protocolId(inspectionId: signOff.inspectionId, createdAt: createdAt)

        let ownerBlock = SignatureBlock(
            role: "owner", name: signOff.ownerName, label: signOff.ownerLabel,
            strokes: strokesDTO(strokes), signedAt: createdLocal)
        // D18: without a captured craftsman signature the block is text only. MA-16a: a captured one has its strokes.
        let signedCraftsman = craftsman.flatMap { $0.isEmpty ? nil : $0 }
        let craftsmanBlock = SignatureBlock(
            role: "craftsman", name: signOff.craftsmanName, label: signOff.craftsmanLabel,
            strokes: signedCraftsman.map(strokesDTO), signedAt: signedCraftsman == nil ? nil : createdLocal)
        var images: [String: ProtocolImage] = [:]
        let points = ownPoints.map { point in
            let photos = point.photoFiles.compactMap { $0 }.compactMap { url -> String? in
                guard let data = try? Data(contentsOf: url) else { return nil }
                let sha = sha256Hex(data)
                if images[sha] == nil, let image = ProtocolImage.thumbnail(of: data) { images[sha] = image }
                return sha
            }
            return ProtocolOwnPoint(
                title: point.title, result: point.status == .defect ? "Mangel" : "In Ordnung", text: point.text,
                photos: photos)
        }
        var doc = ProtocolDocument(
            protocolId: protocolId,
            projectId: project.id,
            address: project.address,
            tradeId: signOff.inspectionId,
            tradeName: tradeName,
            title: signOff.title,
            stats: signOff.stats.map { "\($0.value) \($0.label)" },
            defects: signOff.defects.map { "\($0.title) \u{B7} \($0.meta) \u{B7} \($0.due)" },
            reservation: signOff.reservation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? nil : signOff.reservation,
            signatures: [ownerBlock, craftsmanBlock],
            createdAt: createdAt,
            createdLocal: createdLocal)
        doc.ownPoints = points
        doc.measurements = signOff.measurements

        let contentJson = CanonicalJSON.encode(doc.wire())
        let contentSha256 = sha256Hex(Data(contentJson.utf8))
        let url = try files.url(projectId: project.id, kind: .protocols, id: protocolId)
        let written = try files.write(ProtocolPDFWriter.render(doc, contentSha256: contentSha256, images: images), to: url)
        return ExportedProtocol(
            doc: doc, contentJson: contentJson, contentSha256: contentSha256, fileURL: url,
            fileSha256: written.sha256)
    }

    /// D10: `pr_` + the first 32 hex digits of SHA-256 of `<inspectionId>/<createdAt>`; `createdAt` is UTC
    /// ISO-8601 with `Z`, whole seconds, no fraction.
    static func protocolId(inspectionId: String, createdAt: String) -> String {
        "pr_" + String(sha256Hex(Data("\(inspectionId)/\(createdAt)".utf8)).prefix(32))
    }

    private static func strokesDTO(_ strokes: SignatureStrokes) -> StrokesDTO {
        StrokesDTO(
            w: shortDouble(strokes.bounds.width), h: shortDouble(strokes.bounds.height),
            strokes: strokes.strokes.map { stroke in
                stroke.flatMap { [shortDouble($0.x), shortDouble($0.y)] }
            })
    }

    /// The decimal a float prints as, so `12.3f` becomes `12.3` and not `12.300000190734863` (as Android).
    static func shortDouble(_ value: CGFloat) -> Double {
        Double(Float(value).description)!
    }

    private static func sha256Hex(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    private static var utcFormatter: DateFormatter {
        formatter("yyyy-MM-dd'T'HH:mm:ss'Z'", zone: "UTC")
    }

    private static var localFormatter: DateFormatter {
        formatter("dd.MM.yyyy HH:mm", zone: "Europe/Berlin")
    }

    private static func formatter(_ pattern: String, zone: String) -> DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = TimeZone(identifier: zone)
        f.dateFormat = pattern
        return f
    }
}
