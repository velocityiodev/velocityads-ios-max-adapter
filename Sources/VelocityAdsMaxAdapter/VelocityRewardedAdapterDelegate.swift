import AppLovinSDK
import VelocityAdsSDK

/// Bridges `VelocityRewardedAdDelegate` callbacks to `MARewardedAdapterDelegate`.
///
/// The Velocity SDK delivers all callbacks on the main thread (the protocol is
/// `@MainActor`), so no additional dispatching is required before forwarding to MAX.
///
/// MAX gets exactly one terminal callback per show: `didFailToDisplay…`, or
/// `didDisplay…` and then `didHide…`. Callbacks the SDK sends after that terminal
/// callback are dropped. See `FullscreenAdStateMachine`.
///
/// Velocity does not supply reward metadata, so the adapter reports
/// `MAReward.defaultAmount` / `MAReward.defaultLabel` — the canonical MAX
/// convention for networks that track reward completion server-side.
@MainActor
final class VelocityRewardedAdapterDelegate: NSObject, VelocityRewardedAdDelegate {

    // MARK: - Properties

    /// The current MAX delegate. Updated on show so the correct delegate receives
    /// display-phase callbacks.
    weak var maxDelegate: MARewardedAdapterDelegate?

    /// Called once, when the SDK first reports the ad dismissed (after any MAX callback for that
    /// dismissal), so the owning adapter can destroy the spent ad. Never called on a failed show:
    /// destroying there would close a surface that is still on screen and suppress its
    /// dismissal. A dismissal that follows a failed show still calls it, without reaching MAX. A
    /// show that fails without opening the ad surface is cleaned up by MAX calling the adapter's
    /// `destroy()`.
    var onFinished: (@MainActor (any VelocityFullscreenAd) -> Void)?

    private var stateMachine = FullscreenAdStateMachine()
    private var isFinished = false

    var state: FullscreenAdState { stateMachine.state }

    /// `true` from the show request until the terminal show callback has been sent.
    var isShowInProgress: Bool { stateMachine.isShowInProgress }

    // MARK: - Show

    /// Marks the show as requested and points display-phase callbacks at the MAX
    /// delegate supplied at show time.
    func attachShowDelegate(_ delegate: MARewardedAdapterDelegate) {
        maxDelegate = delegate
        stateMachine.showRequested()
    }

    // MARK: - VelocityRewardedAdDelegate / VelocityFullscreenAdDelegate

    func onAdLoaded(ad: any VelocityFullscreenAd) {
        guard stateMachine.loaded() else { return }
        maxDelegate?.didLoadRewardedAd()
    }

    func onAdFailedToLoad(ad: any VelocityFullscreenAd, error: VelocityAdsError) {
        guard stateMachine.loadFailed() else { return }
        maxDelegate?.didFailToLoadRewardedAdWithError(VelocityAdsErrorMapper.map(error))
    }

    func onAdShown(ad: any VelocityFullscreenAd) {
        // Surface is visible — signal MAX that the ad is displaying. MAX will then
        // fire its own impression beacon; calling didDisplay here (show time) rather
        // than in onAdImpression avoids a potential double-count.
        guard stateMachine.shown() else { return }
        maxDelegate?.didDisplayRewardedAd()
    }

    func onAdImpression(ad: any VelocityFullscreenAd) {
        // Velocity impression confirmed — no additional MAX signal needed here.
    }

    func onAdFailedToShow(ad: any VelocityFullscreenAd, error: VelocityAdsError) {
        guard stateMachine.failedToShow() else { return }
        maxDelegate?.didFailToDisplayRewardedAdWithError(VelocityAdsErrorMapper.map(error))
    }

    func onAdClicked(ad: any VelocityFullscreenAd) {
        guard stateMachine.allowsEngagement else { return }
        maxDelegate?.didClickRewardedAd()
    }

    /// Fires before `onAdDismissed` per the Velocity callback contract.
    func onUserRewarded(ad: any VelocityFullscreenAd) {
        guard stateMachine.allowsEngagement else { return }
        let reward = MAReward(amount: MAReward.defaultAmount, label: MAReward.defaultLabel)
        maxDelegate?.didRewardUser(with: reward)
    }

    func onAdDismissed(ad: any VelocityFullscreenAd) {
        switch stateMachine.dismissed() {
        case .hidden:
            maxDelegate?.didHideRewardedAd()
        case .displayFailed:
            maxDelegate?.didFailToDisplayRewardedAdWithError(VelocityAdsErrorMapper.closedBeforeDisplayed())
        case .ignored:
            // A terminal callback was already sent (a failed show): MAX gets nothing more, but
            // the ad is still released.
            break
        }
        guard !isFinished else { return }
        isFinished = true
        onFinished?(ad)
    }
}
