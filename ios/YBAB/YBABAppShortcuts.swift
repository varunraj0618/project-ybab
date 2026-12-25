import AppIntents

struct YBABAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LogFeedIntent(),
            phrases: [
                "Log a feed in \(.applicationName)",
                "Log \(\.$feedType) in \(.applicationName)",
            ],
            shortTitle: "Log feed",
            systemImageName: "drop.fill"
        )
        AppShortcut(
            intent: StartNursingIntent(),
            phrases: [
                "Start a feed in \(.applicationName)",
                "Start a \(\.$side) feed in \(.applicationName)",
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
            ],
            shortTitle: "Log pump",
            systemImageName: "drop.circle"
        )
        AppShortcut(
            intent: StartSleepIntent(),
            phrases: [
                "Start sleep in \(.applicationName)",
                "Start a \(\.$sleepType) in \(.applicationName)",
            ],
            shortTitle: "Start sleep",
            systemImageName: "moon.zzz.fill"
        )
        AppShortcut(
            intent: EndSleepIntent(),
            phrases: [
                "End sleep in \(.applicationName)",
                "Stop sleep in \(.applicationName)",
            ],
            shortTitle: "End sleep",
            systemImageName: "moon.fill"
        )
        AppShortcut(
            intent: LogSolidFoodIntent(),
            phrases: [
                "Log a solid meal in \(.applicationName)",
                "Log first foods in \(.applicationName)",
            ],
            shortTitle: "Log solids",
            systemImageName: "carrot.fill"
        )
        AppShortcut(
            intent: StartTummyTimeIntent(),
            phrases: [
                "Start tummy time in \(.applicationName)",
                "Start tummy time timer in \(.applicationName)",
            ],
            shortTitle: "Start tummy time",
            systemImageName: "figure.child"
        )
        AppShortcut(
            intent: LogActivityIntent(),
            phrases: [
                "Log an activity in \(.applicationName)",
                "Log \(\.$activityType) in \(.applicationName)",
            ],
            shortTitle: "Log activity",
            systemImageName: "figure.walk"
        )
    }
}
