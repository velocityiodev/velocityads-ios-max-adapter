import AppLovinSDK
import Foundation
import VelocityAdsSDK

/// Subscribes to MAX impression-level revenue events.
///
/// MAX may deliver the broadcast on any thread, so `didReceive` only maps the payload and
/// forwards it once.
final class MaxRevenueSource: NSObject, ALCSubscriber {

    static let shared = MaxRevenueSource { VelocityAdsMediationBridge.reportImpressionRevenue($0) }

    private let report: (MediationImpressionRevenue) -> Void
    private let lock = NSLock()
    private var registered = false

    init(report: @escaping (MediationImpressionRevenue) -> Void) {
        self.report = report
        super.init()
    }

    /// Subscribes to MAX's revenue topic. Only the first call has an effect.
    func register(
        subscribe: (ALCSubscriber, String) -> Void = { subscriber, topic in
            ALCCommunicator.default.subscribe(subscriber, forTopic: topic)
        }
    ) {
        lock.lock()
        let first = !registered
        registered = true
        lock.unlock()
        guard first else { return }
        subscribe(self, MaxRevenueMapper.topic)
    }

    func communicatorIdentifier() -> String {
        "velocity_ads_max_adapter"
    }

    func didReceive(_ message: ALCMessage) {
        guard message.topic == MaxRevenueMapper.topic else { return }
        // Read the payload as the raw dictionary so a non-string key cannot trap while bridging to Swift.
        let raw = (message as NSObject).value(forKey: "data") as? NSDictionary ?? (message.data as NSDictionary)
        report(MaxRevenueMapper.map(Self.entries(from: raw)))
    }

    /// The string-keyed entries of `raw`; entries with another key type are skipped.
    static func entries(from raw: NSDictionary) -> [String: Any] {
        var entries: [String: Any] = [:]
        for (key, value) in raw {
            if let key = key as? String { entries[key] = value }
        }
        return entries
    }
}
