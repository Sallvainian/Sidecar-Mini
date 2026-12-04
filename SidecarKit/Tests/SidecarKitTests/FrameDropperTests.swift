import XCTest
@testable import SidecarKit

final class FrameDropperTests: XCTestCase {
    /// Stands in for an encoder: the dropper only needs to tell one from another.
    private final class Encoder {}

    private let encoder = Encoder()
    private var id: ObjectIdentifier { ObjectIdentifier(encoder) }
    private let overLimit = FrameDropper.backlogLimit + 1

    private func activeDropper() -> FrameDropper {
        var dropper = FrameDropper()
        dropper.activate(id)
        return dropper
    }

    func testBacklogLimitIs1500000Bytes() {
        XCTAssertEqual(FrameDropper.backlogLimit, 1_500_000)
    }

    func testFramesAreSentWhileTheBacklogIsSmall() {
        var dropper = activeDropper()
        XCTAssertEqual(dropper.decide(from: id, isKeyframe: false, pendingBytes: 0), .send)
        XCTAssertEqual(dropper.decide(from: id, isKeyframe: true, pendingBytes: 0), .send)
    }

    func testABacklogExactlyAtTheLimitStillSends() {
        var dropper = activeDropper()
        XCTAssertEqual(dropper.decide(from: id, isKeyframe: false, pendingBytes: FrameDropper.backlogLimit), .send)
    }

    func testOverTheLimitANonKeyframeIsDroppedAndOneKeyframeRequested() {
        var dropper = activeDropper()
        XCTAssertEqual(dropper.decide(from: id, isKeyframe: false, pendingBytes: overLimit), .drop(requestKeyframe: true))
    }

    func testLaterNonKeyframesAreDroppedWithoutAnotherRequest() {
        var dropper = activeDropper()
        _ = dropper.decide(from: id, isKeyframe: false, pendingBytes: overLimit)
        // Still dropped once the backlog has drained: they can't be decoded without the frame before.
        XCTAssertEqual(dropper.decide(from: id, isKeyframe: false, pendingBytes: overLimit), .drop(requestKeyframe: false))
        XCTAssertEqual(dropper.decide(from: id, isKeyframe: false, pendingBytes: 0), .drop(requestKeyframe: false))
    }

    func testAKeyframeIsSentAndEndsDropping() {
        var dropper = activeDropper()
        _ = dropper.decide(from: id, isKeyframe: false, pendingBytes: overLimit)
        XCTAssertEqual(dropper.decide(from: id, isKeyframe: true, pendingBytes: 0), .send)
        XCTAssertEqual(dropper.decide(from: id, isKeyframe: false, pendingBytes: 0), .send)
    }

    func testAKeyframeIsSentEvenOverTheLimit() {
        var dropper = activeDropper()
        XCTAssertEqual(dropper.decide(from: id, isKeyframe: true, pendingBytes: overLimit), .send)
    }

    func testDroppingStartsAgainWithANewRequestAfterAKeyframe() {
        var dropper = activeDropper()
        _ = dropper.decide(from: id, isKeyframe: false, pendingBytes: overLimit)
        _ = dropper.decide(from: id, isKeyframe: true, pendingBytes: overLimit)
        XCTAssertEqual(dropper.decide(from: id, isKeyframe: false, pendingBytes: overLimit), .drop(requestKeyframe: true))
    }

    func testFramesFromAReplacedEncoderAreNeverSent() {
        var dropper = activeDropper()
        let replacement = Encoder()
        dropper.activate(ObjectIdentifier(replacement))
        XCTAssertEqual(dropper.decide(from: id, isKeyframe: true, pendingBytes: 0), .ignore)
        XCTAssertEqual(dropper.decide(from: id, isKeyframe: false, pendingBytes: 0), .ignore)
        XCTAssertFalse(dropper.isActive(id))
        XCTAssertTrue(dropper.isActive(ObjectIdentifier(replacement)))
    }

    func testNothingIsSentBeforeAnEncoderIsActive() {
        var dropper = FrameDropper()
        XCTAssertEqual(dropper.decide(from: id, isKeyframe: true, pendingBytes: 0), .ignore)
    }

    /// A keyframe from the old encoder must not end the dropping that the new one is in.
    func testAReplacedEncodersKeyframeDoesNotEndDropping() {
        var dropper = activeDropper()
        let old = Encoder()
        _ = dropper.decide(from: id, isKeyframe: false, pendingBytes: overLimit)
        _ = dropper.decide(from: ObjectIdentifier(old), isKeyframe: true, pendingBytes: 0)
        XCTAssertEqual(dropper.decide(from: id, isKeyframe: false, pendingBytes: 0), .drop(requestKeyframe: false))
    }

    func testANewEncoderStartsOutNotDropping() {
        var dropper = activeDropper()
        _ = dropper.decide(from: id, isKeyframe: false, pendingBytes: overLimit)
        let replacement = Encoder()
        dropper.activate(ObjectIdentifier(replacement))
        XCTAssertEqual(dropper.decide(from: ObjectIdentifier(replacement), isKeyframe: false, pendingBytes: 0), .send)
    }
}
