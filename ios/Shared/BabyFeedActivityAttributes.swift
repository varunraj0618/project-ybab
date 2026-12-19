import ActivityKit
import Foundation

/// Shared by the main app and the widget extension (compiled into both targets).
/// Live Activities started with `Activity.request` do not need App Groups or push entitlements.
public struct BabyFeedActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var mode: String
        public var lastFeedDate: Date?
        public var lastFeedType: String
        public var lastFeedDetail: String
        public var activeFeedStartedAt: Date?
        public var activeFeedLabel: String
        public var babyName: String

        public init(
            mode: String,
            lastFeedDate: Date?,
            lastFeedType: String,
            lastFeedDetail: String,
            activeFeedStartedAt: Date?,
            activeFeedLabel: String,
            babyName: String
        ) {
            self.mode = mode
            self.lastFeedDate = lastFeedDate
            self.lastFeedType = lastFeedType
            self.lastFeedDetail = lastFeedDetail
            self.activeFeedStartedAt = activeFeedStartedAt
            self.activeFeedLabel = activeFeedLabel
            self.babyName = babyName
        }

        public var isActiveFeed: Bool { mode == "activeFeed" }
    }

    public var babyName: String

    public init(babyName: String) {
        self.babyName = babyName
    }
}
