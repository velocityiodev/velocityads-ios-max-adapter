import AppLovinSDK
import VelocityAdsSDK

/// Maps `VelocityAdsError` codes to the closest `MAAdapterError` equivalent.
enum VelocityAdsErrorMapper {
    /// `VelocityAdsErrorCode.playbackFailed`, added in Velocity Ads SDK 0.15.0. Use the SDK
    /// constant once `Package.swift` requires 0.15.0.
    private static let playbackFailedCode = 2018

    // MARK: - Public

    static func map(_ error: VelocityAdsError) -> MAAdapterError {
        switch error.code {

        // Network / HTTP layer
        case VelocityAdsErrorCode.invalidURL:
            return make(MAAdapterError.badRequest, from: error)
        case VelocityAdsErrorCode.networkError:
            return make(MAAdapterError.noConnection, from: error)
        case VelocityAdsErrorCode.jsonParseError:
            return make(MAAdapterError.badRequest, from: error)
        case VelocityAdsErrorCode.invalidResponse:
            return make(MAAdapterError.badRequest, from: error)
        case VelocityAdsErrorCode.emptyResponseBody:
            return make(MAAdapterError.badRequest, from: error)
        case VelocityAdsErrorCode.serverErrorField:
            return make(MAAdapterError.serverError, from: error)
        case VelocityAdsErrorCode.httpFailure:
            return make(MAAdapterError.serverError, from: error)

        // SDK init / configuration
        case VelocityAdsErrorCode.invalidAppKey:
            return make(MAAdapterError.invalidConfiguration, from: error)
        case VelocityAdsErrorCode.sdkNotInitialized:
            return make(MAAdapterError.notInitialized, from: error)
        case VelocityAdsErrorCode.sdkInitializationInProgress:
            return make(MAAdapterError.notInitialized, from: error)

        // Load lifecycle
        case VelocityAdsErrorCode.loadAlreadyInProgress:
            return make(MAAdapterError.invalidLoadState, from: error)
        case VelocityAdsErrorCode.loadServiceUnavailable:
            return make(MAAdapterError.notInitialized, from: error)
        case VelocityAdsErrorCode.invalidAdResponse:
            return make(MAAdapterError.badRequest, from: error)
        case VelocityAdsErrorCode.noFill:
            return make(MAAdapterError.noFill, from: error)
        case VelocityAdsErrorCode.internalError:
            return make(MAAdapterError.internalError, from: error)
        case VelocityAdsErrorCode.adAlreadyLoaded:
            return make(MAAdapterError.invalidLoadState, from: error)
        case VelocityAdsErrorCode.waterfallLoadFailed:
            // The auction filled but the winning creative could not be loaded (media
            // unreachable, unparseable payload, …). The Velocity SDK names the reason in
            // `message`; MAX has no finer category, so this stays a flat `internalError`.
            return make(MAAdapterError.internalError, from: error)
        case VelocityAdsErrorCode.adDestroyed:
            return make(MAAdapterError.invalidLoadState, from: error)
        case VelocityAdsErrorCode.invalidAdUnitId:
            return make(MAAdapterError.invalidConfiguration, from: error)
        case VelocityAdsErrorCode.adSpent:
            return make(MAAdapterError.adExpiredError, from: error)

        // Show lifecycle
        case playbackFailedCode:
            return make(MAAdapterError.internalError, from: error)

        default:
            return make(MAAdapterError.unspecified, from: error)
        }
    }

    /// Sent as `didFailToDisplay…` when the SDK reports a dismiss for an ad that
    /// was never displayed, for example when the presenting view controller goes
    /// away before the ad appears. MAX never saw `didDisplay…`, so `didHide…` would
    /// be out of order; a display failure closes the show attempt.
    static func closedBeforeDisplayed() -> MAAdapterError {
        MAAdapterError(code: MAAdapterError.errorCodeAdDisplayFailedError,
                       errorString: "Ad was closed before it was displayed")
    }

    // MARK: - Private

    /// Creates an `MAAdapterError` from a pre-built prototype, passing the full
    /// Velocity error through as the mediated-network error so both the Velocity
    /// code and message stay visible in MAX logs.
    private static func make(_ prototype: MAAdapterError, from error: VelocityAdsError) -> MAAdapterError {
        MAAdapterError(adapterError: prototype,
                       mediatedNetworkErrorCode: error.code,
                       mediatedNetworkErrorMessage: error.message)
    }
}
