import AppIntents

struct YBABAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LogFeedIntent(),
            phrases: [
                "Log a feed in \(.applicationName)",
                "Log \(\.$feedType) in \(.applicationName)",
                "Log \(\.$amount) \(\.$unit) of \(\.$feedType) in \(.applicationName)",
            ],
            shortTitle: "Log feed",
            systemImageName: "drop.fill"
        )
        AppShortcut(
            intent: StartNursingIntent(),
            phrases: [
                "Start a feed in \(.applicationName)",
                "Start a \(\.$side) feed in \(.applicationName)",
                "Start a \(\.$side) \(\.$feedType) feed in \(.applicationName)",
            ],
            shortTitle: "Start feed",
            systemImageName: "timer"
        )
        AppShortcut(
            intent: StopFeedTimerIntent(),
            phrases: [
                "Finish feed in \(.applicationName)",
                "Stop feed in \(.applicationName)",
            ],
            shortTitle: "Finish feed",
            systemImageName: "stop.circle"
        )
        AppShortcut(
            intent: LogDiaperIntent(),
            phrases: [
                "Log a diaper in \(.applicationName)",
                "Log a \(\.$diaperType) diaper in \(.applicationName)",
            ],
            shortTitle: "Log diaper",
            systemImageName: "heart.fill"
        )
        AppShortcut(
            intent: LogPumpIntent(),
            phrases: [
                "Log a pump session in \(.applicationName)",
                "Log a pump in \(.applicationName)",
                "Log \(\.$amount) \(\.$unit) pump in \(.applicationName)",
            ],
            shortTitle: "Log pump",
            systemImageName: "drop.circle"
        )
    }
}
