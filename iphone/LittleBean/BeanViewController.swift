import UIKit
import UniformTypeIdentifiers
import WebKit

/// Hosts the Little Bean page and answers its requests to save, import, export, alert and vibrate.
final class BeanViewController: UIViewController {
    /// Same colors as --bg in the page, so launch has no flash.
    static let background = UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 43 / 255, green: 20 / 255, blue: 87 / 255, alpha: 1)
            : UIColor(red: 255 / 255, green: 220 / 255, blue: 203 / 255, alpha: 1)
    }

    private(set) var webView: WKWebView!
    private let store: LogStore
    private let feedAlert = FeedAlert()
    private let tick = UISelectionFeedbackGenerator()
    private let tap = UIImpactFeedbackGenerator(style: .medium)
    private var pickerReply: ((Any?, String?) -> Void)?

    init(store: LogStore) {
        self.store = store
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func loadView() {
        let config = WKWebViewConfiguration()
        config.setURLSchemeHandler(BundleSchemeHandler(), forURLScheme: BundleSchemeHandler.scheme)
        config.userContentController.addScriptMessageHandler(self, contentWorld: .page, name: "bean")
        webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.isOpaque = false
        webView.backgroundColor = Self.background
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.showsVerticalScrollIndicator = false
        #if DEBUG
        webView.isInspectable = true
        #endif
        view = webView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        webView.load(URLRequest(url: BundleSchemeHandler.home))
    }

    private func pickBackup(reply: @escaping (Any?, String?) -> Void) {
        pickerReply?(#"{"cancelled":true}"#, nil)
        pickerReply = reply
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.json], asCopy: true)
        picker.delegate = self
        present(picker, animated: true)
    }

    private func shareBackup() throws {
        let day = Date.now.formatted(.iso8601.year().month().day())
        let file = URL.temporaryDirectory.appending(path: "Little Bean backup \(day).json")
        try store.export().write(to: file, options: .atomic)
        let sheet = UIActivityViewController(activityItems: [file], applicationActivities: nil)
        sheet.popoverPresentationController?.sourceView = view
        sheet.popoverPresentationController?.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
        present(sheet, animated: true)
    }
}

extension BeanViewController: WKScriptMessageHandlerWithReply {
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage, replyHandler: @escaping (Any?, String?) -> Void) {
        guard message.frameInfo.isMainFrame, message.frameInfo.securityOrigin.protocol == BundleSchemeHandler.scheme,
              let body = message.body as? [String: Any], let op = body["op"] as? String
        else { return replyHandler(nil, "Not allowed") }
        do {
            switch op {
            case "load":
                let json = try JSONSerialization.data(withJSONObject: store.load())
                return replyHandler(String(decoding: json, as: UTF8.self), nil)
            case "set":
                try store.set(body["path"] as? String ?? "", json: body["data"] as? String ?? "")
            case "delete":
                try store.delete(body["path"] as? String ?? "")
            case "alert":
                let at = (body["at"] as? NSNumber)?.doubleValue ?? 0
                let minutes = (body["minutes"] as? NSNumber)?.intValue ?? 0
                Task { await feedAlert.schedule(at: at > 0 ? Date(timeIntervalSince1970: at / 1000) : nil, minutes: minutes) }
            case "haptic":
                if body["strong"] as? Bool == true { tap.impactOccurred() } else { tick.selectionChanged() }
            case "import":
                return pickBackup(reply: replyHandler)
            case "export":
                try shareBackup()
            default:
                return replyHandler(nil, "Unknown request")
            }
            replyHandler(true, nil)
        } catch {
            replyHandler(nil, error.localizedDescription)
        }
    }
}

extension BeanViewController: UIDocumentPickerDelegate {
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        let reply = pickerReply
        pickerReply = nil
        do {
            guard let url = urls.first else { throw LogStore.Failure.notABackup }
            let result = try store.merge(Data(contentsOf: url))
            reply?(#"{"added":\#(result.added),"kept":\#(result.kept)}"#, nil)
        } catch {
            reply?(nil, error.localizedDescription)
        }
    }

    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        pickerReply?(#"{"cancelled":true}"#, nil)
        pickerReply = nil
    }
}

extension BeanViewController: WKNavigationDelegate, WKUIDelegate {
    /// Only the bundled page loads here. Resource links open in Safari.
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url, url.scheme != BundleSchemeHandler.scheme else { return decisionHandler(.allow) }
        if url.scheme == "https", action.navigationType == .linkActivated { UIApplication.shared.open(url) }
        decisionHandler(.cancel)
    }

    /// iOS can drop the page's process while the app is in the background.
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.load(URLRequest(url: BundleSchemeHandler.home))
    }
}
