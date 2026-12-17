/// Lifecycle of one Velocity interstitial or rewarded ad, as seen by MAX.
///
/// MAX expects exactly one terminal display callback per show attempt:
/// `didFailToDisplay…`, or `didDisplay…` followed later by `didHide…`. The
/// Velocity SDK can report a dismiss after a failed show, or a dismiss without a
/// prior shown (for example when the presenting view controller goes away first).
/// `FullscreenAdStateMachine` decides which of those callbacks MAX may see.
enum FullscreenAdState: Equatable {
    /// Created, load not finished.
    case idle
    /// Loaded and ready to show.
    case loaded
    /// MAX asked the adapter to show the ad; the SDK has not reported shown yet.
    case showing
    /// MAX received `didDisplay…`. The only state from which `didHide…` may be sent.
    case displayed
    /// A terminal callback was sent, or the load failed. Nothing more reaches MAX.
    case terminated
}

/// What to send MAX when the SDK reports a dismiss.
enum FullscreenDismissOutcome: Equatable {
    /// The ad was displayed: send `didHide…`.
    case hidden
    /// The ad was never displayed: send `didFailToDisplay…` instead of `didHide…`.
    case displayFailed
    /// A terminal callback was already sent: send nothing.
    case ignored
}

/// State machine behind `VelocityInterstitialAdapterDelegate` and
/// `VelocityRewardedAdapterDelegate`. Every transition into `.terminated` happens
/// before the adapter calls MAX or destroys the ad, so a callback the SDK delivers
/// re-entrantly from `destroy()` is already ignored.
///
/// Main-thread-confined, like the delegates that own it.
struct FullscreenAdStateMachine {
    private(set) var state: FullscreenAdState = .idle

    /// `true` while MAX has asked to show the ad and no terminal callback has been sent.
    var isShowInProgress: Bool {
        state == .showing || state == .displayed
    }

    /// `true` if an engagement callback (click, reward) may reach MAX.
    var allowsEngagement: Bool {
        state != .terminated
    }

    private var isBeforeDisplay: Bool {
        state == .idle || state == .loaded || state == .showing
    }

    /// Returns `true` if MAX should receive the load callback.
    mutating func loaded() -> Bool {
        guard state == .idle else { return false }
        state = .loaded
        return true
    }

    /// Returns `true` if MAX should receive the load failure.
    mutating func loadFailed() -> Bool {
        guard state == .idle else { return false }
        state = .terminated
        return true
    }

    mutating func showRequested() {
        if state == .idle || state == .loaded {
            state = .showing
        }
    }

    /// Returns `true` if MAX should receive `didDisplay…`.
    mutating func shown() -> Bool {
        guard isBeforeDisplay else { return false }
        state = .displayed
        return true
    }

    /// Returns `true` if MAX should receive `didFailToDisplay…`. A failure reported
    /// after `didDisplay…` is ignored: MAX already counts the ad as shown, so its
    /// terminal callback is `didHide…`.
    mutating func failedToShow() -> Bool {
        guard isBeforeDisplay else { return false }
        state = .terminated
        return true
    }

    mutating func dismissed() -> FullscreenDismissOutcome {
        switch state {
        case .displayed:
            state = .terminated
            return .hidden
        case .terminated:
            return .ignored
        case .idle, .loaded, .showing:
            state = .terminated
            return .displayFailed
        }
    }
}
