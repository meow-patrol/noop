import SwiftUI
import StrandDesign
import StrandAnalytics

/// The calorie calculator: what is left to eat today, a quick food log, and the weight goal behind it.
struct CalorieCalculatorView: View {
    private enum Field: Hashable { case food, kcal, weight, goal }

    @EnvironmentObject var repo: Repository
    @EnvironmentObject var profile: ProfileStore
    @AppStorage(UnitPrefs.systemKey) private var unitSystemRaw = UnitSystem.metric.rawValue
    /// 0 = no goal weight set, which holds the current weight.
    @AppStorage(FoodLog.goalWeightKey) private var goalWeightKg = 0.0
    @AppStorage(FoodLog.activityKey) private var activityRaw = CalorieActivity.light.rawValue

    @State private var day = Repository.localDayKey(Date())
    @State private var entries: [FoodEntry] = []
    @State private var foodDraft = ""
    @State private var kcalDraft = ""
    @State private var weightDraft = ""
    @State private var goalDraft = ""
    @FocusState private var focus: Field?

    private static let weightRangeKg = 30.0...250.0

    private var imperial: Bool { unitSystemRaw == UnitSystem.imperial.rawValue }
    private var massUnit: String { imperial ? "lb" : "kg" }
    private var eaten: Int { FoodLog.total(entries) }
    private var plan: CaloriePlan? {
        CaloriePlan.make(sex: profile.sex, age: profile.age, heightCm: profile.heightCm,
                         weightKg: profile.weightKg, goalWeightKg: goalWeightKg > 0 ? goalWeightKg : nil,
                         activity: CalorieActivity(rawValue: activityRaw) ?? .light)
    }

