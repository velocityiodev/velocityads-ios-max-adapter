import AppLovinSDK
import VelocityAdsSDK
import XCTest

@testable import VelocityAdsMaxAdapter

// MARK: - Test doubles

/// Stands in for a Velocity fullscreen ad and counts `destroy()` calls.
private final class StubFullscreenAd: VelocityFullscreenAd {
    var isReady = true
    private(set) var destroyCount = 0

    func destroy() { destroyCount += 1 }
}

/// Records every MAX interstitial callback in order.
private final class RecordingInterstitialDelegate: NSObject, MAInterstitialAdapterDelegate {
    private(set) var events: [String] = []
    private(set) var displayFailedErrors: [MAAdapterError] = []

    func didLoadInterstitialAd() { events.append("loaded") }
    func didLoadInterstitialAd(withExtraInfo extraInfo: [String: Any]?) { events.append("loaded") }
    func didFailToLoadInterstitialAdWithError(_ adapterError: MAAdapterError) { events.append("loadFailed") }
    func didDisplayInterstitialAd() { events.append("displayed") }
    func didDisplayInterstitialAd(withExtraInfo extraInfo: [String: Any]?) { events.append("displayed") }
    func didClickInterstitialAd() { events.append("clicked") }
    func didClickInterstitialAd(withExtraInfo extraInfo: [String: Any]?) { events.append("clicked") }
    func didHideInterstitialAd() { events.append("hidden") }
    func didHideInterstitialAd(withExtraInfo extraInfo: [String: Any]?) { events.append("hidden") }
    func didFailToDisplayInterstitialAdWithError(_ adapterError: MAAdapterError) {
        events.append("displayFailed")
        displayFailedErrors.append(adapterError)
    }
    func didFailToDisplayInterstitialAdWithError(_ adapterError: MAAdapterError, extraInfo: [String: Any]?) {
        didFailToDisplayInterstitialAdWithError(adapterError)
    }
}

/// Records every MAX rewarded callback in order.
private final class RecordingRewardedDelegate: NSObject, MARewardedAdapterDelegate {
    private(set) var events: [String] = []
    private(set) var displayFailedErrors: [MAAdapterError] = []

    func didLoadRewardedAd() { events.append("loaded") }
    func didLoadRewardedAd(withExtraInfo extraInfo: [String: Any]?) { events.append("loaded") }
    func didFailToLoadRewardedAdWithError(_ adapterError: MAAdapterError) { events.append("loadFailed") }
    func didDisplayRewardedAd() { events.append("displayed") }
    func didDisplayRewardedAd(withExtraInfo extraInfo: [String: Any]?) { events.append("displayed") }
    func didFailToDisplayRewardedAdWithError(_ adapterError: MAAdapterError) {
        events.append("displayFailed")
        displayFailedErrors.append(adapterError)
    }
    func didFailToDisplayRewardedAdWithError(_ adapterError: MAAdapterError, extraInfo: [String: Any]?) {
        didFailToDisplayRewardedAdWithError(adapterError)
    }
    func didClickRewardedAd() { events.append("clicked") }
    func didClickRewardedAd(withExtraInfo extraInfo: [String: Any]?) { events.append("clicked") }
    func didHideRewardedAd() { events.append("hidden") }
    func didHideRewardedAd(withExtraInfo extraInfo: [String: Any]?) { events.append("hidden") }
    func didRewardUser(with reward: MAReward) { events.append("rewarded") }
    func didRewardUser(with reward: MAReward, extraInfo: [String: Any]?) { events.append("rewarded") }
}

/// A loaded adapter delegate whose show was requested, plus its MAX spy and ad.
private struct ShowFixture<AdapterDelegate, MaxDelegate> {
    let adDelegate: AdapterDelegate
    let maxDelegate: MaxDelegate
    let ad: StubFullscreenAd
}

private let showError = VelocityAdsError(code: VelocityAdsErrorCode.internalError, message: "show failed")

// MARK: - Tests

