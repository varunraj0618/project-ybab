import WidgetKit
import SwiftUI
import AppIntents

@available(iOS 18.0, *)
struct CareControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "LittleBeanCare", provider: Provider()) { value in
            ControlWidgetButton(action: ControlPressIntent()) {
                Label("Log baby care", systemImage: "figure.child")
                Text(value)
            }
        }
        .displayName("Log baby care")
        .description("Logs a feed. Press again within 10 seconds for pumped milk, a third time for a diaper.")
    }

    struct Provider: ControlValueProvider {
        var previewValue: String { "Fed 90 ml" }
        func currentValue() async throws -> String {
            let d = LBData(docs: await LBStore.shared.snapshot())
            guard let e = d.entries.last else { return "None yet" }
            return e.kind == .diaper ? "Diaper logged" : e.kind == .pump ? "Pumped " + e.amount : "Fed " + e.what
        }
    }
}

@main
struct LittleBeanWidgets: WidgetBundle {
    var body: some Widget {
        FeedWidget()
        if #available(iOS 18.0, *) { CareControl() }
    }
}
