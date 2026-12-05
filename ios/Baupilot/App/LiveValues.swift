import Foundation

/// M9 W3, W12–W15: the check screens laid over the `values` stored at their step. Pure; without stored values every
/// function returns its input, so the fixture (and every snapshot) is unchanged. Port of Android's `LiveValues.kt`.
nonisolated enum LiveValues {
    /// W12: the length of the pressure test. The prototype names none; 12:40 left at 58 % gives 30 minutes.
    static let pressureTestMinutes = 30

    /// The values stored at the step of `route` (no part), or `nil`.
    static func values(at route: AppRoute, in steps: [LiveStep]) -> [String: WireJSON]? {
        guard let key = StepKeys.of(route), let values = steps.first(where: { $0.key == key })?.values,
              !values.isEmpty else { return nil }
        return values
    }

    /// Lays the stored values over every check model of `models` (keyed by route).
    static func apply<Model>(
        _ models: [AppRoute: Model], _ steps: [LiveStep], _ transform: (Model, [String: WireJSON]) -> Model
    ) -> [AppRoute: Model] {
        guard !steps.isEmpty else { return models }
        var out = models
        for (route, model) in models {
            if let values = values(at: route, in: steps) { out[route] = transform(model, values) }
        }
        return out
    }

    private static func text(_ value: WireJSON?) -> String? {
        if case let .string(text)? = value { return text }
        return nil
    }

    // MARK: - W3 Rauchwarnmelder

    static func smoke(_ model: SmokeCheckModel, _ values: [String: WireJSON]) -> SmokeCheckModel {
        guard case let .bool(on)? = values["reminder"] else { return model }
        var out = model
        out.reminderInitiallyOn = on
        return out
    }

    // MARK: - W13 Raumprüfung Bad

    /// The stored hollow tile ids, or `nil` when nothing is stored.
    static func hollowIds(_ values: [String: WireJSON]?) -> Set<String>? {
        guard case let .array(items)? = values?["hollow"] else { return nil }
        return Set(items.compactMap { text($0) })
    }

    /// Tiles marked as stored; the result line counts them ("3 Fliesen klingen hohl", "1 Fliese klingt hohl"). The
    /// fixture's location note "(vor der Dusche)" belongs to the fixture's tiles and is dropped once they change.
    static func tiles(_ model: TileCheckModel, _ values: [String: WireJSON]) -> TileCheckModel {
        guard let hollow = hollowIds(values), hollow != Set(model.tiles.filter(\.hollow).map(\.id)) else { return model }
        let mark = model.tiles.first(where: \.hollow)?.label ?? model.markHint.split(separator: " ").last.map(String.init) ?? ""
        let base = LiveStatus.withNumbers(String(model.result.prefix { $0 != "(" }).trimmingCharacters(in: .whitespaces), hollow.count)
        var out = model
        out.result = hollow.count == 1
            ? base.replacingOccurrences(of: "Fliesen klingen", with: "Fliese klingt")
            : base.replacingOccurrences(of: "Fliese klingt", with: "Fliesen klingen")
        out.tiles = model.tiles.enumerated().map { index, tile in
            var t = tile
            let plain = tile.accessibilityLabel.split(separator: ":").first.map(String.init) ?? ""
            t.hollow = hollow.contains(tile.id)
            t.label = t.hollow ? mark : nil
            t.accessibilityLabel = t.hollow ? "\(plain): \(mark)" : (plain.isEmpty ? "Fliese \(index + 1)" : plain)
            return t
        }
        return out
    }

    // MARK: - W14 Raumprüfung Wohnen

    /// The wall named in `values.wall` is the current one; a done wall stays done.
    static func paint(_ model: PaintCheckModel, _ values: [String: WireJSON]) -> PaintCheckModel {
        guard let wall = text(values["wall"]), model.walls.contains(where: { $0.name == wall }) else { return model }
        var out = model
        out.walls = model.walls.map { tab in
            var t = tab
            if tab.name == wall { t.state = .now } else if tab.state == .now { t.state = .open }
            return t
        }
        return out
    }

    // MARK: - W15 Belegreife

    /// Stored readings: day number → °C.
    static func days(_ values: [String: WireJSON]?) -> [Int: Int] {
        guard case let .object(days)? = values?["days"] else { return [:] }
        var out: [Int: Int] = [:]
        for (day, value) in days {
            if let n = Int(day), case let .int(celsius) = value { out[n] = Int(celsius) }
        }
        return out
    }

    /// Stored days are drawn as recorded bars with their own height (as the plan bars); the action names the next day.
    static func readiness(_ model: ReadinessCheckModel, _ values: [String: WireJSON]) -> ReadinessCheckModel {
        let stored = days(values)
        guard !stored.isEmpty else { return model }
        var out = model
        let scale = Double(ScreenCopy.EsBelegreife.barScaleValue)
        let height = Double(ScreenCopy.EsBelegreife.barScaleHeight)
        out.chart.bars = model.chart.bars.enumerated().map { index, bar in
            guard let celsius = stored[index + 1] else { return bar }
            let clamped = Double(min(max(celsius, 0), ScreenCopy.EsBelegreife.barScaleValue))
            return ReadinessCheckModel.Bar(height: Int((clamped / scale * height).rounded()), kind: .recorded)
        }
        let next = min(max(model.recordedDays, stored.keys.max() ?? 0) + 1, model.chart.bars.count)
        out.nextDay = next
        out.storedDays = stored
        out.chart.action = LiveStatus.withNumbers(model.chart.action, next)
        return out
    }

    // MARK: - W12 Druckprobe

    static func pressure(_ model: PressureCheckModel, _ values: [String: WireJSON]) -> PressureCheckModel {
        var out = model
        if let start = text(values["startedAt"]) { out.startedAt = ISO8601DateFormatter().date(from: start) }
        out.endReading = text(values["endBar"])
        return out
    }

    /// The timer at `now` for a test started at `start`: the ring's elapsed fraction, "mm:ss" left, and the fixture
    /// texts with their numbers and the start time replaced.
    static func pressureTimer(_ timer: PressureCheckModel.Timer, start: Date, now: Date) -> PressureCheckModel.Timer {
        let total = Double(pressureTestMinutes * 60)
        let elapsed = min(max(now.timeIntervalSince(start), 0), total)
        let left = Int(total - elapsed)
        let remaining = String(format: "%02d:%02d", left / 60, left % 60)
        var out = timer
        out.fraction = elapsed / total
        out.remaining = remaining
        out.remainingLabel = timer.remainingLabel.replacingOccurrences(of: timer.remaining, with: remaining)
        out.accessibilityLabel = LiveStatus.withNumbers(timer.accessibilityLabel, Int(out.fraction * 100))
        let clock = DateFormatter()
        clock.locale = Locale(identifier: "de_DE")
        clock.timeZone = TimeZone(identifier: "Europe/Berlin")
        clock.dateFormat = "HH:mm"
        if let range = timer.startLabel.range(of: #"[0-9]{1,2}:[0-9]{2}"#, options: .regularExpression) {
            out.startLabel = timer.startLabel.replacingCharacters(in: range, with: clock.string(from: start))
        }
        return out
    }
}
