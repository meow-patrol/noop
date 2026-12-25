//  HomeDashboard.swift
//  NOOP · the Home layout: a quiet date row, a greeting, the recovery arc, then four habit tiles.
//
//  Presentation only. LiquidTodayView resolves every value and passes it in; nothing here reads
//  the repository or computes a score.

import SwiftUI
import StrandDesign

// MARK: - Recovery band

/// The green / yellow / red read of a recovery score. The cut-offs match
/// `CoupledView.optimalStrainRange`, so the ring's colour and the strain goal always agree.
enum HomeRecoveryBand: Equatable {
    case green
    case yellow
    case red

    static func resolve(_ score: Double?) -> HomeRecoveryBand? {
        guard let score else { return nil }
        if score >= 67 { return .green }
        if score >= 34 { return .yellow }
        return .red
    }

    var tint: Color {
        switch self {
        case .green: return StrandPalette.chargeColor
        case .yellow: return StrandPalette.recovery055
        case .red: return StrandPalette.recovery000
        }
    }

    var word: String {
        switch self {
        case .green: return String(localized: "Optimal")
        case .yellow: return String(localized: "Moderate")
        case .red: return String(localized: "Low")
        }
    }

    var headline: String {
        switch self {
        case .green: return String(localized: "You're in the green.")
        case .yellow: return String(localized: "You're in the yellow.")
        case .red: return String(localized: "You're in the red.")
        }
    }
}

// MARK: - Date row and greeting

/// Day-to-day arrows around the date, which opens the calendar.
struct HomeDateRow: View {
    let title: String
    let canGoBack: Bool
    let canGoForward: Bool
    let onStep: (Int) -> Void
    let onPick: () -> Void

    var body: some View {
        HStack {
            arrow("chevron.left", enabled: canGoBack) { onStep(1) }
                .accessibilityLabel("Previous day")
            Spacer()
            Button(action: onPick) {
                HStack(spacing: NoopMetrics.space1) {
                    Image(systemName: "calendar").accessibilityHidden(true)
                    Text(title)
                }
                .font(StrandFont.caption)
                .foregroundStyle(StrandPalette.textTertiary)
                .lineLimit(1)
                .padding(.vertical, NoopMetrics.space1)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(title). Tap to pick a day, swipe to change day.")
            Spacer()
            arrow("chevron.right", enabled: canGoForward) { onStep(-1) }
                .accessibilityLabel("Next day")
        }
    }

    private func arrow(_ icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(StrandPalette.textSecondary)
                .frame(width: NoopMetrics.compactControlSize, height: NoopMetrics.compactControlSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : StrandPalette.disabledOpacity)
    }
}

/// "Good morning" with one practical line under it.
struct HomeGreeting: View {
    let mood: DayMood

    private var greeting: LocalizedStringKey {
        switch mood {
        case .morning: return "Good morning"
        case .afternoon: return "Good afternoon"
        case .evening: return "Good evening"
        case .night: return "Good night"
        }
    }

