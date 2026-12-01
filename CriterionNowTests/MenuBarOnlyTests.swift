import XCTest
@testable import Criterion_Now

final class MenuBarOnlyTests: XCTestCase {
    func testTheAppRunsWithoutADockIcon() {
        XCTAssertEqual(Bundle.main.object(forInfoDictionaryKey: "LSUIElement") as? Bool, true)
    }
}
