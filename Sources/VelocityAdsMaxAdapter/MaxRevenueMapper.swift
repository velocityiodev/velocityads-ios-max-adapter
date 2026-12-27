import Foundation
import VelocityAdsSDK

/// Maps a MAX revenue event.
enum MaxRevenueMapper {

    static let topic = "max_revenue_events"

    private static let source = "max"
    private static let idKey = "id"
    private static let adUnitKey = "max_ad_unit_id"
    private static let placementKey = "third_party_ad_placement_id"
    private static let formatKey = "ad_format"
    private static let countryKey = "country_code"
    private static let creativeKey = "creative_id"
    private static let customNetworkKey = "custom_sdk_network_name"
    private static let networkKey = "network_name"
    private static let revenueKey = "revenue"
    private static let precisionKeys = ["precision", "revenue_precision"]

    private static let maxRawValueLength = 256

    /// The only keys `raw` keeps, when present.
    private static let rawKeys = [
        "network_placement", "third_party_ad_placement_id", "revenue_event", "dsp_name"
    ]

    static func map(_ data: [String: Any]) -> MediationImpressionRevenue {
        let rawPrecision = precisionKeys.lazy.compactMap { text(data, $0) }.first
        return MediationImpressionRevenue(
            source: source,
            serveId: text(data, idKey),
            revenueUsd: revenue(data),
            precision: precision(rawPrecision),
            rawPrecision: rawPrecision,
            network: text(data, customNetworkKey) ?? text(data, networkKey),
            adUnitId: text(data, adUnitKey),
            placement: text(data, placementKey),
            format: text(data, formatKey),
            country: text(data, countryKey),
            creativeId: text(data, creativeKey),
            raw: raw(data)
        )
    }

    /// The value as a string when it is a string, number or boolean; `nil` for anything else.
    private static func scalar(_ data: [String: Any], _ key: String) -> String? {
        switch data[key] {
        case let value as String:
            return value
        case let value as NSNumber:
            // Booleans arrive as NSNumber too; `stringValue` would print them as 1 / 0.
            if CFGetTypeID(value) == CFBooleanGetTypeID() {
                return value.boolValue ? "true" : "false"
            }
            return value.stringValue
        default:
            return nil
        }
    }

    private static func text(_ data: [String: Any], _ key: String) -> String? {
        guard let value = scalar(data, key),
              !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return value
    }

    private static func revenue(_ data: [String: Any]) -> Double? {
        guard let value = scalar(data, revenueKey)?.trimmingCharacters(in: .whitespacesAndNewlines),
              let parsed = Double(value),
              parsed.isFinite, parsed >= 0 else { return nil }
        return parsed
    }

    private static func precision(_ raw: String?) -> MediationRevenuePrecision {
        switch raw {
        case "exact": return .exact
        case "publisher_defined": return .publisherDefined
        case "estimated": return .estimated
        default: return .unknown
        }
    }

    /// At most `maxRawValueLength` UTF-16 code units, cut on a Unicode scalar boundary so a surrogate pair is
    /// never split (a value of heavy grapheme clusters is still bounded in UTF-16 units).
    private static func truncated(_ value: String) -> String {
        guard value.utf16.count > maxRawValueLength else { return value }
        var out = String.UnicodeScalarView()
        var units = 0
        for scalar in value.unicodeScalars {
            let width = scalar.value > 0xFFFF ? 2 : 1
            if units + width > maxRawValueLength { break }
            out.append(scalar)
            units += width
        }
        return String(out)
    }

    private static func raw(_ data: [String: Any]) -> [String: String] {
        var out: [String: String] = [:]
        for key in rawKeys {
            if let value = scalar(data, key) {
                out[key] = truncated(value)
            }
        }
        return out
    }
}
