import AppLovinSDK
import VelocityAdsSDK

/// Bridges `VelocityInterstitialAdDelegate` callbacks to `MAInterstitialAdapterDelegate`.
///
/// The Velocity SDK delivers all callbacks on the main thread (the protocol is
/// `@MainActor`), so no additional dispatching is required before forwarding to MAX.
@MainActor
final class VelocityInterstitialAdapterDelegate: NSObject, VelocityInterstitialAdDelegate {

    // MARK: - Properties

    /// The current MAX delegate. Updated on show so the correct delegate receives
    /// display-phase callbacks.
    weak var maxDelegate: MAInterstitialAdapterDelegate?

    /// The MAX ad unit this ad was loaded for; blank skips the display report.
    private let mediationAdUnitId: String

    private let bridge: MediationBridgeCalls

    /// Called after `onAdDismissed` so the owning adapter can release the ad reference.
    var onDismissed: (@MainActor () -> Void)?

    // MARK: - Init

    init(mediationAdUnitId: String = "", bridge: MediationBridgeCalls = DefaultMediationBridgeCalls()) {
        self.mediationAdUnitId = mediationAdUnitId
        self.bridge = bridge
        super.init()
    }

    // MARK: - VelocityInterstitialAdDelegate / VelocityFullscreenAdDelegate

    func onAdLoaded(ad: any VelocityFullscreenAd) {
        maxDelegate?.didLoadInterstitialAd()
    }

    func onAdFailedToLoad(ad: any VelocityFullscreenAd, error: VelocityAdsError) {
        maxDelegate?.didFailToLoadInterstitialAdWithError(VelocityAdsErrorMapper.map(error))
    }

    func onAdShown(ad: any VelocityFullscreenAd) {
        // Surface is visible — signal MAX that the ad is displaying. MAX will then
        // fire its own impression beacon; calling didDisplay here (show time) rather
        // than in onAdImpression avoids a potential double-count.
        // Order pinned by tests; do not reorder.
        if let maxAdUnitId = mediationAdUnitId.nonBlank {
            bridge.reportDisplay(mediationAdUnitId: maxAdUnitId, ad: ad)
        }
        maxDelegate?.didDisplayInterstitialAd()
    }

    func onAdImpression(ad: any VelocityFullscreenAd) {
        // Velocity impression confirmed — no additional MAX signal needed here.
    }

    func onAdFailedToShow(ad: any VelocityFullscreenAd, error: VelocityAdsError) {
        maxDelegate?.didFailToDisplayInterstitialAdWithError(VelocityAdsErrorMapper.map(error))
    }

    func onAdClicked(ad: any VelocityFullscreenAd) {
        maxDelegate?.didClickInterstitialAd()
    }

    func onAdDismissed(ad: any VelocityFullscreenAd) {
        maxDelegate?.didHideInterstitialAd()
        onDismissed?()
    }
}
