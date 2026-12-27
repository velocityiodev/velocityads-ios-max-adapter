import AppLovinSDK
import VelocityAdsSDK
import XCTest

@testable import VelocityAdsMaxAdapter

@MainActor
final class VelocityInterstitialAdapterDelegateTests: XCTestCase {

    private func makeDelegate(
        bridge: MediationBridgeCalls,
        maxAdUnitId: String = "max-unit",
        max: RecordingInterstitialMaxDelegate
    ) -> VelocityInterstitialAdapterDelegate {
        let delegate = VelocityInterstitialAdapterDelegate(mediationAdUnitId: maxAdUnitId, bridge: bridge)
        delegate.maxDelegate = max
        return delegate
    }

    // ========== MAX callbacks, display report ==========

    func test_loadedAndDisplayed_useThePlainMaxCallbacks() {
        let max = RecordingInterstitialMaxDelegate()
        let delegate = makeDelegate(bridge: RecordingMediationBridge(), max: max)

        delegate.onAdLoaded(ad: FakeFullscreenAd())
        delegate.onAdShown(ad: FakeFullscreenAd())

        XCTAssertEqual(max.log.calls, ["load", "display"])
    }

    func test_displayIsReportedToTheBridgeBeforeMaxDisplayedCallback() {
        let bridge = RecordingMediationBridge()
        let max = RecordingInterstitialMaxDelegate()
        max.log.shared = { bridge.events.append($0) }
        let delegate = makeDelegate(bridge: bridge, max: max)

        delegate.onAdShown(ad: FakeFullscreenAd())

        XCTAssertEqual(bridge.events, ["reportDisplay:max-unit", "display"])
    }

    func test_blankMaxAdUnit_skipsTheDisplayReportButStillCallsMax() {
        for unit in ["", "  "] {
            let bridge = RecordingMediationBridge()
            let max = RecordingInterstitialMaxDelegate()
            let delegate = makeDelegate(bridge: bridge, maxAdUnitId: unit, max: max)

            delegate.onAdShown(ad: FakeFullscreenAd())

            XCTAssertTrue(bridge.events.isEmpty, "unit=\(unit)")
            XCTAssertEqual(max.log.calls, ["display"], "unit=\(unit)")
        }
    }

    func test_maxCallbacksStillFire_whenTheRealBridgeHasNothingForTheAd() {
        let max = RecordingInterstitialMaxDelegate()
        let delegate = makeDelegate(bridge: DefaultMediationBridgeCalls(), max: max)

        delegate.onAdLoaded(ad: FakeFullscreenAd())
        delegate.onAdShown(ad: FakeFullscreenAd())

        XCTAssertEqual(max.log.calls, ["load", "display"])
    }
}
