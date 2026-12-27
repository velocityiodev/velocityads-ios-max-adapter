import VelocityAdsSDK

/// SDK calls used by the ad delegates; injectable for tests.
protocol MediationBridgeCalls {
    func reportDisplay(mediationAdUnitId: String, ad: VelocityFullscreenAd)
    func reportDisplay(mediationAdUnitId: String, ad: VelocityBannerAd)
    func recordPlacement(mediationAdUnitId: String, velocityPlacement: String)
}

/// Production implementation: forwards to the SDK.
struct DefaultMediationBridgeCalls: MediationBridgeCalls {

    func reportDisplay(mediationAdUnitId: String, ad: VelocityFullscreenAd) {
        VelocityAdsMediationBridge.reportVelocityDisplay(mediationAdUnitId: mediationAdUnitId, ad: ad)
    }

    func reportDisplay(mediationAdUnitId: String, ad: VelocityBannerAd) {
        VelocityAdsMediationBridge.reportVelocityDisplay(mediationAdUnitId: mediationAdUnitId, ad: ad)
    }

    func recordPlacement(mediationAdUnitId: String, velocityPlacement: String) {
        VelocityAdsMediationBridge.recordPlacement(
            mediationAdUnitId: mediationAdUnitId,
            velocityPlacement: velocityPlacement
        )
    }
}

extension String {
    /// The value when it is not blank, `nil` otherwise.
    var nonBlank: String? {
        trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : self
    }
}
