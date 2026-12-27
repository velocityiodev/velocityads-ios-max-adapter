import XCTest

@testable import VelocityAdsMaxAdapter

final class MediationBridgeCallsTests: XCTestCase {

    func test_defaultBridge_doesNotThrowOrTrapForAdsThatWereNeverLoaded() {
        let bridge = DefaultMediationBridgeCalls()
        let fullscreen = FakeFullscreenAd()
        bridge.reportDisplay(mediationAdUnitId: "max-unit", ad: fullscreen)
        bridge.recordPlacement(mediationAdUnitId: "max-unit", velocityPlacement: "placement")
    }
}
