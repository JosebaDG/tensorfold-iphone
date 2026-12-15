import XCTest
@testable import ContextWindow

final class ContextWindowTests: XCTestCase {
    func testMissingOrUnknownValueStaysAtTheOldFixedSize() {
        XCTAssertEqual(ContextWindow.resolved(0), ContextWindow.defaultTokens)
        XCTAssertEqual(ContextWindow.resolved(2048), 4096)
        XCTAssertEqual(ContextWindow.resolved(-1), 4096)
    }

    func testMenuChoicesRoundTrip() {
        XCTAssertEqual(ContextWindow.choices, [4096, 8192, 12288, 16384])
        XCTAssertEqual(ContextWindow.choices.first, ContextWindow.defaultTokens)
        for choice in ContextWindow.choices {
            XCTAssertEqual(ContextWindow.resolved(choice), choice)
        }
    }
}
