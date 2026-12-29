import SwiftUI
import UserNotifications

extension Color {
    /// The page's own ground: peach by day, deep purple at night.
    static let lbGround = Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0x2B/255, green: 0x14/255, blue: 0x57/255, alpha: 1) : UIColor(red: 1, green: 0xDC/255, blue: 0xCB/255, alpha: 1) })
    static let lbInk = Color(UIColor { $0.userInterfaceStyle == .dark ? .white : UIColor(red: 0x35/255, green: 0x16/255, blue: 0x4A/255, alpha: 1) })
    static let lbCard = Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0x43/255, green: 0x26/255, blue: 0x79/255, alpha: 1) : .white })
}

@main
struct LittleBeanApp: App {
    @StateObject private var model = AppModel()
    var body: some Scene {
        WindowGroup {
            RootView().environmentObject(model)
        }
    }
}

@MainActor
final class AppModel: ObservableObject {
    @Published var familyKey: String?
    @Published var loaded = false
    @Published var showFamily = false

    init() {
        Task {
            let key = await LBStore.shared.familyKey()
            self.familyKey = key
            self.loaded = true
            _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
            await LBAlert.reschedule()
        }
    }

    func use(key code: String) async {
        await LBStore.shared.setFamilyKey(code)
        familyKey = await LBStore.shared.familyKey()
    }
}

struct RootView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.scenePhase) private var phase
    var body: some View {
        ZStack {
            Color.lbGround.ignoresSafeArea()
            if !model.loaded {
                ProgressView()
            } else if let key = model.familyKey {
                LBWebView(familyKey: key, onFamily: { model.showFamily = true }, phase: phase)
                    .id(key)
            } else {
                FamilyView(mode: .start)
            }
        }
        .sheet(isPresented: $model.showFamily) { FamilyView(mode: .manage).environmentObject(model) }
    }
}
