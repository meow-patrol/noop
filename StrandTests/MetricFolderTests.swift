import XCTest
@testable import Strand

final class MetricFolderTests: XCTestCase {
    /// A metric whose category has no folder would be unreachable from Explore's root.
    func testEveryMetricIsInExactlyOneFolder() {
        let foldered = MetricCatalog.categories.flatMap { MetricCatalog.inCategory($0) }
        XCTAssertEqual(foldered.count, MetricCatalog.all.count)
        XCTAssertEqual(Set(foldered.map(\.id)), Set(MetricCatalog.all.map(\.id)))
    }

    func testEveryFolderHoldsAtLeastOneMetric() {
        for category in MetricCatalog.categories {
            XCTAssertFalse(MetricCatalog.inCategory(category).isEmpty, category)
        }
    }

    func testSearchMatchesTitleIgnoringCase() throws {
        let title = try XCTUnwrap(MetricCatalog.metric(key: "hrv", source: "my-whoop")).title
        XCTAssertTrue(MetricCatalog.search(title.uppercased()).contains { $0.key == "hrv" })
    }

    func testSearchByFolderNameReturnsThatFolder() {
        let found = Set(MetricCatalog.search(MetricCatalog.folderDisplayName("Rest")).map(\.id))
        XCTAssertTrue(found.isSuperset(of: MetricCatalog.inCategory("Rest").map(\.id)))
    }

    func testSearchWithNoMatchIsEmpty() {
        XCTAssertTrue(MetricCatalog.search("zzzzqq").isEmpty)
    }
}
