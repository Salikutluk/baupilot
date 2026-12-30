import Foundation

/// Builds the fixture-shaped document that `MockRepository(data:)` decodes: the bundled fixture's static
/// parts plus the live records of the active project. Port of the assembly in Android's `LocalRepository.kt`.
enum SnapshotAssembler {
    struct Row: Sendable {
        let table: SyncSchema.Table
        let id: String
        let projectId: String
        let sortKey: Int64
        let fields: Data
        let deleted: Bool
    }

    struct Result: Sendable {
        let document: Data
        /// Records that failed strict decoding, keyed `<table>/<id>`, with the reason.
        let skipped: [String: String]
    }

    /// Trades whose protocol screens need an accepted or reserved overview row.
    private static let protocolTrades = ["earthworks", "shell", "carpentry"]
    private static let importOrigin = "import"
    private static let minimumViewerFacts = 3

    /// `active`: the project the screens show (M10 S1); `nil` or an unknown id means the first project.
    static func assemble(fixture: Data, rows: [Row], active: String? = nil) throws -> Result {
        var assembly = try Assembly(fixture: fixture, rows: rows, active: active)
        let document = try assembly.document()
        return Result(document: WireJSON.object(document).data(), skipped: assembly.skipped)
    }

    private struct Accepted {
        let id: String
        /// The fixture columns only, with platform texts resolved.
        let fields: [String: WireJSON]
        /// Every stored field, including the sync-only columns.
        let full: [String: WireJSON]
    }

    private struct Assembly {
        let root: [String: WireJSON]
        let fixtureProjectId: String
        let active: String
        /// M10 A-P8: the active project is the fixture's demo project. A real (created or synced) project gets none of
        /// the fixture's data: no stand-in trade or inspection row, no schedule asks, no comparison, no base counts.
        var isDemo: Bool { active == fixtureProjectId }
        let rows: [Row]
        var skipped: [String: String] = [:]

        init(fixture: Data, rows: [Row], active chosen: String?) throws {
            guard case let .object(root)? = try? WireJSON(data: fixture) else {
                throw RepositoryError.decoding("fixture")
            }
            guard case let .object(project)? = root["project"], case let .string(projectId)? = project["id"] else {
                throw RepositoryError.decoding("project.id")
            }
            self.root = root
            fixtureProjectId = projectId
            let sorted = rows.sorted { l, r in
                if l.sortKey != r.sortKey { return l.sortKey < r.sortKey }
                return l.id.utf16.lexicographicallyPrecedes(r.id.utf16)
            }
            self.rows = sorted
            let projects = sorted.filter { $0.table == .projects && !$0.deleted }.map(\.id)
            active = chosen.flatMap { projects.contains($0) ? $0 : nil } ?? projects.first ?? projectId
        }

        mutating func document() throws -> [String: WireJSON] {
            var doc = root
            let trades = acceptedTrades()
            doc["trades"] = .array(trades)
            doc["offers"] = .array(offerObjects())
            doc["firms"] = .array(accepted(.firms, as: Firm.self).map { .object($0.fields) })
            doc["comparisons"] = .array(comparisons())
            doc["documents"] = try documents()
            doc["inspections"] = try inspections()
            doc["defects"] = .array(defectObjects())
            if let resolved = resolvedCount() { doc["resolvedDefects"] = resolved }
            if !isDemo, case var .object(schedule)? = root["schedule"] {
                schedule["asks"] = .array([])
                doc["schedule"] = .object(schedule)
            }
            doc["notifications"] = .array(notificationGroups())
            doc["project"] = .object(project(tradeIds: Set(trades.compactMap { Self.string($0, "id") })))
            return doc
        }

        // MARK: tables

        private mutating func project(tradeIds: Set<String>) -> [String: WireJSON] {
            var fallback = Self.object(root["project"]) ?? [:]
            fallback["id"] = .string(active)
            var decoded = accepted(.projects, as: Project.self).first?.fields
            decoded?["id"] = .string(active)
            let project = decoded ?? fallback
            if !isDemo { return realPhase(project) }
            if let tradeId = Self.phaseTradeId(project), tradeIds.contains(tradeId) { return project }
            if decoded != nil, let tradeId = Self.phaseTradeId(fallback), tradeIds.contains(tradeId) {
                var patched = project
                patched["phase"] = fallback["phase"]
                return patched
            }
            return project
        }

