//  HomeDashboard.swift
//  NOOP · the ring-first Home layout: one large recovery ring over a mountain backdrop, a
//  Sleep / Strain / HRV row, a status card, and the "Today's Activity" cards.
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

    var icon: String {
        switch self {
        case .green: return "checkmark"
        case .yellow: return "equal"
        case .red: return "arrow.down"
        }
    }
}

// MARK: - Recovery ring

/// The large open ring: label, percentage and state pill in the centre. A nil score draws the empty
/// track and a dash, never a zero.
struct HomeRecoveryRing: View {
    let score: Double?
    let pill: String
    let tint: Color

    @State private var shownFraction: Double = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let diameter: CGFloat = 224
    private let lineWidth: CGFloat = 13
    /// Three quarters of a circle, with the gap centred at the bottom.
    private let span: Double = 0.75

    private var fraction: Double { max(0, min(1, (score ?? 0) / 100)) }

    private var numberText: String {
        guard let score else { return LiquidTodayView.noValueDash }
        return String(Int(score.rounded()))
    }

    var body: some View {
        ZStack {
            arc(to: 1)
                .stroke(StrandPalette.surfaceInset, style: strokeStyle)
                .rotationEffect(.degrees(135))
            arc(to: shownFraction)
                .stroke(tint, style: strokeStyle)
                .rotationEffect(.degrees(135))
                .shadow(color: tint.opacity(0.45), radius: 10)
                // A rounded cap still paints a dot at zero length, which would read as a real score.
                .opacity(score == nil ? 0 : 1)

            VStack(spacing: NoopMetrics.space1) {
                Text("Recovery")
                    .font(StrandFont.subhead)
                    .foregroundStyle(StrandPalette.textPrimary)
                HStack(alignment: .firstTextBaseline, spacing: 1) {
                    Text(numberText)
                        .font(StrandFont.rounded(56, weight: .semibold))
                    if score != nil {
                        Text(verbatim: "%")
                            .font(StrandFont.rounded(26, weight: .semibold))
                    }
                }
                .foregroundStyle(StrandPalette.textPrimary)
                Text(pill)
                    .font(StrandFont.caption.weight(.semibold))
                    .foregroundStyle(tint)
                    .lineLimit(1)
                    .padding(.horizontal, NoopMetrics.space3)
                    .padding(.vertical, NoopMetrics.space1)
                    .background(Capsule().fill(tint.opacity(0.2)))
            }
        }
        .frame(width: diameter, height: diameter)
        .contentShape(Circle())
        .onAppear { drawIn() }
        .onChangeCompat(of: fraction) { _ in drawIn() }
    }

    private var strokeStyle: StrokeStyle {
        StrokeStyle(lineWidth: lineWidth, lineCap: .round)
    }

    private func arc(to fraction: Double) -> some Shape {
        Circle()
            .inset(by: lineWidth / 2)
            .trim(from: 0, to: CGFloat(span * fraction))
    }

    private func drawIn() {
        withAnimation(StrandMotion.drawIn(reduced: reduceMotion)) { shownFraction = fraction }
    }
}

// MARK: - Stat under the ring

struct HomeStat: View {
    let label: String
    let value: String
    var tint: Color = StrandPalette.textPrimary

    var body: some View {
        VStack(spacing: NoopMetrics.spaceHalf) {
            Text(label)
                .font(StrandFont.caption)
                .foregroundStyle(StrandPalette.textSecondary)
            Text(value)
                .font(StrandFont.number(22))
                .foregroundStyle(tint)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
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

/// The "You're in the green" row: a tinted disc, a headline, a detail line and a disclosure chevron.
struct HomeStatusRow: View {
    let icon: String
    let tint: Color
    let headline: String
    let detail: String
    let expanded: Bool

    var body: some View {
        HStack(spacing: NoopMetrics.space3) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(StrandPalette.surfaceBase)
                .frame(width: 30, height: 30)
                .background(Circle().fill(tint))
                .padding(6)
                .background(Circle().fill(tint.opacity(0.18)))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: NoopMetrics.spaceHalf) {
                Text(headline)
                    .font(StrandFont.headline)
                    .foregroundStyle(StrandPalette.textPrimary)
                Text(detail)
                    .font(StrandFont.subhead)
                    .foregroundStyle(StrandPalette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: NoopMetrics.space2)
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(StrandPalette.textSecondary)
                .rotationEffect(.degrees(expanded ? 90 : 0))
                .accessibilityHidden(true)
        }
    }
}

// MARK: - Activity cards

/// Progress towards the day's suggested strain. `goalText` is nil until recovery is scored, and the row
/// then says so instead of showing a guessed target.
struct HomeStrainGoalRow: View {
    let currentText: String
    let goalText: String?
    let fraction: Double

    var body: some View {
        HStack(spacing: NoopMetrics.space3) {
            Image(systemName: "figure.run")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(StrandPalette.effortColor)
                .frame(width: 34)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: NoopMetrics.space1) {
                HStack {
                    Text("Strain Goal")
                        .font(StrandFont.subhead)
                        .foregroundStyle(StrandPalette.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(StrandPalette.textTertiary)
                        .accessibilityHidden(true)
                }
                if let goalText {
                    Text(verbatim: "\(currentText) / \(goalText)")
                        .font(StrandFont.captionNumber)
                        .foregroundStyle(StrandPalette.textSecondary)
                } else {
                    Text("Your goal appears once today's recovery is scored.")
                        .font(StrandFont.caption)
                        .foregroundStyle(StrandPalette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                HomeProgressBar(fraction: fraction, tint: StrandPalette.effortColor)
                    .padding(.top, NoopMetrics.spaceHalf)
            }
            .multilineTextAlignment(.leading)
        }
    }
}

struct HomeProgressBar: View {
    let fraction: Double
    let tint: Color

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(StrandPalette.surfaceInset)
                Capsule().fill(tint)
                    .frame(width: proxy.size.width * CGFloat(max(0, min(1, fraction))))
            }
        }
        .frame(height: 7)
        .accessibilityHidden(true)
    }
}

/// Last night's sleep score, its recent trend and the time asleep.
struct HomeSleepPerformanceRow: View {
    let scoreText: String
    let durationText: String
    let trend: [Double]

