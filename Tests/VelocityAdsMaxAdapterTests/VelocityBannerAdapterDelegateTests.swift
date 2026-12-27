import AppLovinSDK
import VelocityAdsSDK
import XCTest

@testable import VelocityAdsMaxAdapter

@MainActor
final class VelocityBannerAdapterDelegateTests: XCTestCase {

    private func makeDelegate(
        bridge: MediationBridgeCalls,
        maxAdUnitId: String = "max-unit",
        max: RecordingAdViewMaxDelegate
    ) -> VelocityBannerAdapterDelegate {
        VelocityBannerAdapterDelegate(
            maxDelegate: max,
            adView: VelocityBannerAdView(),
            mediationAdUnitId: maxAdUnitId,
            bridge: bridge
        )
    }

    private func makeAd() -> VelocityBannerAd {
        VelocityBannerAd(VelocityBannerAdRequest.Builder(adUnitId: "placement", adSize: .banner).build())
    }

    // ========== MAX callbacks, display report ==========

    func test_loadedAndDisplayed_useThePlainMaxCallbacks() {
        let max = RecordingAdViewMaxDelegate()
        let delegate = makeDelegate(bridge: RecordingMediationBridge(), max: max)

        delegate.onAdLoaded(ad: makeAd())
        delegate.onAdImpression(ad: makeAd())

        XCTAssertEqual(max.log.calls, ["load", "display"])
    }

    func test_displayIsReportedToTheBridgeBeforeMaxDisplayedCallback() {
        let bridge = RecordingMediationBridge()
        let max = RecordingAdViewMaxDelegate()
        max.log.shared = { bridge.events.append($0) }
        let delegate = makeDelegate(bridge: bridge, max: max)

        delegate.onAdImpression(ad: makeAd())

        XCTAssertEqual(bridge.events, ["reportDisplay:max-unit", "display"])
    }

    func test_blankMaxAdUnit_skipsTheDisplayReportButStillCallsMax() {
        for unit in ["", "  "] {
            let bridge = RecordingMediationBridge()
            let max = RecordingAdViewMaxDelegate()
            let delegate = makeDelegate(bridge: bridge, maxAdUnitId: unit, max: max)

            delegate.onAdImpression(ad: makeAd())

            XCTAssertTrue(bridge.events.isEmpty, "unit=\(unit)")
            XCTAssertEqual(max.log.calls, ["display"], "unit=\(unit)")
        }
    }

    func test_maxCallbacksStillFire_whenTheRealBridgeHasNothingForTheAd() {
        let max = RecordingAdViewMaxDelegate()
        let delegate = makeDelegate(bridge: DefaultMediationBridgeCalls(), max: max)

        delegate.onAdLoaded(ad: makeAd())
        delegate.onAdImpression(ad: makeAd())

        XCTAssertEqual(max.log.calls, ["load", "display"])
    }
}