/// MAX must receive exactly one terminal callback per show attempt. The SDK sends
/// `onAdDismissed` as its guaranteed final callback, also after `onAdFailedToShow`
/// and when the ad was never shown; the adapter delegates translate that into a
/// single `didFailToDisplay…` or `didDisplay…` + `didHide…`, and destroy the spent
/// ad once through `onFinished` when it is dismissed, never on a failed show.
@MainActor
final class FullscreenTerminalCallbackTests: XCTestCase {

    // MARK: Interstitial

    /// Returns a loaded delegate whose show was requested, wired to destroy the ad on finish.
    private func shownInterstitial() -> ShowFixture<VelocityInterstitialAdapterDelegate, RecordingInterstitialDelegate> {
        let adDelegate = VelocityInterstitialAdapterDelegate()
        let ad = StubFullscreenAd()
        adDelegate.onFinished = { $0.destroy() }
        adDelegate.onAdLoaded(ad: ad)
        let showDelegate = RecordingInterstitialDelegate()
        adDelegate.attachShowDelegate(showDelegate)
        return ShowFixture(adDelegate: adDelegate, maxDelegate: showDelegate, ad: ad)
    }

    func test_interstitial_failedShow_sendsOneDisplayFailed_noHidden_destroysOnlyOnDismiss() {
        let fixture = shownInterstitial()
        let (adDelegate, maxDelegate, ad) = (fixture.adDelegate, fixture.maxDelegate, fixture.ad)

        adDelegate.onAdFailedToShow(ad: ad, error: showError)
        XCTAssertEqual(ad.destroyCount, 0, "A failed show must not destroy the ad")
        adDelegate.onAdDismissed(ad: ad)

        XCTAssertEqual(maxDelegate.events, ["displayFailed"])
        XCTAssertEqual(maxDelegate.displayFailedErrors.first?.code, MAAdapterError.internalError.code)
        XCTAssertEqual(ad.destroyCount, 1)
        XCTAssertEqual(adDelegate.state, .terminated)
    }

    func test_interstitial_normalShow_sendsDisplayedClickedHidden_destroysOnce() {
        let fixture = shownInterstitial()
        let (adDelegate, maxDelegate, ad) = (fixture.adDelegate, fixture.maxDelegate, fixture.ad)

        adDelegate.onAdShown(ad: ad)
        adDelegate.onAdImpression(ad: ad)
        adDelegate.onAdClicked(ad: ad)
        adDelegate.onAdDismissed(ad: ad)

        XCTAssertEqual(maxDelegate.events, ["displayed", "clicked", "hidden"])
        XCTAssertEqual(ad.destroyCount, 1)
    }

    func test_interstitial_dismissWithoutShown_sendsOneDisplayFailedInsteadOfHidden() {
        let fixture = shownInterstitial()
        let (adDelegate, maxDelegate, ad) = (fixture.adDelegate, fixture.maxDelegate, fixture.ad)

        adDelegate.onAdDismissed(ad: ad)
        adDelegate.onAdDismissed(ad: ad)

        XCTAssertEqual(maxDelegate.events, ["displayFailed"])
        XCTAssertEqual(maxDelegate.displayFailedErrors.first?.code, MAAdapterError.adDisplayFailedError.code)
        XCTAssertEqual(ad.destroyCount, 1)
    }

    func test_interstitial_lateCallbacksAfterFailedShow_areIgnored() {
        let fixture = shownInterstitial()
        let (adDelegate, maxDelegate, ad) = (fixture.adDelegate, fixture.maxDelegate, fixture.ad)
        adDelegate.onAdFailedToShow(ad: ad, error: showError)

        adDelegate.onAdShown(ad: ad)
        adDelegate.onAdClicked(ad: ad)
        adDelegate.onAdFailedToShow(ad: ad, error: showError)
        adDelegate.onAdDismissed(ad: ad)

        XCTAssertEqual(maxDelegate.events, ["displayFailed"])
        XCTAssertEqual(ad.destroyCount, 1)
    }

