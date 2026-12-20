import SwiftUI

struct ReminderSettingsCard: View {
    @EnvironmentObject var store: AppStore
    @State private var settings = ReminderSettings.load()
    @State private var vitaminTime = Date()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Local reminders").font(.headline).foregroundStyle(YBABTheme.ivory)
            Text("Optional alerts stay on this iPhone with local notifications. Little Bean does not use push servers, CloudKit, or App Groups.")
                .font(.caption).foregroundStyle(YBABTheme.mist)
            Toggle("Daily Vitamin D drop", isOn: $settings.vitaminDEnabled)
            if settings.vitaminDEnabled {
                DatePicker("Vitamin D time", selection: $vitaminTime, displayedComponents: .hourAndMinute)
            }
            Toggle("Next feed reminder", isOn: $settings.nextFeedEnabled)
            if settings.nextFeedEnabled {
                Stepper("Remind \(Int(settings.nextFeedHours))h after last feed", value: $settings.nextFeedHours, in: 1...8, step: 1)
            }
            Toggle("Next ideal nap window", isOn: $settings.napWindowEnabled)
            if settings.napWindowEnabled {
                Stepper("Remind \(settings.napLeadMinutes) min before the window", value: $settings.napLeadMinutes, in: 0...45, step: 5)
            }
            Button("Save reminders") {
                Task { await save() }
            }
            .buttonStyle(PrimaryButton())
        }
        .liquidGlassCard()
        .onAppear(perform: hydrate)
        .onChange(of: vitaminTime) { _, date in
            let comps = Calendar.current.dateComponents([.hour, .minute], from: date)
            settings.vitaminDHour = comps.hour ?? 9
            settings.vitaminDMinute = comps.minute ?? 0
        }
    }

    private func hydrate() {
        settings = ReminderSettings.load()
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        comps.hour = settings.vitaminDHour
        comps.minute = settings.vitaminDMinute
        vitaminTime = Calendar.current.date(from: comps) ?? Date()
    }

    private func save() async {
        if settings.vitaminDEnabled || settings.nextFeedEnabled || settings.napWindowEnabled {
            _ = await LocalReminderCenter.requestAuthorization()
        }
        settings.save()
        await store.rescheduleReminders()
    }
}
