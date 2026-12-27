import AppLovinSDK
import VelocityAdsSDK

/// Bridges `VelocityBannerAdDelegate` callbacks to `MAAdViewAdapterDelegate`.
///
/// The Velocity SDK delivers all callbacks on the main thread (the protocol is
/// `@MainActor`), so no additional dispatching is required before forwarding to MAX.
@MainActor
final class VelocityBannerAdapterDelegate: NSObject, VelocityBannerAdDelegate {

    // MARK: - Properties

    private weak var maxDelegate: MAAdViewAdapterDelegate?
    private let adView: VelocityBannerAdView
    private let mediationAdUnitId: String
    private let bridge: MediationBridgeCalls

    // MARK: - Init

    /// - Parameters:
    ///   - mediationAdUnitId: The MAX ad unit this banner was loaded for; blank skips the display report.
    ///   - bridge: SDK calls used by the delegate; injectable for tests.
    init(
        maxDelegate: MAAdViewAdapterDelegate,
        adView: VelocityBannerAdView,
        mediationAdUnitId: String = "",
        bridge: MediationBridgeCalls = DefaultMediationBridgeCalls()
    ) {
        self.maxDelegate = maxDelegate
        self.adView = adView
        self.mediationAdUnitId = mediationAdUnitId
        self.bridge = bridge
    }

    // MARK: - VelocityBannerAdDelegate

    func onAdLoaded(ad: VelocityBannerAd) {
        maxDelegate?.didLoadAd(forAdView: adView)
    }

    func onAdFailedToLoad(ad: VelocityBannerAd, error: VelocityAdsError) {
        maxDelegate?.didFailToLoadAdViewAdWithError(VelocityAdsErrorMapper.map(error))
    }

    func onAdImpression(ad: VelocityBannerAd) {
        // Order pinned by tests; do not reorder.
        if let maxAdUnitId = mediationAdUnitId.nonBlank {
            bridge.reportDisplay(mediationAdUnitId: maxAdUnitId, ad: ad)
        }
        maxDelegate?.didDisplayAdViewAd()
    }

    func onAdClicked(ad: VelocityBannerAd) {
        maxDelegate?.didClickAdViewAd()
    }

    func onAdFailedToShow(ad: VelocityBannerAd, error: VelocityAdsError) {
        maxDelegate?.didFailToDisplayAdViewAdWithError(VelocityAdsErrorMapper.map(error))
    }
}