    func test_interstitial_lateCallbacksAfterHidden_areIgnored() {
        let fixture = shownInterstitial()
        let (adDelegate, maxDelegate, ad) = (fixture.adDelegate, fixture.maxDelegate, fixture.ad)
        adDelegate.onAdShown(ad: ad)
        adDelegate.onAdDismissed(ad: ad)

        adDelegate.onAdShown(ad: ad)
        adDelegate.onAdClicked(ad: ad)
        adDelegate.onAdFailedToShow(ad: ad, error: showError)
        adDelegate.onAdDismissed(ad: ad)

        XCTAssertEqual(maxDelegate.events, ["displayed", "hidden"])
        XCTAssertEqual(ad.destroyCount, 1)
    }

    func test_interstitial_failureAfterDisplayed_isIgnored_andDismissSendsHidden() {
        let fixture = shownInterstitial()
        let (adDelegate, maxDelegate, ad) = (fixture.adDelegate, fixture.maxDelegate, fixture.ad)
        adDelegate.onAdShown(ad: ad)

        adDelegate.onAdFailedToShow(ad: ad, error: showError)
        adDelegate.onAdDismissed(ad: ad)

        XCTAssertEqual(maxDelegate.events, ["displayed", "hidden"])
        XCTAssertEqual(ad.destroyCount, 1)
    }

    func test_interstitial_finishReentrantDismissFromDestroy_isIgnored() {
        // The SDK may deliver a dismiss from inside destroy(); it must not reach MAX or finish twice.
        let adDelegate = VelocityInterstitialAdapterDelegate()
        let ad = StubFullscreenAd()
        adDelegate.onFinished = { finishedAd in
            finishedAd.destroy()
            adDelegate.onAdDismissed(ad: finishedAd)
        }
        let maxDelegate = RecordingInterstitialDelegate()
        adDelegate.attachShowDelegate(maxDelegate)
        adDelegate.onAdShown(ad: ad)

        adDelegate.onAdDismissed(ad: ad)

        XCTAssertEqual(maxDelegate.events, ["displayed", "hidden"])
        XCTAssertEqual(ad.destroyCount, 1)
    }

    func test_interstitial_isShowInProgress_tracksShowUntilTerminal() {
        let adDelegate = VelocityInterstitialAdapterDelegate()
        let ad = StubFullscreenAd()
        adDelegate.onAdLoaded(ad: ad)
        XCTAssertFalse(adDelegate.isShowInProgress)

        adDelegate.attachShowDelegate(RecordingInterstitialDelegate())
        XCTAssertTrue(adDelegate.isShowInProgress)
        adDelegate.onAdShown(ad: ad)
        XCTAssertTrue(adDelegate.isShowInProgress)
        adDelegate.onAdDismissed(ad: ad)
        XCTAssertFalse(adDelegate.isShowInProgress)
    }

    // MARK: Rewarded

    private func shownRewarded() -> ShowFixture<VelocityRewardedAdapterDelegate, RecordingRewardedDelegate> {
        let adDelegate = VelocityRewardedAdapterDelegate()
        let ad = StubFullscreenAd()
        adDelegate.onFinished = { $0.destroy() }
        adDelegate.onAdLoaded(ad: ad)
        let showDelegate = RecordingRewardedDelegate()
        adDelegate.attachShowDelegate(showDelegate)
        return ShowFixture(adDelegate: adDelegate, maxDelegate: showDelegate, ad: ad)
    }

    func test_rewarded_failedShow_sendsOneDisplayFailed_noHidden_destroysOnlyOnDismiss() {
        let fixture = shownRewarded()
        let (adDelegate, maxDelegate, ad) = (fixture.adDelegate, fixture.maxDelegate, fixture.ad)

        adDelegate.onAdFailedToShow(ad: ad, error: showError)
        XCTAssertEqual(ad.destroyCount, 0, "A failed show must not destroy the ad")
        adDelegate.onAdDismissed(ad: ad)

        XCTAssertEqual(maxDelegate.events, ["displayFailed"])
        XCTAssertEqual(maxDelegate.displayFailedErrors.first?.code, MAAdapterError.internalError.code)
        XCTAssertEqual(ad.destroyCount, 1)
    }

