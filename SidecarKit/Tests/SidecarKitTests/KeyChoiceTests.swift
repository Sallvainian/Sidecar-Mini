import XCTest
@testable import SidecarKit

/// Which of the synced keys the phone tries for a Mac it found on the network.
final class KeyChoiceTests: XCTestCase {
    private let a = HostKey(hostID: "A", hostName: "Mac A", secret: Trust.makeSecret())
    private let b = HostKey(hostID: "B", hostName: "Mac B", secret: Trust.makeSecret())

    func testAKnownIDPicksOnlyItsKey() {
        XCTAssertEqual(Trust.candidateKeys(forHostID: "B", in: [a, b]), [b])
    }

    func testAKnownIDWithNoKeyGivesNothingToTry() {
        XCTAssertEqual(Trust.candidateKeys(forHostID: "C", in: [a, b]), [])
    }

    /// The case seen on a real iPhone: the Mac's list entry arrived without its ID.
    func testAMissingIDTriesEveryKeyInOrder() {
        XCTAssertEqual(Trust.candidateKeys(forHostID: nil, in: [a, b]), [a, b])
    }

    func testAMissingIDWithOneKeyTriesThatKey() {
        XCTAssertEqual(Trust.candidateKeys(forHostID: nil, in: [a]), [a])
    }

    func testNoKeysGiveNothingToTry() {
        XCTAssertEqual(Trust.candidateKeys(forHostID: nil, in: []), [])
        XCTAssertEqual(Trust.candidateKeys(forHostID: "A", in: []), [])
    }
}
