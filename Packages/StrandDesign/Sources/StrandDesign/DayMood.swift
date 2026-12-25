import SwiftUI

/// The part of the day the page background leans towards.
public enum DayMood: String, CaseIterable, Sendable {
    case morning, afternoon, evening, night

    /// 05–11 morning, 11–17 afternoon, 17–21 evening, otherwise night.
    public static func at(hour: Int) -> DayMood {
        switch hour {
        case 5..<11: return .morning
        case 11..<17: return .afternoon
        case 17..<21: return .evening
        default: return .night
        }
    }

    public static func now(_ date: Date = Date(), calendar: Calendar = .current) -> DayMood {
        at(hour: calendar.component(.hour, from: date))
    }

    private var top: Color {
        switch self {
        case .morning: return Color(light: "#FCEBDC", dark: "#433327")
        case .afternoon: return Color(light: "#F2EBE2", dark: "#2B2521")
        case .evening: return Color(light: "#F8E4D8", dark: "#3F2B22")
        case .night: return Color(light: "#E1E0E9", dark: "#23232E")
        }
    }

    private var middle: Color {
        switch self {
        case .morning: return Color(light: "#FBF3EA", dark: "#241E1A")
        case .afternoon: return Color(light: "#FBF6EF", dark: "#1A1715")
        case .evening: return Color(light: "#FAF2E9", dark: "#231C18")
        case .night: return Color(light: "#F5F0ED", dark: "#1C1A1B")
        }
    }

    /// The page gradient, top to bottom.
    public var gradient: Gradient {
        Gradient(stops: [
            .init(color: top, location: 0),
            .init(color: middle, location: 0.45),
            .init(color: Color(light: "#F4EEE4", dark: "#12100F"), location: 1),
        ])
    }
}

/// The soft page background shared by every screen. `fillsScreen` false keeps it to a header band that
/// fades into the plain canvas.
public struct DayMoodBackdrop: View {
    private let fillsScreen: Bool
    private let bandHeight: CGFloat

    public init(fillsScreen: Bool, bandHeight: CGFloat = 240) {
        self.fillsScreen = fillsScreen
        self.bandHeight = bandHeight
    }

    public var body: some View {
        LinearGradient(gradient: DayMood.now().gradient, startPoint: .top, endPoint: .bottom)
            .mask(LinearGradient(
                stops: [.init(color: .black, location: 0.4),
                        .init(color: fillsScreen ? .black : .clear, location: 1)],
                startPoint: .top, endPoint: .bottom))
            .frame(maxWidth: .infinity)
            .frame(height: fillsScreen ? nil : bandHeight, alignment: .top)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
