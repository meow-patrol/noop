import SwiftUI
#if canImport(CoreText)
import CoreText
#endif
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

// MARK: - Strand Typography (§9.2)
//
// Urbanist, bundled with the package, carries titles, body text and the large numbers. It has no tabular
// digits and no Polish, Cyrillic or Chinese glyphs, so aligned small numbers and those languages use
// SF Rounded, as do widgets and the watch, which cannot rely on a font registered at run time.
// Every named style keeps Dynamic Type scaling. SF Mono stays reserved for logs.

public enum StrandFont {

    // MARK: Family

    private static func roundedSystem(_ size: CGFloat, weight: Font.Weight) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    /// Languages Urbanist can spell completely. Anything else would mix two faces inside one word.
    static func coversLanguage(_ code: String) -> Bool {
        ["en", "de", "es", "fr", "it", "pt"].contains(String(code.prefix(2)).lowercased())
    }

    /// Registers the bundled faces once, on first use. False means every style falls back to SF Rounded.
    private static let usesUrbanist: Bool = {
        #if canImport(CoreText) && !os(watchOS)
        guard Bundle.main.bundleURL.pathExtension != "appex",
              coversLanguage(Bundle.main.preferredLocalizations.first ?? "en") else { return false }
        return ["Regular", "Medium", "SemiBold", "Bold"].allSatisfy { face in
            guard let url = Bundle.module.url(forResource: "Urbanist-" + face, withExtension: "ttf") else {
                return false
            }
            return CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
        #else
        return false
        #endif
    }()

    private static func face(_ weight: Font.Weight) -> String {
        switch weight {
        case .medium: return "Urbanist-Medium"
        case .semibold: return "Urbanist-SemiBold"
        case .bold, .heavy, .black: return "Urbanist-Bold"
        default: return "Urbanist-Regular"
        }
    }

    /// A large number or label at a fixed size.
    private static func brand(_ size: CGFloat, weight: Font.Weight) -> Font {
        usesUrbanist ? .custom(face(weight), fixedSize: size)
                     : roundedSystem(size, weight: weight).monospacedDigit()
    }

    /// A text style that scales with Dynamic Type from `size`.
    private static func brand(_ size: CGFloat, _ style: Font.TextStyle, weight: Font.Weight) -> Font {
        #if os(macOS)
        let shown = size * 0.76   // macOS text styles run about a quarter smaller than the iOS ones
        #else
        let shown = size
        #endif
        return usesUrbanist ? .custom(face(weight), size: shown, relativeTo: style)
                            : .system(style, design: .rounded, weight: weight)
    }

    // MARK: Scale (§9.2)

    /// Display 64–80 / Bold — the gauge score number, set with tight tracking (≈ -0.04em).
    public static func display(_ size: CGFloat = 72) -> Font {
        brand(size, weight: .bold)
    }

    /// The tight tracking for big display numbers (≈ -0.04em). Apply alongside
    /// `display(_:)` at the use site, e.g. `.tracking(StrandFont.displayTracking(72))`.
    public static func displayTracking(_ size: CGFloat = 72) -> CGFloat {
        -size * 0.04
    }

    /// The house numeral at an arbitrary size and weight. Use anywhere a score or number is shown.
    public static func rounded(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        brand(size, weight: weight)
    }

    /// Title1 28 / Bold. Scales with Dynamic Type.
    public static let title1 = brand(28, .title, weight: .bold)

    /// Title2 22 / Semibold. Scales with Dynamic Type.
    public static let title2 = brand(22, .title2, weight: .semibold)

    /// Headline 17 / Bold. Scales with Dynamic Type.
    public static let headline = brand(17, .headline, weight: .bold)

    /// Body 17 / Medium. Scales with Dynamic Type.
    public static let body = brand(17, .body, weight: .medium)

    /// Subhead 15 / Medium. Scales with Dynamic Type.
    public static let subhead = brand(15, .subheadline, weight: .medium)

    /// Caption 13 / Medium. Scales with Dynamic Type.
    public static let caption = brand(13, .caption, weight: .medium)

    /// Footnote 13 / Medium. Scales with Dynamic Type.
    public static let footnote = brand(13, .footnote, weight: .medium)

    /// Overline 11 / Bold, +1.4 tracking (apply `.tracking(1.4)` at use site;
    /// `overlineText(_:)` does it for you). Sparing ALL-CAPS labels. Scales with Dynamic Type.
    ///
    /// Also the face for compact status copy in constrained chrome (the Today header's sync capsule),
    /// used there WITHOUT the tracking — that is sentence case, not an overline, and the letter-spacing
    /// is what makes an overline read as one.
    public static let overline = Font.system(.caption2, design: .rounded, weight: .semibold)

    /// `overline` at a custom point size — same Helvetica face, weight and Dynamic-Type scaling
    /// (relativeTo `.caption2`), just smaller. Passing 11 returns exactly `.overline`. Lets a caller
    /// shrink an ALL-CAPS label to fit a small container without losing accessibility text-scaling.
    public static func overlineScaled(_ size: CGFloat) -> Font {
        #if canImport(UIKit)
        let base = UIFont.systemFont(ofSize: size, weight: .semibold)
        let descriptor = base.fontDescriptor.withDesign(.rounded) ?? base.fontDescriptor
        let rounded = UIFont(descriptor: descriptor, size: size)
        return Font(UIFontMetrics(forTextStyle: .caption2).scaledFont(for: rounded))
        #elseif canImport(AppKit)
        let base = NSFont.systemFont(ofSize: size, weight: .semibold)
        guard let descriptor = base.fontDescriptor.withDesign(.rounded),
              let rounded = NSFont(descriptor: descriptor, size: size) else {
            return Font(base)
        }
        return Font(rounded)
        #else
        return roundedSystem(size, weight: .semibold)
        #endif
    }

    /// Mono 13 (SF Mono) — raw / log views. Tabular by nature.
    public static let mono = Font.system(size: 13, weight: .regular, design: .monospaced)

    // MARK: Numeric variants (tabular digits)

    /// The tile numeral at an arbitrary size and weight. Below 20 points it uses tabular digits, so
    /// small live values stay aligned.
    public static func number(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        size >= 20 ? brand(size, weight: weight) : roundedSystem(size, weight: weight).monospacedDigit()
    }

    /// Helvetica-Neue body number — for inline live values that should align. Scales with Dynamic
    /// Type alongside its sibling `body`/`caption` labels so a value and its label stay matched.
    public static let bodyNumber = Font.system(.body, design: .rounded, weight: .medium).monospacedDigit()

    /// Helvetica-Neue caption number — for small live values (sparklines, chips). Scales with Dynamic Type.
    public static let captionNumber = Font.system(.caption, design: .rounded, weight: .medium).monospacedDigit()

    /// Mono at an arbitrary size.
    public static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    /// The recommended tracking for overline text (wide ALL-CAPS labels, ≈ 0.13em).
    public static let overlineTracking: CGFloat = 0.45
}

// MARK: - Text helpers

public extension Text {
    /// Style as an overline label: ALL-CAPS, bold, +1.4 tracking, tertiary text.
    func strandOverline() -> some View {
        self.font(StrandFont.overline)
            .tracking(StrandFont.overlineTracking)
            .textCase(.uppercase)
            .foregroundStyle(StrandPalette.textSecondary)
    }
}

public extension View {
    /// Convenience: an overline-styled label string.
    static func strandOverline(_ string: String) -> some View {
        Text(string).strandOverline()
    }
}

#if DEBUG
#Preview("Typography") {
    ScrollView {
        VStack(alignment: .leading, spacing: 18) {
            Text("88").font(StrandFont.display(72)).tracking(StrandFont.displayTracking(72)).foregroundStyle(StrandPalette.textPrimary)
            Text("Title 1 / Bold 28").font(StrandFont.title1).foregroundStyle(StrandPalette.textPrimary)
            Text("Title 2 / Semibold 22").font(StrandFont.title2).foregroundStyle(StrandPalette.textPrimary)
            Text("Headline / Semibold 17").font(StrandFont.headline).foregroundStyle(StrandPalette.textPrimary)
            Text("Body / Regular 15 — the thread of you, read in full.")
                .font(StrandFont.body).foregroundStyle(StrandPalette.textPrimary)
            Text("Subhead 13").font(StrandFont.subhead).foregroundStyle(StrandPalette.textSecondary)
            Text("Caption 12").font(StrandFont.caption).foregroundStyle(StrandPalette.textSecondary)
            Text("Footnote 11").font(StrandFont.footnote).foregroundStyle(StrandPalette.textTertiary)
            Text("Overline").strandOverline()
            Text("0xAA 41 00 1c crc32=f3a1  mono 13").font(StrandFont.mono).foregroundStyle(StrandPalette.textSecondary)
            HStack(spacing: 4) {
                Text("HRV").font(StrandFont.caption).foregroundStyle(StrandPalette.textSecondary)
                Text("62").font(StrandFont.bodyNumber).foregroundStyle(StrandPalette.textPrimary)
                Text("ms").font(StrandFont.caption).foregroundStyle(StrandPalette.textTertiary)
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    .frame(width: 520, height: 620)
    .background(StrandPalette.surfaceBase)
    .preferredColorScheme(.dark)
}
#endif