    func test_rewarded_normalShow_sendsDisplayedRewardedHidden_destroysOnce() {
        let fixture = shownRewarded()
        let (adDelegate, maxDelegate, ad) = (fixture.adDelegate, fixture.maxDelegate, fixture.ad)

        adDelegate.onAdShown(ad: ad)
        adDelegate.onAdClicked(ad: ad)
        adDelegate.onUserRewarded(ad: ad)
        adDelegate.onAdDismissed(ad: ad)

        XCTAssertEqual(maxDelegate.events, ["displayed", "clicked", "rewarded", "hidden"])
        XCTAssertEqual(ad.destroyCount, 1)
    }

    func test_rewarded_dismissWithoutShown_sendsOneDisplayFailedInsteadOfHidden() {
        let fixture = shownRewarded()
        let (adDelegate, maxDelegate, ad) = (fixture.adDelegate, fixture.maxDelegate, fixture.ad)

        adDelegate.onAdDismissed(ad: ad)
        adDelegate.onAdDismissed(ad: ad)

        XCTAssertEqual(maxDelegate.events, ["displayFailed"])
        XCTAssertEqual(maxDelegate.displayFailedErrors.first?.code, MAAdapterError.adDisplayFailedError.code)
        XCTAssertEqual(ad.destroyCount, 1)
    }

    func test_rewarded_lateCallbacksAfterFailedShow_areIgnored() {
        let fixture = shownRewarded()
        let (adDelegate, maxDelegate, ad) = (fixture.adDelegate, fixture.maxDelegate, fixture.ad)
        adDelegate.onAdFailedToShow(ad: ad, error: showError)

        adDelegate.onAdShown(ad: ad)
        adDelegate.onAdClicked(ad: ad)
        adDelegate.onUserRewarded(ad: ad)
        adDelegate.onAdDismissed(ad: ad)

        XCTAssertEqual(maxDelegate.events, ["displayFailed"])
        XCTAssertEqual(ad.destroyCount, 1)
    }

    func test_rewarded_lateCallbacksAfterHidden_areIgnored() {
        let fixture = shownRewarded()
        let (adDelegate, maxDelegate, ad) = (fixture.adDelegate, fixture.maxDelegate, fixture.ad)
        adDelegate.onAdShown(ad: ad)
        adDelegate.onAdDismissed(ad: ad)

        adDelegate.onUserRewarded(ad: ad)
        adDelegate.onAdClicked(ad: ad)
        adDelegate.onAdDismissed(ad: ad)

        XCTAssertEqual(maxDelegate.events, ["displayed", "hidden"])
        XCTAssertEqual(ad.destroyCount, 1)
    }

    // MARK: Adapter finish handlers

    func test_adapterFinishHandlers_destroyTheSpentAdOnce() {
        let adapter = VelocityAdsMaxAdapter()
        let interstitial = StubFullscreenAd()
        let rewarded = StubFullscreenAd()

        adapter.interstitialAdDidFinish(interstitial)
        adapter.rewardedAdDidFinish(rewarded)

        XCTAssertEqual(interstitial.destroyCount, 1)
        XCTAssertEqual(rewarded.destroyCount, 1)
    }

    func test_adapterFinishHandlers_keepTheDelegateOfANewerLoad() {
        // A finish for an older ad must not drop the adapter's current state.
        let adapter = VelocityAdsMaxAdapter()
        let current = VelocityInterstitialAdapterDelegate()
        adapter.interstitialAdDelegate = current

        adapter.interstitialAdDidFinish(StubFullscreenAd())

        XCTAssertTrue(adapter.interstitialAdDelegate === current)
    }
}
