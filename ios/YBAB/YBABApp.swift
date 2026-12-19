import SwiftUI

@main
struct YBABApp: App {
    @StateObject private var store = AppStore()
    @StateObject private var live = LiveActivityManager.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(live)
                .preferredColorScheme(.dark)
                .task { await store.bootstrap() }
                .onReceive(NotificationCenter.default.publisher(for: .ybabLogsDidChange)) { _ in
                    Task { await store.handleExternalLogChange() }
                }
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        Group {
            if !store.isSignedIn {
                AuthView()
            } else if !store.familyReady && !store.busy && !store.isDemo {
                FamilySetupView()
            } else {
                MainTabView()
            }
        }
        .background(YBABTheme.night.ignoresSafeArea())
    }
}
