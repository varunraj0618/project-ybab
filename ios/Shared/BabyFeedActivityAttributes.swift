import ActivityKit
import Foundation

/// Shared by the main app and the widget extension (compiled into both targets).
/// Live Activities started with `Activity.request` do not need App Groups or push entitlements.
struct BabyFeedActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var mode: String
        var lastFeedDate: Date?
        var lastFeedType: String
        var lastFeedDetail: String
        var activeFeedStartedAt: Date?
        var activeFeedLabel: String
        var babyName: String
        var presetAmountsMl: [Double]
        var volumeUnit: String
        var selectedMilkType: String
        var confirmationText: String
        var activeSleepStartedAt: Date?
        var activeSleepLabel: String

        init(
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
            confirmationText: String = "",
            activeSleepStartedAt: Date? = nil,
            activeSleepLabel: String = ""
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
            self.activeSleepStartedAt = activeSleepStartedAt
            self.activeSleepLabel = activeSleepLabel
        }

        init(from decoder: Decoder) throws {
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
            activeSleepStartedAt = try c.decodeIfPresent(Date.self, forKey: .activeSleepStartedAt)
            activeSleepLabel = try c.decodeIfPresent(String.self, forKey: .activeSleepLabel) ?? ""
        }

        var isActiveFeed: Bool { mode == "activeFeed" }
        var isActiveSleep: Bool { mode == "activeSleep" || activeSleepStartedAt != nil }

        var unit: VolumeUnit { volumeUnit == VolumeUnit.oz.rawValue ? .oz : .ml }

        var milkKind: BottleMilkKind {
            BottleMilkKind(rawValue: selectedMilkType) ?? .breastMilk
        }

        var presetPillLabels: [String] {
            presetAmountsMl.map { "+\(TrackerMath.compactQuantity($0, unit: unit))" }
        }
    }

    var babyName: String

    init(babyName: String) {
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
        activeSleepStart: Date? = nil,
        activeSleepLabel: String? = nil,
        defaults: UserDefaults = .standard
    ) -> BabyFeedActivityAttributes.ContentState {
        let unit = FeedPresetStore.savedUnit(defaults: defaults)
        let sleep = activeSleepStart ?? TrackerRuntimeStore.activeSleep(defaults: defaults)?.start
        let sleepLabel = activeSleepLabel ?? TrackerRuntimeStore.activeSleep(defaults: defaults).map { $0.type == "night" ? "Night sleep" : "Nap" }
        let mode: String
        if sleep != nil { mode = "activeSleep" }
        else if activeStart != nil { mode = "activeFeed" }
        else { mode = "sinceLastFeed" }
        return BabyFeedActivityAttributes.ContentState(
            mode: mode,
            lastFeedDate: lastFeedDate,
            lastFeedType: lastFeedType,
            lastFeedDetail: lastFeedDetail,
            activeFeedStartedAt: activeStart,
            activeFeedLabel: activeLabel ?? "",
            babyName: babyName,
            presetAmountsMl: FeedPresetStore.presetsMl(unit: unit, defaults: defaults),
            volumeUnit: unit.rawValue,
            selectedMilkType: FeedPresetStore.defaultMilkKind(defaults: defaults).rawValue,
            confirmationText: confirmation,
            activeSleepStartedAt: sleep,
            activeSleepLabel: sleepLabel ?? ""
        )
    }
}
