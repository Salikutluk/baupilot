import Foundation

/// The status of a captured inspection step. The raw values are the wire values of `steps.status`.
enum StepStatus: String, Sendable {
    case ok, defect
}

/// Why a capture write was refused. A refusal writes nothing (I4).
enum CaptureError: Error, Equatable {
    /// The signature is empty.
    case unsigned
    /// The imported file is not a PDF.
    case notPDF
    /// The imported file is larger than 50 MiB.
    case tooLarge
    case unknownProject
    /// A photo arrived for a draft that was discarded.
    case draftDiscarded
    /// The project was purged or deleted before the write could commit.
    case purged
    case io(String)
}

/// What the Mangel form hands out on "Sichern": its local state at the moment of the tap. `severity` and
/// `deadlineIndex` index the form's severities and deadline options; `deadlineText` is the shown date ("Fr, 15.01.2027").
struct DefectFormValues: Equatable, Sendable {
    let severity: Int
    let deadlineIndex: Int
    let deadlineText: String
    let notify: Bool
    let description: String
    /// Created project: the defect's own title and firm; `nil` takes the prototype form's.
    var title: String? = nil
    var responsible: String? = nil
}

/// The write side of the app. Every write commits its records, its outbox ops and the `dataVersion` bump in one
/// transaction (I3), and every refusal is a `CaptureError`.
protocol CaptureRepository: Sendable {
    /// Writes the step row of `route` (and `part`) and returns its record id.
    func recordStep(
        projectId: String, route: AppRoute, part: String?, status: StepStatus?, values: [String: WireJSON]
    ) async throws -> String

    /// Stores `jpeg` as a photo of the step and returns the photo id. Creates the step row when it is missing.
    func addStepPhoto(projectId: String, route: AppRoute, part: String?, jpeg: Data) async throws -> String

    /// Stores `jpeg` as a photo of a defect draft. Nothing is queued until the defect is saved.
    func addDraftPhoto(projectId: String, draftId: String, jpeg: Data) async throws -> String

    func discardDraft(draftId: String) async throws

    /// Saves the defect form as the defect `draftId` and returns that id.
    func saveDefect(
        projectId: String, draftId: String, tradeId: String, stepKey: String?, values: DefectFormValues
    ) async throws -> String

    /// Imports a PDF as a document and returns its id.
    func importDocument(
        projectId: String, tradeId: String?, kind: String, fileName: String?, data: Data
    ) async throws -> String

    /// docs/ux-review-2-scannen.md SC-5: checks and writes a receipt PDF (kind `invoice`) without a row; the expense's
    /// save writes the row (`LocalStore.saveExpense(receipt:)`), `discardStaged` removes the file again.
    func stageReceipt(projectId: String, tradeId: String?, title: String, data: Data) async throws -> DocumentWrite
    func discardStaged(_ document: DocumentWrite)

    /// Persists a signed inspection: the owner signature, the protocol record and the inspection's sign-off fields,
    /// with the exported PDF queued for upload. Returns the protocol id. An inspection that is signed already writes
    /// nothing and returns its existing protocol id. The PDF at `protocol.fileURL` is deleted again on every
    /// refusal, failure and already-signed path.
    func saveSignOff(
        projectId: String, inspectionId: String, strokes: SignatureStrokes, protocol: ExportedProtocol
    ) async throws -> String
    /// MA-16a: with the craftsman's strokes a second signatures row (role `craftsman`); empty or `nil` writes none.
    func saveSignOff(
        projectId: String, inspectionId: String, strokes: SignatureStrokes, craftsman: SignatureStrokes?,
        protocol: ExportedProtocol
    ) async throws -> String

    func ensureMember(projectId: String, userId: String, role: String) async throws

    func deleteProject(projectId: String) async throws

    // MARK: M9 actions (one transaction each)

