import XCTest
@testable import StrandDesign

final class BrandLookTests: XCTestCase {
    func testMoodFollowsTheHour() {
        XCTAssertEqual([4, 5, 10, 11, 16, 17, 20, 21, 23, 0].map { DayMood.at(hour: $0) },
                       [.night, .morning, .morning, .afternoon, .afternoon,
                        .evening, .evening, .night, .night, .night])
    }

    /// The face names passed to `Font.custom` must match files that ship in the package.
    func testBundledFontFacesExist() {
        for face in ["Regular", "Medium", "SemiBold", "Bold"] {
            XCTAssertNotNil(Bundle.module.url(forResource: "Urbanist-" + face, withExtension: "ttf"), face)
        }
    }

    func testOnlyFullyCoveredLanguagesUseTheBundledFont() {
        XCTAssertTrue(StrandFont.coversLanguage("en"))
        XCTAssertTrue(StrandFont.coversLanguage("pt-PT"))
        XCTAssertFalse(StrandFont.coversLanguage("pl"))
        XCTAssertFalse(StrandFont.coversLanguage("ru"))
        XCTAssertFalse(StrandFont.coversLanguage("zh-Hans"))
    }

    func testAnUnsetAccentAndThemeResolveToSand() {
        XCTAssertEqual(AccentColor.resolve(""), .sand)
        XCTAssertEqual(ThemePreset.matching(accent: .sand, chart: .titanium, backdrop: true, cardOpacity: 100), .sand)
    }
}
