import SwiftUI

@main
struct LittleBeanApp: App {
    var body: some Scene {
        WindowGroup {
            BeanWebView()
                .ignoresSafeArea()
                .background(Color(uiColor: BeanViewController.background).ignoresSafeArea())
        }
    }
}

struct BeanWebView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> BeanViewController {
        BeanViewController(store: LogStore(file: LogStore.defaultFile))
    }

    func updateUIViewController(_ controller: BeanViewController, context: Context) {}
}
