import AppLovinSDK
import VelocityAdsSDK
import XCTest

@testable import VelocityAdsMaxAdapter

final class MaxRevenueSourceTests: XCTestCase {

    private final class StubPublisher: NSObject, ALCPublisher {
        func communicatorIdentifier() -> String { "test_publisher" }
    }

    private var reported: [MediationImpressionRevenue] = []
    private var source: MaxRevenueSource!

    override func setUp() {
        super.setUp()
        reported = []
        source = MaxRevenueSource { [weak self] in self?.reported.append($0) }
    }

    override func tearDown() {
        source = nil
        super.tearDown()
    }

    private func message(topic: String, data: [String: Any]) -> ALCMessage {
        ALCMessage(data: data, topic: topic, from: StubPublisher())
    }

    // ========== Identity ==========

    func test_communicatorIdentifier() {
        XCTAssertEqual(source.communicatorIdentifier(), "velocity_ads_max_adapter")
    }

    func test_shared_isASingleInstance() {
        XCTAssertTrue(MaxRevenueSource.shared === MaxRevenueSource.shared)
    }

    // ========== Registration ==========

    func test_register_subscribesToTheTopicOnce() {
        var topics: [String] = []
        var subscribers: [AnyObject] = []
        let subscribe: (ALCSubscriber, String) -> Void = { subscriber, topic in
            subscribers.append(subscriber)
            topics.append(topic)
        }

        source.register(subscribe: subscribe)
        source.register(subscribe: subscribe)

        XCTAssertEqual(topics, ["max_revenue_events"])
        XCTAssertTrue(subscribers.first === source)
    }

    // ========== Receiving ==========

    func test_message_onMatchingTopic_isMappedAndReported() {
        source.didReceive(message(topic: "max_revenue_events", data: ["id": "s1"]))

        XCTAssertEqual(reported.count, 1)
        XCTAssertEqual(reported.first?.serveId, "s1")
        XCTAssertEqual(reported.first?.source, "max")
    }

    func test_message_onAnotherTopic_doesNothing() {
        source.didReceive(message(topic: "other", data: ["id": "s1"]))

        XCTAssertTrue(reported.isEmpty)
    }

    func test_message_withMalformedData_isStillReportedWithoutCrashing() {
        let data: [String: Any] = ["id": 42, "revenue": ["nested": true], "precision": NSNull(), "list": [1, 2]]

        source.didReceive(message(topic: "max_revenue_events", data: data))

        XCTAssertEqual(reported.count, 1)
        XCTAssertEqual(reported.first?.serveId, "42")
        XCTAssertNil(reported.first?.revenueUsd)
        XCTAssertEqual(reported.first?.precision, .unknown)
    }

    func test_entries_skipNonStringKeysWithoutTrapping() {
        let data = NSMutableDictionary()
        data["id"] = "s1"
        data[NSNumber(value: 7)] = "ignored"

        let entries = MaxRevenueSource.entries(from: data)

        XCTAssertEqual(entries.count, 1)
        XCTAssertEqual(entries["id"] as? String, "s1")
    }
}
