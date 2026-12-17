import AppLovinSDK
import VelocityAdsSDK

// MARK: - MARewardedAdapter

extension VelocityAdsMaxAdapter: MARewardedAdapter {

    public func loadRewardedAd(
        for parameters: MAAdapterResponseParameters,
        andNotify delegate: MARewardedAdapterDelegate
    ) {
        runOnMainNow { [weak self] in
            guard let self, !self.isDestroyed else {
                delegate.didFailToLoadRewardedAdWithError(MAAdapterError.invalidLoadState)
                return
            }

            let adUnitId = parameters.thirdPartyAdPlacementIdentifier
            guard !adUnitId.isEmpty else {
                delegate.didFailToLoadRewardedAdWithError(MAAdapterError.invalidConfiguration)
                return
            }

            self.ensureInitialized(with: parameters) { [weak self] initialized in
                guard let self, !self.isDestroyed else {
                    delegate.didFailToLoadRewardedAdWithError(MAAdapterError.invalidLoadState)
                    return
                }
                guard initialized else {
                    delegate.didFailToLoadRewardedAdWithError(MAAdapterError.notInitialized)
                    return
                }

                self.rewardedAd?.destroy()
                self.rewardedAd = nil

                let adDelegate = VelocityRewardedAdapterDelegate()
                adDelegate.maxDelegate = delegate
                adDelegate.onFinished = { [weak self] finishedAd in
                    // The show attempt is over (failed to show, or dismissed): the ad
                    // is spent. The delegate is already terminal, so anything the SDK
                    // still delivers for this ad never reaches MAX.
                    guard let self else {
                        finishedAd.destroy()
                        return
                    }
                    self.rewardedAdDidFinish(finishedAd)
                }

                let request = VelocityRewardedAdRequest.Builder(adUnitId: adUnitId).build()
                let ad = VelocityRewardedAd(request)

                self.rewardedAd = ad
                self.rewardedAdDelegate = adDelegate

                ad.load(delegate: adDelegate)
            }
        }
    }

    public func showRewardedAd(
        for parameters: MAAdapterResponseParameters,
        andNotify delegate: MARewardedAdapterDelegate
    ) {
        runOnMainNow { [weak self] in
            guard let self, !self.isDestroyed else {
                delegate.didFailToDisplayRewardedAdWithError(MAAdapterError.invalidLoadState)
                return
            }
            guard let ad = self.rewardedAd, ad.isReady else {
                delegate.didFailToDisplayRewardedAdWithError(MAAdapterError.adNotReady)
                return
            }

            // Refresh the delegate pointer so display-phase events reach the correct
            // MARewardedAdapterDelegate instance, then show.
            //
            // parameters.presentingViewController is deliberately not forwarded —
            // the SDK's own topmost-VC resolution handles presentation instead.
            self.rewardedAdDelegate?.attachShowDelegate(delegate)
            ad.show()
        }
    }

    /// Destroys a spent rewarded ad once, and drops the adapter's references
    /// only when they still point at that ad, so a newer load is never touched.
    func rewardedAdDidFinish(_ finishedAd: any VelocityFullscreenAd) {
        finishedAd.destroy()
        guard rewardedAd === finishedAd else { return }
        rewardedAd = nil
        rewardedAdDelegate = nil
    }
}
