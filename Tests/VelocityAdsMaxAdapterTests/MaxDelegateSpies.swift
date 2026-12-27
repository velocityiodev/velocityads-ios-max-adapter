import AppLovinSDK
import UIKit
import VelocityAdsSDK

/// Fullscreen ad stand-in; the delegates only pass it through to the bridge.
final class FakeFullscreenAd: VelocityFullscreenAd {
    var isReady: Bool { true }
    func destroy() {}
}

/// Records which MAX callbacks fired, with their extra info, in order, and optionally
/// appends to a shared log so tests can pin the order against bridge calls.
final class MaxCallLog {
    var calls: [String] = []
    var extraInfos: [String: [String: Any]?] = [:]
    var shared: ((String) -> Void)?

    func record(_ name: String, _ extraInfo: [String: Any]? = nil, hasExtraInfo: Bool = false) {
        calls.append(name)
        if hasExtraInfo { extraInfos[name] = .some(extraInfo) }
        shared?(name)
    }
}

final class RecordingInterstitialMaxDelegate: NSObject, MAInterstitialAdapterDelegate {
    let log = MaxCallLog()
    func didLoadInterstitialAd() { log.record("load") }
    func didLoadInterstitialAd(withExtraInfo extraInfo: [String: Any]?) { log.record("loadExtra", extraInfo, hasExtraInfo: true) }
    func didFailToLoadInterstitialAdWithError(_ adapterError: MAAdapterError) {}
    func didDisplayInterstitialAd() { log.record("display") }
    func didDisplayInterstitialAd(withExtraInfo extraInfo: [String: Any]?) { log.record("displayExtra", extraInfo, hasExtraInfo: true) }
    func didClickInterstitialAd() {}
    func didClickInterstitialAd(withExtraInfo extraInfo: [String: Any]?) {}
    func didHideInterstitialAd() {}
    func didHideInterstitialAd(withExtraInfo extraInfo: [String: Any]?) {}
    func didFailToDisplayInterstitialAdWithError(_ adapterError: MAAdapterError) {}
    func didFailToDisplayInterstitialAdWithError(_ adapterError: MAAdapterError, extraInfo: [String: Any]?) {}
}

final class RecordingRewardedMaxDelegate: NSObject, MARewardedAdapterDelegate {
    let log = MaxCallLog()
    func didLoadRewardedAd() { log.record("load") }
    func didLoadRewardedAd(withExtraInfo extraInfo: [String: Any]?) { log.record("loadExtra", extraInfo, hasExtraInfo: true) }
    func didFailToLoadRewardedAdWithError(_ adapterError: MAAdapterError) {}
    func didDisplayRewardedAd() { log.record("display") }
    func didDisplayRewardedAd(withExtraInfo extraInfo: [String: Any]?) { log.record("displayExtra", extraInfo, hasExtraInfo: true) }
    func didFailToDisplayRewardedAdWithError(_ adapterError: MAAdapterError) {}
    func didFailToDisplayRewardedAdWithError(_ adapterError: MAAdapterError, extraInfo: [String: Any]?) {}
    func didClickRewardedAd() {}
    func didClickRewardedAd(withExtraInfo extraInfo: [String: Any]?) {}
    func didHideRewardedAd() {}
    func didHideRewardedAd(withExtraInfo extraInfo: [String: Any]?) {}
    func didRewardUser(with reward: MAReward) {}
    func didRewardUser(with reward: MAReward, extraInfo: [String: Any]?) {}
}

final class RecordingAdViewMaxDelegate: NSObject, MAAdViewAdapterDelegate {
    let log = MaxCallLog()
    func didLoadAd(forAdView adView: UIView) { log.record("load") }
    func didLoadAd(forAdView adView: UIView, withExtraInfo extraInfo: [String: Any]?) { log.record("loadExtra", extraInfo, hasExtraInfo: true) }
    func didFailToLoadAdViewAdWithError(_ adapterError: MAAdapterError) {}
    func didDisplayAdViewAd() { log.record("display") }
    func didDisplayAdViewAd(withExtraInfo extraInfo: [String: Any]?) { log.record("displayExtra", extraInfo, hasExtraInfo: true) }
    func didFailToDisplayAdViewAdWithError(_ adapterError: MAAdapterError) {}
    func didFailToDisplayAdViewAdWithError(_ adapterError: MAAdapterError, extraInfo: [String: Any]?) {}
    func didClickAdViewAd() {}
    func didClickAdViewAd(withExtraInfo extraInfo: [String: Any]?) {}
    func didHideAdViewAd() {}
    func didHideAdViewAd(withExtraInfo extraInfo: [String: Any]?) {}
    func didExpandAdViewAd() {}
    func didExpandAdViewAd(withExtraInfo extraInfo: [String: Any]?) {}
    func didCollapseAdViewAd() {}
    func didCollapseAdViewAd(withExtraInfo extraInfo: [String: Any]?) {}
}
