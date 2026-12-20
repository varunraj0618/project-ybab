import AppIntents
import Foundation

@available(iOS 17.0, *)
struct LogPresetFeedIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Log preset feed"
    static var description = IntentDescription("Logs a preset bottle amount from the Live Activity.")
    static var isDiscoverable = false
    static var openAppWhenRun = false

    @Parameter(title: "Amount (mL)")
    var amountMl: Double

    init() {
        amountMl = 90
    }

    init(amountMl: Double) {
        self.amountMl = amountMl
    }

    func perform() async throws -> some IntentResult {
        _ = await IntentLogService.logPresetFeed(amountMl: amountMl)
        return .result()
    }
}

@available(iOS 17.0, *)
struct ToggleBottleMilkIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Toggle bottle milk type"
    static var isDiscoverable = false
    static var openAppWhenRun = false

    init() {}

    func perform() async throws -> some IntentResult {
        _ = await IntentLogService.toggleMilkType()
        return .result()
    }
}

@available(iOS 17.0, *)
@available(iOS 17.0, *)
struct StartSleepLiveIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Start sleep"
    static var isDiscoverable = false
    static var openAppWhenRun = false

    init() {}

    func perform() async throws -> some IntentResult {
        _ = await IntentLogService.startSleep(typeRaw: "nap")
        return .result()
    }
}

@available(iOS 17.0, *)
struct EndSleepLiveIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "End sleep"
    static var isDiscoverable = false
    static var openAppWhenRun = false

    init() {}

    func perform() async throws -> some IntentResult {
        _ = await IntentLogService.endSleep()
        return .result()
    }
}

@available(iOS 17.0, *)
struct ToggleNursingIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Start or stop nursing"
    static var isDiscoverable = false
    static var openAppWhenRun = false

    init() {}

    func perform() async throws -> some IntentResult {
        _ = await IntentLogService.toggleNursing()
        return .result()
    }
}