    /// W4: the defect becomes `resolved` (`resolvedAt`, `resolvedBy`) and leaves the open list. `at` (MA-22c, „Behoben
    /// am“) is the stored time; `nil` is now. docs/ux-review-2-felder.md FE-7: with `photo` (JPEG) the same transaction
    /// writes the file's `photos` row (`ownerTable = "defects"`), its upload and `defects.resolvedPhotoId`.
    func resolveDefect(projectId: String, defectId: String, userId: String?, at: Date?, photo: Data?) async throws

    /// W5/W7: an `outgoing` row for `firm-mail` (kind `defect-reminder`, `offer-reminder` or `award`); returns its id.
    func queueMail(projectId: String, kind: String, refId: String, firmId: String, userId: String?) async throws -> String

    /// W6: marks the notifications read (`readAt`, and `unread = false` for old clients).
    func markNotificationsRead(projectId: String, ids: [String]) async throws

    /// W7: the offer `awarded`, the trade's other offers `declined`, the trade's status "Beauftragt", and an `award`
    /// mail when the offer names a firm.
    func awardOffer(projectId: String, offerId: String, userId: String?) async throws

    /// W11: a new trade and/or kind for a document; `nil` keeps the field.
    func updateDocument(projectId: String, documentId: String, tradeId: String?, kind: String?) async throws

    /// Kind, trade and amount of a document. An offer with a trade also gets its `offers` row (`withOffer`: the caller
    /// may write that table), which the trade screen and the comparison read.
    func saveDocumentDetails(projectId: String, documentId: String, details: DocumentDetails, withOffer: Bool) async throws

    /// docs/eigene-pruefpunkte.md: writes the own point (its `steps` record) and makes the photos of draft `draftId` its
    /// step photos (queued for upload), in one transaction.
    func saveOwnPoint(
        projectId: String, tradeId: String, pointId: String, draftId: String?, title: String, text: String, status: StepStatus
    ) async throws

    /// The own point and its photos become tombstones (queued).
    func deleteOwnPoint(projectId: String, tradeId: String, pointId: String) async throws
}

/// M9 actions are optional for test doubles: a repository that does not implement them refuses.
extension CaptureRepository {
    func resolveDefect(projectId: String, defectId: String, userId: String?, at: Date?, photo: Data?) async throws {
        throw CaptureError.io("unsupported")
    }
    func resolveDefect(projectId: String, defectId: String, userId: String?, at: Date?) async throws {
        try await resolveDefect(projectId: projectId, defectId: defectId, userId: userId, at: at, photo: nil)
    }
    func saveSignOff(
        projectId: String, inspectionId: String, strokes: SignatureStrokes, craftsman: SignatureStrokes?,
        protocol: ExportedProtocol
    ) async throws -> String {
        try await saveSignOff(projectId: projectId, inspectionId: inspectionId, strokes: strokes, protocol: `protocol`)
    }
    func resolveDefect(projectId: String, defectId: String, userId: String?) async throws {
        try await resolveDefect(projectId: projectId, defectId: defectId, userId: userId, at: nil, photo: nil)
    }
    func queueMail(projectId: String, kind: String, refId: String, firmId: String, userId: String?) async throws -> String {
        throw CaptureError.io("unsupported")
    }
    func markNotificationsRead(projectId: String, ids: [String]) async throws { throw CaptureError.io("unsupported") }
    func awardOffer(projectId: String, offerId: String, userId: String?) async throws { throw CaptureError.io("unsupported") }
    func updateDocument(projectId: String, documentId: String, tradeId: String?, kind: String?) async throws {
        throw CaptureError.io("unsupported")
    }
    func saveDocumentDetails(projectId: String, documentId: String, details: DocumentDetails, withOffer: Bool) async throws {
        throw CaptureError.io("unsupported")
    }
    func saveOwnPoint(
        projectId: String, tradeId: String, pointId: String, draftId: String?, title: String, text: String, status: StepStatus
    ) async throws {
        throw CaptureError.io("unsupported")
    }
    func deleteOwnPoint(projectId: String, tradeId: String, pointId: String) async throws { throw CaptureError.io("unsupported") }
}