    var body: some View {
        ScreenScaffold(title: "Calorie Calculator", topBackground: liquidScaffoldSky()) {
            VStack(alignment: .leading, spacing: NoopMetrics.sectionGap) {
                if let plan { summaryCard(plan) }
                addFoodCard
                if !entries.isEmpty { eatenCard }
                goalCard
                Text("An estimate from your age, height, sex and weight in Settings. Not medical advice.")
                    .font(StrandFont.footnote)
                    .foregroundStyle(StrandPalette.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .onAppear {
            loadToday()
            weightDraft = massText(profile.weightKg)
            goalDraft = goalWeightKg > 0 ? massText(goalWeightKg) : ""
        }
    }

    // MARK: - Summary

    private func summaryCard(_ plan: CaloriePlan) -> some View {
        let target = Int(plan.targetKcal.rounded())
        let left = target - eaten
        return NoopCard {
            VStack(spacing: NoopMetrics.space2) {
                Text(verbatim: "\(abs(left))")
                    .font(StrandFont.rounded(56, weight: .bold))
                    .foregroundStyle(left < 0 ? StrandPalette.metricAmber : StrandPalette.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(left < 0 ? "kcal over" : "kcal left")
                    .font(StrandFont.headline)
                    .foregroundStyle(StrandPalette.textSecondary)
                ProgressView(value: min(1, Double(eaten) / Double(max(target, 1))))
                    .tint(StrandPalette.accent)
                    .accessibilityHidden(true)
                Text("Eaten \(eaten) of \(target) kcal")
                    .font(StrandFont.footnote)
                    .foregroundStyle(StrandPalette.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)
        }
    }

    // MARK: - Food

    private var addFoodCard: some View {
        NoopCard {
            VStack(alignment: .leading, spacing: NoopMetrics.space3) {
                Text("Add food").strandOverline()
                TextField("What did you eat? (optional)", text: $foodDraft)
                    .textFieldStyle(.roundedBorder)
                    .focused($focus, equals: .food)
                HStack(spacing: NoopMetrics.space3) {
                    numberField("Calories", text: $kcalDraft, field: .kcal)
                    unitLabel("kcal")
                    NoopButton("Add", systemImage: "plus", kind: .primary) { addFood() }
                        .disabled(FoodLog.kcal(kcalDraft) == nil)
                }
            }
        }
    }

    private var eatenCard: some View {
        NoopCard {
            VStack(alignment: .leading, spacing: NoopMetrics.space2) {
                Text("Eaten today").strandOverline()
                ForEach(entries) { entry in
                    HStack(spacing: NoopMetrics.space2) {
                        Text(entry.name.isEmpty ? String(localized: "Food") : entry.name)
                            .font(StrandFont.body)
                            .foregroundStyle(StrandPalette.textPrimary)
                        Spacer(minLength: NoopMetrics.space2)
                        Text("\(entry.kcal) kcal")
                            .font(StrandFont.captionNumber)
                            .foregroundStyle(StrandPalette.textSecondary)
                        Button { update(entries.filter { $0.id != entry.id }) } label: {
                            Image(systemName: "trash")
                                .foregroundStyle(StrandPalette.textTertiary)
                                .frame(width: NoopMetrics.compactControlSize,
                                       height: NoopMetrics.compactControlSize)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Delete")
                    }
                }
            }
        }
    }

    // MARK: - Goal

    private var goalCard: some View {
        NoopCard {
            VStack(alignment: .leading, spacing: NoopMetrics.space3) {
                Text("Your goal").strandOverline()
                HStack(spacing: NoopMetrics.space3) {
                    Text("Weight").font(StrandFont.body).foregroundStyle(StrandPalette.textPrimary)
                    numberField("Weight", text: $weightDraft, field: .weight)
                    unitLabel(massUnit)
                }
                HStack(spacing: NoopMetrics.space3) {
                    Text("Goal weight").font(StrandFont.body).foregroundStyle(StrandPalette.textPrimary)
                    numberField("Goal weight", text: $goalDraft, field: .goal)
                    unitLabel(massUnit)
                }
                Picker("Activity", selection: $activityRaw) {
                    Text("Mostly sitting").tag(CalorieActivity.sitting.rawValue)
                    Text("Lightly active").tag(CalorieActivity.light.rawValue)
                    Text("Active").tag(CalorieActivity.active.rawValue)
                    Text("Very active").tag(CalorieActivity.veryActive.rawValue)
                }
                .pickerStyle(.menu)
                NoopButton("Save", kind: .secondary, fullWidth: true) { saveGoal() }
                    .disabled(!goalIsValid)
                if let plan { goalNote(plan) }
            }
        }
    }

    @ViewBuilder private func goalNote(_ plan: CaloriePlan) -> some View {
        Group {
            switch plan.limit {
            case .under18:
                Text("Under 18, the target keeps your weight steady. Ask a doctor before trying to change it.")
            case .goalUnderweight:
                Text("That goal is below a healthy weight for your height, so the target keeps your weight steady.")
            case .restingFloor, nil:
                if let weeks = plan.weeksToGoal {
                    Text("Weeks to your goal, roughly: \(Int(weeks.rounded(.up)))")
                }
            }
        }
        .font(StrandFont.footnote)
        .foregroundStyle(StrandPalette.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - Pieces

    private func numberField(_ title: LocalizedStringKey, text: Binding<String>, field: Field) -> some View {
        TextField(title, text: text)
            .textFieldStyle(.roundedBorder)
            .multilineTextAlignment(.trailing)
            .focused($focus, equals: field)
            #if os(iOS)
            .keyboardType(.decimalPad)
            #endif
    }

    private func unitLabel(_ unit: String) -> some View {
        Text(verbatim: unit)
            .font(StrandFont.footnote)
            .foregroundStyle(StrandPalette.textTertiary)
    }

    private func massText(_ kg: Double) -> String {
        let shown = imperial ? kg * UnitFormatter.poundsPerKilogram : kg
        return String(format: "%.1f", shown)
    }

    private func kilograms(_ text: String) -> Double? {
        guard let value = FoodLog.number(text) else { return nil }
        let kg = imperial ? value / UnitFormatter.poundsPerKilogram : value
        return Self.weightRangeKg.contains(kg) ? kg : nil
    }

    private var goalIsValid: Bool {
        kilograms(weightDraft) != nil && (goalDraft.isEmpty || kilograms(goalDraft) != nil)
    }

    // MARK: - Actions

    private func loadToday() {
        day = Repository.localDayKey(Date())
        entries = FoodLog.entries(day: day)
    }

    private func addFood() {
        guard let kcal = FoodLog.kcal(kcalDraft) else { return }
        // Re-resolved here so a screen left open past midnight logs to the new day.
        if day != Repository.localDayKey(Date()) { loadToday() }
        let name = foodDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        update(entries + [FoodEntry(name: name, kcal: kcal)])
        foodDraft = ""
        kcalDraft = ""
        focus = nil
    }

    private func update(_ next: [FoodEntry]) {
        entries = next
        let loggedDay = day
        Task { await repo.setFoodEntries(next, day: loggedDay) }
    }

    /// The weight is NOOP's own profile weight, so every calorie figure keeps using the same one. It is
    /// only written when the typed text changed, so saving a goal never rounds the stored weight.
    private func saveGoal() {
        guard let weight = kilograms(weightDraft) else { return }
        if weightDraft != massText(profile.weightKg) { profile.weightKg = weight }
        if goalDraft.isEmpty {
            goalWeightKg = 0
        } else if let goal = kilograms(goalDraft) {
            goalWeightKg = goal
        }
        focus = nil
    }
}