        /// Live trades. The trade named by the fixture's phase always exists: when a remote edit deleted or
        /// broke it, the fixture's own trade stands in.
        private mutating func acceptedTrades() -> [WireJSON] {
            let accepted = accepted(.trades, as: Trade.self) { trade, _ in
                trade.detail != nil && trade.statusLabel == nil ? "trade detail without status label" : nil
            }
            if !isDemo { return realTrades(accepted) }
            let live = accepted.map { WireJSON.object($0.fields) }
            guard let phaseTrade = Self.phaseTradeId(Self.object(root["project"]) ?? [:]),
                  !live.contains(where: { Self.string($0, "id") == phaseTrade }),
                  case let .array(fixtureTrades)? = root["trades"],
                  let standIn = fixtureTrades.first(where: { Self.string($0, "id") == phaseTrade })
            else { return live }
            return live + [standIn]
        }

        private mutating func offerObjects() -> [WireJSON] {
            isDemo ? accepted(.offers, as: Offer.self).map { .object($0.fields) } : realOffers().map { .object($0.fields) }
        }

        // MARK: real projects: the demo's trade details and comparisons, built from the project's own records

        /// The offers with their firm (by id, else by name) and the cheapest of at least two priced ones per trade marked.
        private mutating func realOffers() -> [Accepted] {
            let offers = accepted(.offers, as: Offer.self)
            let firms = accepted(.firms, as: Firm.self)
            var best: Set<String> = []
            for (_, group) in Dictionary(grouping: offers, by: { Self.string(.object($0.fields), "tradeId") ?? "" }) {
                let priced = Self.byPrice(group)
                if priced.count >= 2, let first = priced.first { best.insert(first.id) }
            }
            return offers.map { offer in
                var fields = offer.fields
                fields["best"] = .bool(best.contains(offer.id))
                if Self.string(.object(fields), "firmId") == nil, let name = Self.string(.object(fields), "firm"),
                   let firm = firms.first(where: {
                       Self.string(.object($0.fields), "name")?.caseInsensitiveCompare(name) == .orderedSame
                   }) {
                    fields["firmId"] = .string(firm.id)
                }
                return Accepted(id: offer.id, fields: fields, full: offer.full)
            }
        }

        /// The offers with a readable price, cheapest first.
        private static func byPrice(_ offers: [Accepted]) -> [Accepted] {
            offers.compactMap { offer in
                string(.object(offer.fields), "price").flatMap(Money.parse).map { (offer, $0) }
            }.sorted { ($0.1, $0.0.id) < ($1.1, $1.0.id) }.map(\.0)
        }

        /// The trades with a signed inspection.
        private mutating func signedTrades() -> Set<String> {
            Set(accepted(.inspections, as: InspectionOverview.Row.self).filter { Self.string(.object($0.full), "signedAt") != nil }
                .compactMap { Self.string(.object($0.fields), "tradeId") })
        }

        /// The phase is the first trade neither signed off nor done, the progress the share of those.
        private mutating func realPhase(_ project: [String: WireJSON]) -> [String: WireJSON] {
            let signed = signedTrades()
            let trades = accepted(.trades, as: Trade.self).compactMap { trade -> (phase: Int64, id: String, done: Bool)? in
                guard case let .int(phase)? = trade.fields["phase"], let id = Self.string(.object(trade.fields), "id") else { return nil }
                // docs/haus-fragen.md: an optional trade counts neither in „Phase n von N“ nor in the progress.
                if trade.full["optional"] == .bool(true) { return nil }
                // docs/gewerk-erledigt.md: a done trade counts like a signed one.
                return (phase, id, signed.contains(id) || Self.string(.object(trade.fields), "scheduleState") == PlanShift.done)
            }.sorted { $0.phase < $1.phase }
            let done = trades.filter(\.done).count
            var project = project
            // docs/gewerke-verwalten.md: always from the live trades, so a deleted or added trade moves phase and total.
            guard let current = trades.first(where: { !$0.done }) ?? trades.last else {
                project["phase"] = .object(["current": .int(0), "total": .int(0), "tradeId": .string(""), "progressPercent": .int(0)])
                return project
            }
            project["phase"] = .object([
                "current": .int(Int64((trades.firstIndex { $0.id == current.id } ?? 0) + 1)), "total": .int(Int64(trades.count)),
                "tradeId": .string(current.id), "progressPercent": .int(Int64(done * 100 / trades.count)),
            ])
            return project
        }

