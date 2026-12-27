import VelocityAdsSDK
import XCTest

@testable import VelocityAdsMaxAdapter

final class MaxRevenueMapperTests: XCTestCase {

    private func fullData() -> [String: Any] {
        [
            "id": "serve-1",
            "max_ad_unit_id": "unit-1",
            "third_party_ad_placement_id": "placement-1",
            "ad_format": "INTER",
            "country_code": "US",
            "creative_id": "creative-1",
            "network_name": "Velocity",
            "revenue": 0.0123,
            "precision": "exact",
            "extra": "value",
            "count": 3,
            "flag": true
        ]
    }

    // ========== Field mapping ==========

    func test_fullData_mapsEveryField() {
        let event = MaxRevenueMapper.map(fullData())

        XCTAssertEqual(event.source, "max")
        XCTAssertEqual(event.serveId, "serve-1")
        XCTAssertEqual(event.adUnitId, "unit-1")
        XCTAssertEqual(event.placement, "placement-1")
        XCTAssertEqual(event.format, "INTER")
        XCTAssertEqual(event.country, "US")
        XCTAssertEqual(event.creativeId, "creative-1")
        XCTAssertEqual(event.network, "Velocity")
        XCTAssertEqual(event.revenueUsd, 0.0123)
        XCTAssertEqual(event.precision, .exact)
        XCTAssertEqual(event.rawPrecision, "exact")
        XCTAssertEqual(event.raw, ["third_party_ad_placement_id": "placement-1"])
    }

    func test_emptyData_mapsToNilsAndUnknownPrecision() {
        let event = MaxRevenueMapper.map([:])

        XCTAssertEqual(event.source, "max")
        XCTAssertNil(event.serveId)
        XCTAssertNil(event.revenueUsd)
        XCTAssertNil(event.network)
        XCTAssertEqual(event.precision, .unknown)
        XCTAssertNil(event.rawPrecision)
        XCTAssertTrue(event.raw.isEmpty)
    }

    func test_topic_isMaxRevenueEvents() {
        XCTAssertEqual(MaxRevenueMapper.topic, "max_revenue_events")
    }

    // ========== Network ==========

    func test_customNetworkName_winsOverNetworkName() {
        var data = fullData()
        data["custom_sdk_network_name"] = "Custom"
        XCTAssertEqual(MaxRevenueMapper.map(data).network, "Custom")
    }

    func test_blankCustomNetworkName_fallsBackToNetworkName() {
        var data = fullData()
        data["custom_sdk_network_name"] = " "
        XCTAssertEqual(MaxRevenueMapper.map(data).network, "Velocity")
    }

    // ========== Revenue ==========

    func test_revenue_parsing() {
        XCTAssertEqual(MaxRevenueMapper.map(["revenue": "0.0123"]).revenueUsd, 0.0123)
        XCTAssertEqual(MaxRevenueMapper.map(["revenue": 0.5]).revenueUsd, 0.5)
        XCTAssertEqual(MaxRevenueMapper.map(["revenue": 0.0]).revenueUsd, 0.0)
        XCTAssertNil(MaxRevenueMapper.map(["revenue": -1.0]).revenueUsd)
        XCTAssertNil(MaxRevenueMapper.map(["revenue": Double.nan]).revenueUsd)
        XCTAssertNil(MaxRevenueMapper.map(["revenue": Double.infinity]).revenueUsd)
        XCTAssertNil(MaxRevenueMapper.map(["revenue": "abc"]).revenueUsd)
        XCTAssertNil(MaxRevenueMapper.map(["revenue": ["nested": 1]]).revenueUsd)
        XCTAssertNil(MaxRevenueMapper.map([:]).revenueUsd)
    }

    // ========== Precision ==========

