import ActivityKit
import Foundation

@MainActor
final class LiveActivityManager: ObservableObject {
    static let shared = LiveActivityManager()
    @Published var enabled: Bool {
        didSet { UserDefaults.standard.set(enabled, forKey: "ybab.liveActivities") }
    }

    private init() {
        if UserDefaults.standard.object(forKey: "ybab.liveActivities") == nil {
            enabled = true
        } else {
            enabled = UserDefaults.standard.bool(forKey: "ybab.liveActivities")
        }
    }

    var isSupported: Bool {
        if #available(iOS 16.2, *) {
            return ActivityAuthorizationInfo().areActivitiesEnabled
        }
        return false
    }

    func sync(babyName: String, lastFeed: FeedLog?, unit: VolumeUnit, activeStart: Date?, activeLabel: String?, activeSleepStart: Date? = nil, activeSleepLabel: String? = nil) async {
        guard enabled else {
            await endAll()
            return
        }
        guard #available(iOS 16.2, *) else { return }
        if let lastFeed {
            TrackerRuntimeStore.persistLastFeed(
                at: lastFeed.startedAt,
                type: lastFeed.feedType.shortLabel,
                detail: TrackerMath.detail(for: lastFeed, unit: unit),
                confirmation: ""
            )
        }
        let state = LiveActivityStateFactory.make(
            babyName: babyName,
            lastFeedDate: lastFeed?.startedAt,
            lastFeedType: lastFeed?.feedType.shortLabel ?? "Feed",
            lastFeedDetail: lastFeed.map { TrackerMath.detail(for: $0, unit: unit) } ?? "No feeds yet",
            activeStart: activeStart,
            activeLabel: activeLabel,
            confirmation: "",
            activeSleepStart: activeSleepStart,
            activeSleepLabel: activeSleepLabel
        )
        let attributes = BabyFeedActivityAttributes(babyName: babyName)
        if let current = Activity<BabyFeedActivityAttributes>.activities.first {
            await current.update(ActivityContent(state: state, staleDate: nil))
        } else if lastFeed != nil || activeStart != nil || activeSleepStart != nil {
            do {
                _ = try Activity.request(attributes: attributes, content: ActivityContent(state: state, staleDate: nil), pushType: nil)
            } catch {
                // Free Apple IDs can still start local Live Activities; ignore if the user disabled them.
            }
        }
    }

    func startManual(babyName: String, lastFeed: FeedLog?, unit: VolumeUnit) async {
        enabled = true
        await sync(babyName: babyName, lastFeed: lastFeed, unit: unit, activeStart: nil, activeLabel: nil)
        if #available(iOS 16.2, *), Activity<BabyFeedActivityAttributes>.activities.isEmpty {
            let state = LiveActivityStateFactory.make(
                babyName: babyName,
                lastFeedDate: lastFeed?.startedAt ?? Date(),
                lastFeedType: lastFeed?.feedType.shortLabel ?? "Feed",
                lastFeedDetail: lastFeed.map { TrackerMath.detail(for: $0, unit: unit) } ?? "Waiting for the first feed",
                activeStart: nil,
                activeLabel: nil
            )
            _ = try? Activity.request(attributes: BabyFeedActivityAttributes(babyName: babyName), content: ActivityContent(state: state, staleDate: nil), pushType: nil)
        }
    }

    func endAll() async {
        guard #available(iOS 16.2, *) else { return }
        for activity in Activity<BabyFeedActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}