        private mutating func realTrades(_ trades: [Accepted]) -> [WireJSON] {
            let offers = realOffers()
            let signed = signedTrades()
            func phase(_ trade: Accepted) -> Int64 { if case let .int(p)? = trade.fields["phase"] { p } else { .max } }
            return trades.enumerated().sorted { (phase($0.element), $0.offset) < (phase($1.element), $1.offset) }.map(\.element).map { trade in
                var fields = trade.fields
                let id = Self.string(.object(fields), "id") ?? ""
                let own = offers.filter { Self.string(.object($0.fields), "tradeId") == id }
                func day(_ key: String) -> WireJSON {
                    let iso = (Self.string(.object(trade.full), key) ?? "").split(separator: "-")
                    return .string(iso.count == 3 ? "\(iso[2]).\(iso[1]).\(iso[0])" : String(localized: "offen"))
                }
                if signed.contains(id) {
                    fields["scheduleState"] = .string("done")
                    fields["statusLabel"] = .string(PlanShift.signed)
                } else if Self.string(.object(fields), "scheduleState") == PlanShift.done {
                    fields["statusLabel"] = .string(String(localized: "Erledigt"))
                } else if Self.string(.object(fields), "statusLabel") == nil {
                    let awarded = own.contains { Self.string(.object($0.full), "state") == "awarded" }
                    fields["statusLabel"] = .string(
                        awarded ? DocumentDetails.awarded : Self.byPrice(own).count >= 2 ? String(localized: "Angebote vergleichen") : String(localized: "Angebote einholen"))
                }
                if fields["detail"] == nil || fields["detail"] == .null {
                    var phase = ""
                    if case let .int(number)? = fields["phase"] { phase = String(localized: "Phase \(number) · ") }
                    fields["detail"] = .object([
                        "phaseLabel": .string(phase + (Self.string(.object(fields), "name") ?? id)),
                        "facts": .array([(String(localized: "Beginn"), "startDate"), (String(localized: "Ende"), "endDate"), (String(localized: "Abnahme"), "acceptanceDate")].map {
                            .object(["label": .string($0.0), "value": day($0.1)])
                        }),
                        "offersSummary": .string(own.isEmpty ? String(localized: "noch keine") : String(localized: "\(own.count) erhalten")),
                    ])
                }
                return .object(fields)
            }
        }

        /// Per trade with at least two priced offers: every offer side by side, cheapest first; the owner picks one.
        private mutating func realComparisons() -> [WireJSON] {
            let offers = realOffers()
            return accepted(.trades, as: Trade.self).compactMap { trade -> WireJSON? in
                guard let tradeId = Self.string(.object(trade.fields), "id") else { return nil }
                let priced = Self.byPrice(offers.filter { Self.string(.object($0.fields), "tradeId") == tradeId })
                guard priced.count >= 2 else { return nil }
                func text(_ offer: Accepted, _ key: String) -> String { Self.string(.object(offer.fields), key) ?? "" }
                let prices = priced.map { Money.parse(text($0, "price")) ?? 0 }
                func state(_ offer: Accepted) -> String {
                    switch Self.string(.object(offer.full), "state") {
                    case "awarded": DocumentDetails.awarded
                    case "declined": String(localized: "Abgelehnt")
                    default: String(localized: "Offen")
                    }
                }
                func row(_ label: String, _ values: [String], strong: Bool = false) -> WireJSON {
                    .object([
                        "label": .string(label), "a": .string(values[0]), "b": .string(values[1]),
                        "values": .array(values.map(WireJSON.string)), "strong": .bool(strong),
                    ])
                }
                func received(_ offer: Accepted) -> String {
                    text(offer, "meta").components(separatedBy: " ").last.flatMap { $0.isEmpty ? nil : $0 } ?? "–"
                }
                let (a, b) = (priced[0], priced[1])
                let difference = prices[1] - prices[0]
                var note = difference == 0
                    ? String(localized: "Beide Angebote kosten gleich viel.")
                    : String(localized: "\(text(a, "firm")) ist \(Money.format(difference)) günstiger als \(text(b, "firm")).")
                let ai = OfferAnalysis.comparison(Self.jsonText(trade.full["offerComparison"]), priced.map(\.id))
                if let ai { note += ai.note }
                return .object([
                    "tradeId": .string(tradeId),
                    "offerIds": .array(priced.map { .string($0.id) }),
                    "columns": .array(priced.map { .string(text($0, "firm")) }),
                    "rows": .array([
                        row(String(localized: "Preis brutto"), priced.map { text($0, "price") }, strong: true),
                        row(String(localized: "Differenz"), prices.map { $0 == prices[0] ? "–" : "+ " + Money.format($0 - prices[0]) }),
                    ] + (ai?.rows ?? []).map { row($0.label, $0.values) } + [
                        row(String(localized: "Eingang"), priced.map(received)),
                        row(String(localized: "Status"), priced.map(state)),
                    ]),
                    "summary": .string(note),
                    "hint": .string(String(localized: "\(Self.string(.object(trade.fields), "name") ?? tradeId) · \(priced.count) Angebote")),
                    "pending": .string(String(localized: "Noch kein Angebot")),
                ])
            }
        }