    var body: some View {
        VStack(alignment: .leading, spacing: NoopMetrics.space2) {
            Text("Sleep Performance")
                .font(StrandFont.subhead)
                .foregroundStyle(StrandPalette.textPrimary)
            HStack(alignment: .center, spacing: NoopMetrics.space3) {
                Text(scoreText)
                    .font(StrandFont.number(28))
                    .foregroundStyle(StrandPalette.textPrimary)
                if trend.count > 1 {
                    Sparkline(values: trend, gradient: StrandPalette.effortGradient, showsHover: false)
                        .frame(height: 34)
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                } else {
                    Spacer()
                }
                Text(durationText)
                    .font(StrandFont.number(18))
                    .foregroundStyle(StrandPalette.effortColor)
            }
            .lineLimit(1)
        }
    }
}

// MARK: - Mountain backdrop

/// A night mountain range drawn from shapes, fading into the plain canvas. `fillsScreen` carries the
/// faint blue wash behind the whole scroll instead of stopping it below the ring.
struct HomeMountainBackdrop: View {
    let fillsScreen: Bool

    private let rangeHeight: CGFloat = 430

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(
                colors: [StrandPalette.effortDeep.opacity(0.30), StrandPalette.effortDeep.opacity(0.06)],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: fillsScreen ? nil : rangeHeight)
            .mask(fade(enabled: !fillsScreen))

            ZStack {
                HomeRidge(heights: [0.50, 0.62, 0.55, 0.78, 0.66, 0.88, 0.70, 0.80, 0.60, 0.72, 0.58])
                    .fill(StrandPalette.textTertiary.opacity(0.16))
                HomeRidge(heights: [0.60, 0.48, 0.66, 0.52, 0.58, 0.46, 0.62, 0.50, 0.70, 0.54, 0.64])
                    .fill(StrandPalette.textTertiary.opacity(0.18))
                HomeRidge(heights: [0.38, 0.46, 0.34, 0.42, 0.30, 0.40, 0.32, 0.44, 0.36, 0.48, 0.40])
                    .fill(StrandPalette.surfaceBase.opacity(0.65))
            }
            .frame(height: rangeHeight)
            .mask(fade(enabled: true))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func fade(enabled: Bool) -> LinearGradient {
        LinearGradient(
            stops: [
                .init(color: .black, location: 0),
                .init(color: .black, location: 0.5),
                .init(color: enabled ? .clear : .black, location: 1),
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

/// A jagged skyline. Heights are fractions of the frame, measured up from the bottom.
private struct HomeRidge: Shape {
    let heights: [CGFloat]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard heights.count > 1 else { return path }
        let step = rect.width / CGFloat(heights.count - 1)
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        for (index, height) in heights.enumerated() {
            path.addLine(to: CGPoint(x: rect.minX + step * CGFloat(index),
                                     y: rect.maxY - rect.height * height))
        }
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

#if DEBUG
#Preview("Home · recovery ring") {
    VStack(spacing: 24) {
        HomeRecoveryRing(score: 92, pill: HomeRecoveryBand.green.word, tint: HomeRecoveryBand.green.tint)
        HStack {
            HomeStat(label: "Sleep", value: HomeStat.clockText(minutes: 492))
            HomeStat(label: "Strain", value: "14.2", tint: StrandPalette.effortColor)
            HomeStat(label: "HRV", value: "98")
        }
        HomeStrainGoalRow(currentText: "12.8", goalText: "14.0", fraction: 0.91)
        HomeSleepPerformanceRow(scoreText: "87%", durationText: "8:12 h", trend: [70, 74, 72, 80, 84, 87])
    }
    .padding(24)
    .background(HomeMountainBackdrop(fillsScreen: true))
    .background(StrandPalette.surfaceBase)
    .preferredColorScheme(.dark)
}
#endif
