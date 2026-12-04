import XCTest
@testable import SidecarKit

final class HingeRulesTests: XCTestCase {
    func testA90DegreeBendIsALaptopAngle() {
        XCTAssertTrue(HingeRules.isLaptopAngle(90, isPartiallyOpen: true))
    }

    func testExactly50DegreesIsALaptopAngle() {
        XCTAssertTrue(HingeRules.isLaptopAngle(50, isPartiallyOpen: true))
    }

    func testExactly140DegreesIsALaptopAngle() {
        XCTAssertTrue(HingeRules.isLaptopAngle(140, isPartiallyOpen: true))
    }

    func test49DegreesIsNotALaptopAngle() {
        XCTAssertFalse(HingeRules.isLaptopAngle(49, isPartiallyOpen: true))
    }

    func test141DegreesIsNotALaptopAngle() {
        XCTAssertFalse(HingeRules.isLaptopAngle(141, isPartiallyOpen: true))
    }

    /// The angle arrives as a fraction of a degree, so the limits are not whole-number steps.
    func testJustBelow50DegreesIsNotALaptopAngle() {
        XCTAssertFalse(HingeRules.isLaptopAngle(49.999, isPartiallyOpen: true))
    }

    func testJustAbove140DegreesIsNotALaptopAngle() {
        XCTAssertFalse(HingeRules.isLaptopAngle(140.001, isPartiallyOpen: true))
    }

    func testNotPartiallyOpenIsNeverALaptopAngle() {
        XCTAssertFalse(HingeRules.isLaptopAngle(50, isPartiallyOpen: false))
        XCTAssertFalse(HingeRules.isLaptopAngle(90, isPartiallyOpen: false))
        XCTAssertFalse(HingeRules.isLaptopAngle(140, isPartiallyOpen: false))
    }

    func testAMissingAngleIsNotALaptopAngle() {
        XCTAssertFalse(HingeRules.isLaptopAngle(nil, isPartiallyOpen: true))
        XCTAssertFalse(HingeRules.isLaptopAngle(nil, isPartiallyOpen: false))
    }
}