        /// The fixture comparisons whose offers are all live.
        private mutating func comparisons() -> [WireJSON] {
            if !isDemo { return realComparisons() }
            let offerIds = Set(accepted(.offers, as: Offer.self).map(\.id))
            guard case let .array(fixtureComparisons)? = root["comparisons"] else { return [] }
            return fixtureComparisons.filter { comparison in
                guard case let .object(members) = comparison, case let .array(ids)? = members["offerIds"] else { return true }
                return ids.allSatisfy { id in
                    if case let .string(text) = id { return offerIds.contains(text) }
                    return false
                }
            }
        }

        private mutating func documents() throws -> WireJSON {
            guard case var .object(base)? = root["documents"],
                  case let .object(baseCounts)? = base["counts"]
            else { throw RepositoryError.decoding("documents.counts") }
            let items = accepted(.documents, as: DocumentItem.self) { item, _ in
                if DocumentKind(rawValue: item.kind) == nil { return "document of an unknown kind" }
                if let viewer = item.viewer, viewer.facts.count < SnapshotAssembler.minimumViewerFacts {
                    return "viewer with fewer than \(SnapshotAssembler.minimumViewerFacts) facts"
                }
                return nil
            }
            let imported = items.filter { Self.string(.object($0.full), "origin") == SnapshotAssembler.importOrigin }
                .compactMap { Self.string(.object($0.fields), "kind") }
            func importedOf(_ kind: String) -> Int { imported.filter { $0 == kind }.count }
            func baseCount(_ key: String) -> Int {
                if case let .int(value)? = baseCounts[key] { return Int(value) }
                return 0
            }
            // M10 A-P8: a real project counts its own documents, not the fixture's plus imports.
            if !isDemo {
                let kinds = items.compactMap { Self.string(.object($0.fields), "kind") }
                var counts = baseCounts
                counts["all"] = .int(Int64(kinds.count))
                var sums: [String: Int] = [:]
                for kind in ["offer", "contract", "invoice", "plan"] {
                    sums[kind] = kinds.filter { $0 == kind }.count
                    counts[kind] = .int(Int64(sums[kind] ?? 0))
                }
                counts["trades"] = .int(Int64(accepted(.trades, as: Trade.self).count))
                if case let .array(categories)? = base["categories"] {
                    base["categories"] = .array(categories.map { category in
                        guard case var .object(members) = category, let kind = Self.string(category, "kind"),
                              let sum = sums[kind] else { return category }
                        members["count"] = .string(String(sum))
                        return .object(members)
                    })
                }
                base["counts"] = .object(counts)
                base["items"] = .array(items.map { .object($0.fields) })
                return .object(base)
            }
            var counts = baseCounts
            counts["all"] = .int(Int64(baseCount("all") + imported.count))
            var sums: [String: Int] = [:]
            for kind in ["offer", "contract", "invoice", "plan"] {
                let sum = baseCount(kind) + importedOf(kind)
                counts[kind] = .int(Int64(sum))
                sums[kind] = sum
            }
            if case let .array(categories)? = base["categories"] {
                base["categories"] = .array(categories.map { category in
                    guard case var .object(members) = category, let kind = Self.string(category, "kind"),
                          let sum = sums[kind]
                    else { return category }
                    members["count"] = .string(String(sum))
                    return .object(members)
                })
            }
            base["counts"] = .object(counts)
            base["items"] = .array(items.map { .object($0.fields) })
            return .object(base)
        }