    private var line: LocalizedStringKey {
        switch mood {
        case .morning: return "Here is how you slept and recovered."
        case .afternoon: return "There is still time for a walk."
        case .evening: return "Here is how today went."
        case .night: return "Going to bed now helps tomorrow's sleep score."
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space1) {
            Text(greeting)
                .font(StrandFont.title1)
                .foregroundStyle(StrandPalette.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(line)
                .font(StrandFont.body)
                .foregroundStyle(StrandPalette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Recovery arc

/// Recovery as a half circle that fills from left to right, with a plain marker at its end. A nil score
/// draws the empty track and a dash, never a zero.
struct HomeDayArc: View {
    let score: Double?
    let caption: String
    let tint: Color

    @State private var shownFraction: Double = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let diameter: CGFloat = 264
    private let lineWidth: CGFloat = 14
    private let marker: CGFloat = 26

    private var fraction: Double { max(0, min(1, (score ?? 0) / 100)) }

    var body: some View {
        ZStack {
            half(1).stroke(StrandPalette.surfaceInset, style: strokeStyle)
            if score != nil {
                half(shownFraction).stroke(tint, style: strokeStyle)
                Circle()
                    .fill(tint)
                    .overlay(Circle().strokeBorder(StrandPalette.surfaceRaised, lineWidth: 4))
                    .frame(width: marker, height: marker)
                    .offset(x: -diameter / 2)
                    .rotationEffect(.degrees(180 * shownFraction))
            }
        }
        .frame(width: diameter, height: diameter)
        .padding(marker / 2)
        // Only the top half of the circle is drawn, so only that half takes up room.
        .frame(height: diameter / 2 + marker, alignment: .top)
        .overlay(alignment: .bottom) { reading }
        .contentShape(Rectangle())
        .onAppear { drawIn() }
        .onChangeCompat(of: fraction) { _ in drawIn() }
    }

    private var reading: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: NoopMetrics.spaceHalf) {
                Text(score.map { String(Int($0.rounded())) } ?? LiquidTodayView.noValueDash)
                    .font(StrandFont.display(72))
                    .tracking(-2)
                    .foregroundStyle(StrandPalette.textPrimary)
                if score != nil {
                    Text(verbatim: "%")
                        .font(StrandFont.rounded(24))
                        .foregroundStyle(StrandPalette.textSecondary)
                }
            }
            Text(caption)
                .font(StrandFont.subhead)
                .foregroundStyle(StrandPalette.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: diameter - 4 * lineWidth)
    }

    private var strokeStyle: StrokeStyle { StrokeStyle(lineWidth: lineWidth, lineCap: .round) }

    /// The top half of a circle, drawn from the left end.
    private func half(_ fraction: Double) -> some Shape {
        Circle()
            .trim(from: 0, to: CGFloat(0.5 * fraction))
            .rotation(.degrees(180))
    }

    private func drawIn() {
        withAnimation(StrandMotion.drawIn(reduced: reduceMotion)) { shownFraction = fraction }
    }
}

// MARK: - Habit tile

/// One habit: a line icon in a ring that fills towards the goal, then the value and what it is out of.
struct HomeHabitTile: View {
    let label: LocalizedStringKey
    let icon: String
    let tint: Color
    let value: String
    let detail: String
    let progress: Double

    private var reached: Bool { progress >= 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space3) {
            HStack(alignment: .top) {
                ZStack {
                    Circle().stroke(tint.opacity(0.16), lineWidth: 4)
                    Circle()
                        .trim(from: 0, to: CGFloat(max(0, min(1, progress))))
                        .stroke(tint, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .opacity(progress > 0 ? 1 : 0)
                    Image(systemName: icon)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(tint)
                }
                .frame(width: 46, height: 46)
                .accessibilityHidden(true)
                Spacer()
                if reached {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(StrandPalette.accent)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(StrandPalette.accentMuted))
                        .accessibilityLabel("Goal met")
                }
            }
            VStack(alignment: .leading, spacing: NoopMetrics.spaceHalf) {
                Text(label)
                    .font(StrandFont.subhead)
                    .foregroundStyle(StrandPalette.textSecondary)
                Text(value)
                    .font(StrandFont.number(24, weight: .bold))
                    .foregroundStyle(StrandPalette.textPrimary)
                Text(detail)
                    .font(StrandFont.caption)
                    .foregroundStyle(StrandPalette.textTertiary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// Minutes as "8:12". Nil reads as the shared dash.
    static func clockText(minutes: Double?) -> String {
        guard let minutes else { return LiquidTodayView.noValueDash }
        let total = max(0, Int(minutes.rounded()))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

// MARK: - Status row

/// The readiness line with a disclosure chevron.
struct HomeStatusRow: View {
    let text: String
    let expanded: Bool

    var body: some View {
        HStack(spacing: NoopMetrics.space3) {
            Text(text)
                .font(StrandFont.body)
                .foregroundStyle(StrandPalette.textPrimary)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: NoopMetrics.space2)
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(StrandPalette.textSecondary)
                .rotationEffect(.degrees(expanded ? 90 : 0))
                .accessibilityHidden(true)
        }
    }
}

#if DEBUG
#Preview("Home · recovery arc") {
    VStack(spacing: 24) {
        HomeGreeting(mood: .morning)
        HomeDayArc(score: 82, caption: "Recovery · Optimal", tint: HomeRecoveryBand.green.tint)
        HomeHabitTile(label: "Sleep", icon: "bed.double", tint: StrandPalette.restColor,
                      value: HomeHabitTile.clockText(minutes: 492), detail: "of 8:00", progress: 1)
    }
    .padding(24)
    .background(DayMoodBackdrop(fillsScreen: true))
    .preferredColorScheme(.dark)
}
#endif
