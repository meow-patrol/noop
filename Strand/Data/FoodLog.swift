import Foundation
import WhoopStore

/// One food typed into the calorie calculator.
struct FoodEntry: Identifiable, Equatable, Codable {
    var id = UUID()
    var name: String
    var kcal: Int
    var loggedAt = Date()
}

/// On-device food log, laid out like the hydration log: a JSON list per local day for the editable
/// entries, with the day total banked in `metricSeries` so it charts like any other stat. It has its own
/// source, so an imported food CSV is never overwritten or added to.
enum FoodLog {
    static let sourceId = "food-log"
    static let key = "calories_in"
    static let goalWeightKey = "noop.calorieGoalWeightKg"
    static let activityKey = "noop.calorieActivity"
    static let kcalRange = 1...10_000

    static func total(_ entries: [FoodEntry]) -> Int { entries.reduce(0) { $0 + $1.kcal } }

    /// Reads a typed number, accepting a comma as the decimal mark. nil unless it is a positive number.
    static func number(_ text: String) -> Double? {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        guard let value = Double(cleaned), value.isFinite, value > 0 else { return nil }
        return value
    }

    /// Typed calories as a whole number inside `kcalRange`, else nil.
    static func kcal(_ text: String) -> Int? {
        guard let value = number(text), value <= Double(kcalRange.upperBound) else { return nil }
        let whole = Int(value.rounded())
        return kcalRange.contains(whole) ? whole : nil
    }

    private static func storageKey(_ day: String) -> String { "noop.foodEntries." + day }

    static func entries(day: String, defaults: UserDefaults = .standard) -> [FoodEntry] {
        guard let data = defaults.data(forKey: storageKey(day)) else { return [] }
        return (try? JSONDecoder().decode([FoodEntry].self, from: data)) ?? []
    }

    static func save(_ entries: [FoodEntry], day: String, defaults: UserDefaults = .standard) {
        guard let data = try? JSONEncoder().encode(entries) else { return }
        defaults.set(data, forKey: storageKey(day))
    }
}

extension Repository {
    /// Replace a day's food entries and re-bank its total.
    func setFoodEntries(_ entries: [FoodEntry], day: String) async {
        FoodLog.save(entries, day: day)
        guard let store = await storeHandle() else { return }
        _ = try? await store.upsertMetricSeries(
            [MetricPoint(day: day, key: FoodLog.key, value: Double(FoodLog.total(entries)))],
            deviceId: FoodLog.sourceId)
    }
}
