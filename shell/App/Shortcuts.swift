import AppIntents

/// Siri and Shortcuts phrases. Each logs without opening the app.
struct LBShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: LogBottleIntent(), phrases: ["Log a feed in \(.applicationName)", "Log a bottle in \(.applicationName)", "Log feed with \(.applicationName)"], shortTitle: "Log a bottle", systemImageName: "waterbottle")
        AppShortcut(intent: LogPumpIntent(), phrases: ["Log a pump in \(.applicationName)", "Log pumped milk in \(.applicationName)"], shortTitle: "Log pumped milk", systemImageName: "drop.halffull")
        AppShortcut(intent: LogDiaperIntent(), phrases: ["Log a diaper in \(.applicationName)", "Log a \(\.$type) diaper in \(.applicationName)"], shortTitle: "Log a diaper", systemImageName: "figure.child")
    }
}
