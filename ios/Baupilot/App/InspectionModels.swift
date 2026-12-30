import Foundation

/// Sendable stand-in for `CountTile.Tone` (the tone of a stat tile of the sign-off screen).
enum CountTone: Sendable, Equatable { case surface, ok, error }

enum InspectionStatus: String, Sendable, Equatable { case accepted, reserved, today, planned }

enum ElementStatus: String, Sendable, Equatable { case ok, defect, now, open }

enum DefectUrgency: String, Sendable, Equatable { case late, soon, later }

/// A positive number written as a JSON string: `^[1-9][0-9]*$`.
nonisolated func positiveNumber(_ text: String) -> Int? {
    guard let first = text.unicodeScalars.first, ("1"..."9").contains(first),
        text.unicodeScalars.allSatisfy({ ("0"..."9").contains($0) })
    else { return nil }
    return Int(text)
}

struct InspectionTradeRow: Sendable, Equatable {
    let tradeId: String
    let name: String
    var subtitle: String
    var status: InspectionStatus
    var statusLabel: String
    let target: AppRoute?
}

/// Abnahmen tab root, view "Gewerke".
struct InspectionsModel: Sendable, Equatable {
    let title: String
    let templatesLabel: String
    let views: [String]
    let viewsLabel: String
    var rows: [InspectionTradeRow]
}

struct DefectCard: Sendable, Equatable {
    let id: String
    let trade: String
    let title: String
    let dueLabel: String
    let meta: String
    let urgency: DefectUrgency
    let showsActions: Bool
}

/// Abnahmen tab root, view "Offene Mängel".
struct DefectsBoardModel: Sendable, Equatable {
    let title: String
    let templatesLabel: String
    let views: [String]
    let viewsLabel: String
    let cards: [DefectCard]
    let remindLabel: String
    let resolveLabel: String
    let resolvedLabel: String
    let resolvedCount: String
}

struct ElementsModel: Sendable, Equatable {
    struct LegendEntry: Sendable, Equatable {
        let status: ElementStatus
        var label: String
    }

    struct ElementRow: Sendable, Equatable {
        let id: String
        let room: String
        let type: String
        var label: String
        var status: ElementStatus
        var target: AppRoute?
    }

    struct FloorSection: Sendable, Equatable {
        let title: String
        let moreLabel: String
        var items: [ElementRow]
        /// M9 W17: the floor's other elements "Alle n" opens; from the progress, without room or type.
        var more: [ElementRow] = []
    }

    let tradeId: String
    let title: String
    let subtitle: String
    var counter: String
    let guideLinkLabel: String
    var progress: [ElementStatus]
    var legend: [LegendEntry]
    var floors: [FloorSection]
    var nextLabel: String
    var nextTarget: AppRoute
}

struct StepModel: Sendable, Equatable {
    struct Done: Sendable, Equatable {
        let label: String
        let meta: String
    }

    struct Current: Sendable, Equatable {
        let n: Int
        let title: String
        let text: String
        let photoCaption: String
        let addPhotoLabel: String
    }

    struct Next: Sendable, Equatable {
        let n: Int
        let label: String
    }

    var route: AppRoute
    var counter: String
    let title: String
    let subtitle: String
    var done: [Done]
    var current: Current
    let guideLabel: String
    let defectLabel: String
    let okLabel: String
    var next: [Next]
    let defectTarget: AppRoute
    /// F4: the step "In Ordnung" opens next; nil returns to the element list.
    var nextOpen: AppRoute? = nil
    /// Created project: the number of photos taken; `nil` shows the prototype's guide and sample photo.
    var photos: Int? = nil
    /// The files of those photos (`nil`: none on the device); the tiles show them as thumbnails.
    var photoFiles: [URL?] = []
    /// docs/ux-review-2-messschritte.md: the current step's measurement (screen 75); `nil` for every other step.
    var measure: StepMeasure? = nil
    /// docs/ux-review-3.md UX3-5: the document the current step asks for (the heating plan); `nil` for every other step.
    var document: StepDocument? = nil
}

/// UX3-5: a step's document block: „<label> hinzufügen“ until a document is linked (`steps.values.documentId`), then
/// its row; after the trade's sign-off only the row (to view).
struct StepDocument: Sendable, Equatable {
    let spec: StepDocumentSpec
    /// The linked document that is still there: its id and title.
    var linked: (id: String, title: String)?
    var locked = false

    static func == (a: StepDocument, b: StepDocument) -> Bool {
        a.spec == b.spec && a.linked?.id == b.linked?.id && a.linked?.title == b.linked?.title && a.locked == b.locked
    }

    var addLabel: String { String(localized: "\(spec.label) hinzufügen") }
}

struct DefectFormModel: Sendable, Equatable {
    struct DeadlineOption: Sendable, Equatable {
        let label: String
        let offsetDays: Int?
    }

