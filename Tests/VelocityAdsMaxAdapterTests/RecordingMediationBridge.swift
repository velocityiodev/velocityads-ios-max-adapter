import VelocityAdsSDK

@testable import VelocityAdsMaxAdapter

/// Test double that records every bridge call, in order, into a shared event log.
final class RecordingMediationBridge: MediationBridgeCalls {
    var events: [String]

    init(events: [String] = []) {
        self.events = events
    }

    func reportDisplay(mediationAdUnitId: String, ad: VelocityFullscreenAd) {
        events.append("reportDisplay:\(mediationAdUnitId)")
    }

    func reportDisplay(mediationAdUnitId: String, ad: VelocityBannerAd) {
        events.append("reportDisplay:\(mediationAdUnitId)")
    }

    func recordPlacement(mediationAdUnitId: String, velocityPlacement: String) {
        events.append("recordPlacement:\(mediationAdUnitId)->\(velocityPlacement)")
    }
}
