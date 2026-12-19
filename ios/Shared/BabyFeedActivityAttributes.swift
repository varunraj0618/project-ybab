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
        public var presetAmountsMl: [Double]
        public var volumeUnit: String
        public var selectedMilkType: String
        public var confirmationText: String

        public init(
            mode: String,
            lastFeedDate: Date?,
            lastFeedType: String,
            lastFeedDetail: String,
            activeFeedStartedAt: Date?,
            activeFeedLabel: String,
            babyName: String,
            presetAmountsMl: [Double] = FeedPresetStore.defaultPresetsMl(for: .ml),
            volumeUnit: String = VolumeUnit.ml.rawValue,
            selectedMilkType: String = BottleMilkKind.breastMilk.rawValue,
            confirmationText: String = ""
        ) {
            self.mode = mode
            self.lastFeedDate = lastFeedDate
            self.lastFeedType = lastFeedType
            self.lastFeedDetail = lastFeedDetail
            self.activeFeedStartedAt = activeFeedStartedAt
            self.activeFeedLabel = activeFeedLabel
            self.babyName = babyName
            self.presetAmountsMl = presetAmountsMl
            self.volumeUnit = volumeUnit
            self.selectedMilkType = selectedMilkType
            self.confirmationText = confirmationText
        }

        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            mode = try c.decode(String.self, forKey: .mode)
            lastFeedDate = try c.decodeIfPresent(Date.self, forKey: .lastFeedDate)
            lastFeedType = try c.decode(String.self, forKey: .lastFeedType)
            lastFeedDetail = try c.decode(String.self, forKey: .lastFeedDetail)
            activeFeedStartedAt = try c.decodeIfPresent(Date.self, forKey: .activeFeedStartedAt)
            activeFeedLabel = try c.decode(String.self, forKey: .activeFeedLabel)
            babyName = try c.decode(String.self, forKey: .babyName)
            presetAmountsMl = try c.decodeIfPresent([Double].self, forKey: .presetAmountsMl) ?? FeedPresetStore.defaultPresetsMl(for: .ml)
            volumeUnit = try c.decodeIfPresent(String.self, forKey: .volumeUnit) ?? VolumeUnit.ml.rawValue
            selectedMilkType = try c.decodeIfPresent(String.self, forKey: .selectedMilkType) ?? BottleMilkKind.breastMilk.rawValue
            confirmationText = try c.decodeIfPresent(String.self, forKey: .confirmationText) ?? ""
        }

        public var isActiveFeed: Bool { mode == "activeFeed" }

        public var unit: VolumeUnit { volumeUnit == VolumeUnit.oz.rawValue ? .oz : .ml }

        public var milkKind: BottleMilkKind {
            BottleMilkKind(rawValue: selectedMilkType) ?? .breastMilk
        }

        public var presetPillLabels: [String] {
            presetAmountsMl.map { "+\(TrackerMath.compactQuantity($0, unit: unit))" }
        }
    }

    public var babyName: String

    public init(babyName: String) {
        self.babyName = babyName
    }
}

enum LiveActivityStateFactory {
    static func make(
        babyName: String,
        lastFeedDate: Date?,
        lastFeedType: String,
        lastFeedDetail: String,
        activeStart: Date?,
        activeLabel: String?,
        confirmation: String = "",
        defaults: UserDefaults = .standard
    ) -> BabyFeedActivityAttributes.ContentState {
        let unit = FeedPresetStore.savedUnit(defaults: defaults)
        return BabyFeedActivityAttributes.ContentState(
            mode: activeStart == nil ? "sinceLastFeed" : "activeFeed",
            lastFeedDate: lastFeedDate,
            lastFeedType: lastFeedType,
            lastFeedDetail: lastFeedDetail,
            activeFeedStartedAt: activeStart,
            activeFeedLabel: activeLabel ?? "",
            babyName: babyName,
            presetAmountsMl: FeedPresetStore.presetsMl(unit: unit, defaults: defaults),
            volumeUnit: unit.rawValue,
            selectedMilkType: FeedPresetStore.defaultMilkKind(defaults: defaults).rawValue,
            confirmationText: confirmation
        )
    }
}