    let tradeId: String
    let title: String
    let saveLabel: String
    let cancelLabel: String
    let context: String
    let finding: String
    let descriptionLabel: String
    /// M10 N5: a template can fill it („Vorlage einsetzen“).
    var description: String
    var photosLabel: String
    var photoLabels: [String]
    let addPhotoLabel: String
    let severityLabel: String
    let severities: [String]
    let initialSeverity: Int
    let deadlineLabel: String
    let deadlineOptions: [DeadlineOption]
    let deadlineBase: CalendarDay
    let initialDeadline: Int
    let responsibleLabel: String
    let responsible: String
    let notifyLabel: String
    let notifyInitial: Bool
    /// Created project: the saved defect takes its title and firm from this form.
    var ownProject = false
    /// The files of the taken photos, shown as thumbnails.
    var photoFiles: [URL] = []
    /// docs/eigene-pruefpunkte.md: the defect of an own point takes the point's title.
    var fixedTitle: String? = nil

    /// The date text of a deadline chip ("Fr, 15.01.2027"); nil for a chip without an offset or out of range.
    func deadlineText(option: Int) -> String? {
        guard deadlineOptions.indices.contains(option), let offset = deadlineOptions[option].offsetDays else {
            return nil
        }
        return DeadlineMath.label(base: deadlineBase, offsetDays: offset, style: .ios)
    }
}

struct SignOffModel: Sendable, Equatable {
    struct Stat: Sendable, Equatable {
        let value: String
        let label: String
        let tone: CountTone
    }

    struct ReservedDefect: Sendable, Equatable {
        let title: String
        let meta: String
        let due: String
    }

    let inspectionId: String
    let title: String
    let subtitle: String
    var stats: [Stat]
    let defects: [ReservedDefect]
    let reservation: String
    let craftsmanLabel: String
    let craftsmanName: String
    let craftsmanStatus: String
    let ownerLabel: String
    let ownerName: String
    let ownerPending: String
    let signHereLabel: String
    let signatureLabel: String
    let finishLabel: String
    let note: String
    /// `true` shows the prototype's signed craftsman card; `false` (real projects) an optional pad for the craftsman
    /// (MA-16a).
    var craftsmanSample = true
    var finishTarget: NavigationTarget = .defects
    /// MA-16b (real projects): the number of check steps, for „12 von 14 geprüft“.
    var checkedTotal: Int?
    /// docs/eigene-pruefpunkte.md: the trade's own points („Eigene Prüfpunkte“).
    var ownPoints: [OwnPointRow] = []
    /// docs/ux-review-2-messschritte.md MS-D1: the measured values for the protocol.
    var measurements: [ProtocolMeasurement] = []
}

enum ProtocolTone: Sendable, Equatable { case ok, warn }

enum ProtocolMark: Sendable, Equatable { case ok, defect }

/// Earthworks, shell and carpentry protocol screens.
struct TradeProtocolModel: Sendable, Equatable {
    struct Banner: Sendable, Equatable {
        let tone: ProtocolTone
        let title: String
        let text: String
        /// The label of the PDF button; nil without one.
        let documentLabel: String?
        let target: NavigationTarget?
    }

    struct Row: Sendable, Equatable {
        let label: String
        let meta: String
        let mark: ProtocolMark
        let target: NavigationTarget?
    }

    struct Group: Sendable, Equatable {
        let title: String
        let rows: [Row]
    }

    let tradeId: String
    let title: String
    let subtitle: String
    let banner: Banner
    let groups: [Group]
}

/// Rohbau "Maße & Lot".
struct MeasureCheckModel: Sendable, Equatable {
    struct Dimension: Sendable, Equatable {
        let key: MeasureViewModel.Dimension
        let label: String
    }

    let route: AppRoute
    let counter: String
    let title: String
    let instruction: String
    let measuredHeading: String
    let plumbTitle: String
    let plumbSubtitle: String
    let plumbValue: String
    let saveLabel: String
    let photoLabel: String
    let defectLabel: String
    let withinLabel: String
    let outsideLabel: String
    let dimensions: [Dimension]
    let measured: [String]
    let initial: MeasureViewModel
    let defectTarget: AppRoute = .newDefect

    func subtitle(tolerance: Int) -> String {
        String(format: ScreenCopy.RohbauMasse.subtitleFormat, tolerance)
    }
}

/// docs/ux-review-maengel.md MA-22c: „Behoben am“ of „Als behoben markieren“.
enum DefectResolve {
    static let title = String(localized: "Mangel als behoben markieren?")
    static let dateLabel = String(localized: "Behoben am")
    static let confirm = String(localized: "Als behoben markieren")
    static let cancel = String(localized: "Abbrechen")
    static let future = String(localized: "Bitte wählen Sie ein Datum bis heute.")
    /// docs/ux-review-2-felder.md FE-7 (IosBehobenMarkieren.dc.html).
    static let addPhoto = String(localized: "Foto hinzufügen")
    static let photo = String(localized: "Foto der Behebung")
    static let removePhoto = String(localized: "Foto entfernen")

    private static var berlin: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin") ?? .current
        return calendar
    }

    /// True when `day` lies after today (Europe/Berlin).
    static func isFuture(_ day: Date, now: Date) -> Bool {
        berlin.startOfDay(for: day) > berlin.startOfDay(for: now)
    }

    /// The stored time: today is `nil` (now, as before), an earlier day 12:00 Europe/Berlin of that day.
    static func time(day: Date, now: Date) -> Date? {
        let calendar = berlin
        if calendar.isDate(day, inSameDayAs: now) { return nil }
        var parts = calendar.dateComponents([.year, .month, .day], from: day)
        parts.hour = 12
        return calendar.date(from: parts)
    }
}