        /// The open defects; a resolved one (M9 W4) is left out without counting as skipped.
        private mutating func defectObjects() -> [WireJSON] {
            let gone = deletedTradeIds()
            return accepted(.defects, as: Defect.self) { defect, _ in
                DefectUrgency(rawValue: defect.urgency) == nil ? "defect with an unknown urgency" : nil
            }.filter { Self.string(.object($0.full), "status") != "resolved" }
                // docs/gewerke-verwalten.md: the defects of a deleted trade stay stored but are hidden until it comes back.
                .filter { !gone.contains(Self.string(.object($0.fields), "tradeId") ?? "") }
                .map { .object($0.fields) }
        }

        /// docs/gewerke-verwalten.md: the ids of the active project's deleted trades (a tombstone and no live record).
        private func deletedTradeIds() -> Set<String> {
            var live: Set<String> = [], gone: Set<String> = []
            for row in rows where row.table == .trades && row.projectId == active {
                guard case let .object(fields)? = try? WireJSON(data: row.fields), let id = Self.string(.object(fields), "id") else { continue }
                if row.deleted { gone.insert(id) } else { live.insert(id) }
            }
            return gone.subtracting(live)
        }

        /// M9 W4: the fixture's count plus the defects resolved in the app.
        private func resolvedCount() -> WireJSON? {
            let resolved = rows.filter { row in
                guard row.table == .defects, !row.deleted, row.projectId == active,
                      case let .object(fields)? = try? WireJSON(data: row.fields) else { return false }
                return fields["status"] == .string("resolved")
            }.count
            if !isDemo { return .object(["count": .string(String(resolved))]) }
            guard resolved > 0, case let .object(base)? = root["resolvedDefects"], case let .string(count)? = base["count"],
                  let n = Int(count) else { return nil }
            return .object(["count": .string(String(n + resolved))])
        }

        private mutating func notificationGroups() -> [WireJSON] {
            let items = accepted(.notifications, as: NotificationItem.self) { item, full in
                if Self.string(.object(full), "group") == nil { return "notification without group" }
                if NotificationKind(rawValue: item.kind) == nil { return "unknown notification kind" }
                do { _ = try RouteParser.target(item.target, field: "notifications.items.target") } catch {
                    return "malformed notification target"
                }
                return nil
            }
            var titles: [String] = []
            var grouped: [String: [WireJSON]] = [:]
            for item in items {
                guard let title = Self.string(.object(item.full), "group") else { continue }
                if grouped[title] == nil { titles.append(title) }
                // M9 W6: a read notification is no longer unread; `unread` stays for old clients.
                var fields = item.fields
                if Self.string(.object(item.full), "readAt") != nil { fields["unread"] = .bool(false) }
                grouped[title, default: []].append(.object(fields))
            }
            return titles.map { .object(["title": .string($0), "items": .array(grouped[$0] ?? [])]) }
        }

        // MARK: inspections

        private mutating func inspections() throws -> WireJSON {
            guard case var .object(base)? = root["inspections"], case var .object(overview)? = base["overview"] else {
                throw RepositoryError.decoding("inspections.overview")
            }
            let labels: [String: WireJSON] = Self.object(overview["statusLabels"]) ?? [:]
            let fixtureRows: [WireJSON]
            if case let .array(items)? = overview["rows"] { fixtureRows = items } else { fixtureRows = [] }

            var rows = accepted(.inspections, as: InspectionOverview.Row.self) { row, _ in
                if InspectionStatus(rawValue: row.status) == nil { return "overview row with an unknown status" }
                if labels[row.status] == nil { return "overview row whose status has no label" }
                do { _ = try RouteParser.route(row.route, field: "overview.route") } catch {
                    return "overview row with a malformed route"
                }
                return nil
            }.map { WireJSON.object($0.fields) }

            // The protocol screens need an accepted or reserved row of their trade: another status, a missing or
            // a skipped row is replaced by the fixture's row of that trade.
            for tradeId in SnapshotAssembler.protocolTrades where isDemo {
                let usable = rows.contains {
                    Self.string($0, "tradeId") == tradeId && Self.hasBanner(Self.string($0, "status"))
                }
                if usable { continue }
                guard let fixtureIndex = fixtureRows.firstIndex(where: { Self.string($0, "tradeId") == tradeId }) else { continue }
                let at = rows.firstIndex { Self.string($0, "tradeId") == tradeId }
                rows.removeAll { Self.string($0, "tradeId") == tradeId }
                rows.insert(fixtureRows[fixtureIndex], at: min(at ?? fixtureIndex, rows.count))
            }
            overview["rows"] = .array(rows)
            base["overview"] = .object(overview)
            return .object(base)
        }