    func test_precision_mapping() {
        func of(_ value: String) -> MediationImpressionRevenue {
            MaxRevenueMapper.map(["precision": value])
        }
        XCTAssertEqual(of("exact").precision, .exact)
        XCTAssertEqual(of("publisher_defined").precision, .publisherDefined)
        XCTAssertEqual(of("estimated").precision, .estimated)

        let blank = of("")
        XCTAssertEqual(blank.precision, .unknown)
        XCTAssertNil(blank.rawPrecision)

        let weird = of("weird")
        XCTAssertEqual(weird.precision, .unknown)
        XCTAssertEqual(weird.rawPrecision, "weird")
    }

    func test_revenuePrecision_isTheFallbackKey() {
        let event = MaxRevenueMapper.map(["revenue_precision": "estimated"])
        XCTAssertEqual(event.precision, .estimated)
        XCTAssertEqual(event.rawPrecision, "estimated")
    }

    func test_precisionKey_winsOverRevenuePrecision() {
        let event = MaxRevenueMapper.map(["precision": "exact", "revenue_precision": "estimated"])
        XCTAssertEqual(event.precision, .exact)
        XCTAssertEqual(event.rawPrecision, "exact")
    }

    // ========== Raw ==========

    func test_raw_keepsOnlyTheAllowListedKeysAsStrings() {
        let data: [String: Any] = [
            "network_placement": "np-1",
            "third_party_ad_placement_id": "tp-1",
            "revenue_event": "impression",
            "dsp_name": "dsp"
        ]
        let raw = MaxRevenueMapper.map(data).raw

        XCTAssertEqual(raw, [
            "network_placement": "np-1",
            "revenue_event": "impression",
            "dsp_name": "dsp",
            "third_party_ad_placement_id": "tp-1"
        ])
    }

    func test_raw_dropsUnknownIdLikeAndAdViewKeys() {
        let data: [String: Any] = [
            "network_placement": "np-1",
            "user_id": "u-1",
            "idfa": "00000000-0000-0000-0000-000000000000",
            "gaid": "g-1",
            "ad_view": "view",
            "video_view": "v",
            "some_future_key": "x",
            "count": 3,
            "flag": true
        ]

        XCTAssertEqual(MaxRevenueMapper.map(data).raw, ["network_placement": "np-1"])
    }

    func test_raw_isEmptyWhenNoAllowListedKeyIsPresent() {
        XCTAssertEqual(MaxRevenueMapper.map(["user_id": "u-1"]).raw, [:])
        XCTAssertEqual(MaxRevenueMapper.map([:]).raw, [:])
    }

    func test_raw_skipsNonScalarAllowListedValuesAndTruncatesTo256Chars() {
        let data: [String: Any] = ["network_placement": ["x"], "dsp_name": String(repeating: "x", count: 1000)]

        let raw = MaxRevenueMapper.map(data).raw

        XCTAssertNil(raw["network_placement"])
        XCTAssertEqual(raw["dsp_name"]?.utf16.count, 256)
    }

    // MARK: - Truncation

    private func dspName(_ value: String) -> String? {
        MaxRevenueMapper.map(["dsp_name": value]).raw["dsp_name"]
    }

    func test_raw_asciiOf257IsCutTo256UTF16Units() {
        XCTAssertEqual(dspName(String(repeating: "a", count: 257))?.utf16.count, 256)
    }

    func test_raw_neverSplitsASurrogatePair() {
        let value = String(repeating: "a", count: 255) + "\u{1F600}"

        let kept = dspName(value)

        XCTAssertEqual(kept?.utf16.count, 255)
        XCTAssertEqual(kept, String(repeating: "a", count: 255))
    }

    func test_raw_boundsCombiningMarkHeavyClustersByUTF16Units() {
        let heavy = String(repeating: "e\u{0301}\u{0302}", count: 256)

        let kept = dspName(heavy)

        XCTAssertLessThanOrEqual(kept?.utf16.count ?? Int.max, 256)
        XCTAssertGreaterThan(kept?.utf16.count ?? 0, 0)
    }
}
