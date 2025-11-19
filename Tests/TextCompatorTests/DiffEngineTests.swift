import XCTest
@testable import TextCompator

final class DiffEngineTests: XCTestCase {

    func testCharacterComparison() {
        let text1 = "Hello World"
        let text2 = "Hello World!"

        let result = DiffEngine.compare(text1, text2, mode: .character)

        XCTAssertEqual(result.addedCount, 1)
        XCTAssertEqual(result.removedCount, 0)
        XCTAssertGreaterThan(result.similarityPercent, 90.0)
    }

    func testWordComparison() {
        let text1 = "This is a test"
        let text2 = "This is a demo"

        let result = DiffEngine.compare(text1, text2, mode: .word)

        XCTAssertEqual(result.addedCount, 1)
        XCTAssertEqual(result.removedCount, 1)
    }

    func testLineComparison() {
        let text1 = "Line 1\nLine 2\nLine 3"
        let text2 = "Line 1\nLine 2 Modified\nLine 3"

        let result = DiffEngine.compare(text1, text2, mode: .line)

        XCTAssertEqual(result.addedCount, 1)
        XCTAssertEqual(result.removedCount, 1)
    }

    func testIdenticalTexts() {
        let text = "Same text"

        let result = DiffEngine.compare(text, text, mode: .character)

        XCTAssertEqual(result.addedCount, 0)
        XCTAssertEqual(result.removedCount, 0)
        XCTAssertEqual(result.similarityPercent, 100.0)
    }

    func testCompletelyDifferent() {
        let text1 = "ABC"
        let text2 = "XYZ"

        let result = DiffEngine.compare(text1, text2, mode: .character)

        XCTAssertLessThan(result.similarityPercent, 10.0)
    }

    func testSimilarityPercent() {
        let similarity = DiffEngine.similarityPercent("kitten", "sitting")

        // Levenshtein distance between "kitten" and "sitting" is 3
        // Max length is 7, so similarity = (1 - 3/7) * 100 ≈ 57.14%
        XCTAssert(similarity > 50.0 && similarity < 60.0)
    }
}