        // MARK: strict decoding

        /// The live, decodable records of `table` for the active project, in `(sortKey, id)` order. Platform texts
        /// whose `ios` side is null take the `android` text (D22). A record that fails strict decoding, or that `reject`
        /// names a reason for, is left out and recorded in `skipped` (D23).
        private mutating func accepted<T: Decodable>(
            _ table: SyncSchema.Table,
            as type: T.Type,
            reject: (T, [String: WireJSON]) -> String? = { _, _ in nil }
        ) -> [Accepted] {
            let allowed = Set(SyncSchema.fixtureColumns(table).map(\.name))
            var out: [Accepted] = []
            for row in rows where row.table == table && !row.deleted {
                if table == .projects ? row.id != active : row.projectId != active { continue }
                let key = RecordEntity.key(table: table, id: row.id)
                guard case let .object(full)? = try? WireJSON(data: row.fields) else {
                    skipped[key] = "fields are not a JSON object"
                    continue
                }
                guard case let .object(fields) = Self.resolvingPlatformText(.object(full.filter { allowed.contains($0.key) })) else {
                    continue
                }
                if Self.hasMissingIosText(.object(fields)) {
                    skipped[key] = "platform text without an iOS value"
                    continue
                }
                let value: T
                do {
                    value = try JSONDecoder().decode(T.self, from: WireJSON.object(fields).data())
                } catch {
                    skipped[key] = "\(error)"
                    continue
                }
                if let reason = reject(value, full) {
                    skipped[key] = reason
                    continue
                }
                out.append(Accepted(id: row.id, fields: fields, full: full))
            }
            return out
        }

        // MARK: JSON helpers

        private static func object(_ value: WireJSON?) -> [String: WireJSON]? {
            if case let .object(members)? = value { return members }
            return nil
        }

        /// A JSON column as text: the store may hold it as text or already parsed.
        private static func jsonText(_ value: WireJSON?) -> String? {
            switch value {
            case let .string(text)?: text
            case let .object(members)?: String(data: WireJSON.object(members).data(), encoding: .utf8)
            default: nil
            }
        }

        private static func string(_ value: WireJSON, _ key: String) -> String? {
            if case let .object(members) = value, case let .string(text)? = members[key] { return text }
            return nil
        }

        private static func phaseTradeId(_ project: [String: WireJSON]) -> String? {
            guard let phase = object(project["phase"]) else { return nil }
            return string(.object(phase), "tradeId")
        }

        private static func hasBanner(_ status: String?) -> Bool {
            guard let status, let parsed = InspectionStatus(rawValue: status) else { return false }
            return parsed == .accepted || parsed == .reserved
        }

        private static func isPlatformText(_ members: [String: WireJSON]) -> Bool {
            Set(members.keys) == ["ios", "android"]
        }

        private static func resolvingPlatformText(_ value: WireJSON) -> WireJSON {
            switch value {
            case let .array(items):
                return .array(items.map(resolvingPlatformText))
            case var .object(members):
                if isPlatformText(members), members["ios"] == .null, case .string? = members["android"] {
                    members["ios"] = members["android"]
                    return .object(members)
                }
                return .object(members.mapValues(resolvingPlatformText))
            default:
                return value
            }
        }

        private static func hasMissingIosText(_ value: WireJSON) -> Bool {
            switch value {
            case let .array(items):
                return items.contains(where: hasMissingIosText)
            case let .object(members):
                if isPlatformText(members), members["ios"] == .null { return true }
                return members.values.contains(where: hasMissingIosText)
            default:
                return false
            }
        }
    }
}
