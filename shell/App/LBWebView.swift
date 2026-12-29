import SwiftUI
import WebKit
import UniformTypeIdentifiers

/// Shows the Little Bean page from the app's own copy of its files, with the bridge to storage and the on-device model.
struct LBWebView: UIViewRepresentable {
    let familyKey: String
    let onFamily: () -> Void
    let phase: ScenePhase

    func makeCoordinator() -> Coordinator { Coordinator(onFamily: onFamily) }

    func makeUIView(context: Context) -> WKWebView {
        let c = context.coordinator
        let config = WKWebViewConfiguration()
        config.setURLSchemeHandler(BundleSchemeHandler(), forURLScheme: BundleSchemeHandler.scheme)
        config.allowsInlineMediaPlayback = true
        let ucc = WKUserContentController()
        ucc.add(c, name: "lb")
        // The boot script is filled once the stored documents are read; until then the page waits for it.
        config.userContentController = ucc
        let web = WKWebView(frame: .zero, configuration: config)
        web.isOpaque = false
        web.backgroundColor = UIColor(Color.lbGround)
        web.scrollView.backgroundColor = UIColor(Color.lbGround)
        web.underPageBackgroundColor = UIColor(Color.lbGround)
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.navigationDelegate = c
        web.uiDelegate = c
        if #available(iOS 16.4, *) { web.isInspectable = true }
        c.web = web
        Task { await c.boot(ucc: ucc) }
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        context.coordinator.setActive(phase == .active)
    }

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate {
        weak var web: WKWebView?
        let onFamily: () -> Void
        private var known: [String: [String: Any]] = [:]
        private var timer: Timer?
        private var active = true
        private var booted = false
        private var readySent = false
        private var syncing = false
        private var pushSoon: Task<Void, Never>?
        private var asks: [String: Task<Void, Never>] = [:]

        init(onFamily: @escaping () -> Void) { self.onFamily = onFamily }

        @MainActor
        func boot(ucc: WKUserContentController) async {
            let docs = await LBStore.shared.snapshot()
            let ready = await LBStore.shared.pulledOnce
            known = docs
            let boot: [String: Any] = ["docs": docs, "ready": ready, "ai": OnDeviceAI.available]
            let json = (try? JSONSerialization.data(withJSONObject: boot)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
            ucc.addUserScript(WKUserScript(source: "window.__LB_BOOT=\(json);", injectionTime: .atDocumentStart, forMainFrameOnly: true))
            if let url = Bundle.main.url(forResource: "claude-shim", withExtension: "js", subdirectory: "web"), let src = try? String(contentsOf: url, encoding: .utf8) {
                ucc.addUserScript(WKUserScript(source: src, injectionTime: .atDocumentStart, forMainFrameOnly: true))
            }
            readySent = ready
            booted = true
            web?.load(URLRequest(url: URL(string: "\(BundleSchemeHandler.scheme)://app/index.html")!))
            startTimer()
            tick()
        }

        func setActive(_ on: Bool) {
            guard on != active else { return }
            active = on
            if on { startTimer(); tick() } else { timer?.invalidate(); timer = nil; Task { await LBAlert.reschedule() } }
        }

        private func startTimer() {
            timer?.invalidate()
            timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in self?.tick() }
        }

        /// Syncs, then hands the page whatever changed on the server or on the widget.
        func tick() {
            guard booted, !syncing else { return }
            syncing = true
            Task { @MainActor in
                _ = await LBStore.shared.sync()
                let docs = await LBStore.shared.snapshot()
                let ready = await LBStore.shared.pulledOnce
                var changes: [[String: Any]] = []
                for (p, d) in docs where known[p] == nil || !NSDictionary(dictionary: known[p]!).isEqual(to: d) {
                    changes.append(["path": p, "data": d])
                }
                for p in known.keys where docs[p] == nil { changes.append(["path": p, "data": NSNull()]) }
                known = docs
                let nowReady = ready && !readySent
                if !changes.isEmpty || nowReady {
                    readySent = readySent || ready
                    if let d = try? JSONSerialization.data(withJSONObject: changes), let s = String(data: d, encoding: .utf8) {
                        _ = try? await web?.evaluateJavaScript("window.__lbApply&&window.__lbApply(\(s),\(ready ? "true" : "false"))")
                    }
                }
                syncing = false
            }
        }

        func userContentController(_ ucc: WKUserContentController, didReceive message: WKScriptMessage) {
            guard let m = message.body as? [String: Any], let op = m["op"] as? String else { return }
            switch op {
            case "set", "del":
                guard let path = m["path"] as? String, let coll = m["coll"] as? String else { return }
                let data = m["data"] as? [String: Any]
                if let data { known[path] = data } else { known.removeValue(forKey: path) }
                Task {
                    await LBStore.shared.set(path, coll: coll, data: data)
                    if path.hasPrefix("months/") || path.hasPrefix("live/") || path == "settings/main" { await LBAlert.reschedule() }
                }
                pushSoon?.cancel()
                pushSoon = Task { @MainActor in try? await Task.sleep(nanoseconds: 600_000_000); if !Task.isCancelled { self.tick() } }
            case "ai":
                guard let id = m["id"] as? String else { return }
                let input = m["input"] as? [[String: Any]] ?? []
                asks[id] = Task { @MainActor in await self.answer(id: id, input: input) }
            case "aiCancel":
                if let id = m["id"] as? String { asks[id]?.cancel(); asks.removeValue(forKey: id) }
            case "family":
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                onFamily()
            default: break
            }
        }

        @MainActor
        private func answer(id: String, input: [[String: Any]]) async {
            var last = Date.distantPast
            do {
                let text = try await OnDeviceAI.answer(input) { partial in
                    let now = Date(); guard now.timeIntervalSince(last) > 0.09 else { return }; last = now
                    Task { @MainActor in self.reply(id, ["text": partial]) }
                }
                reply(id, ["text": text, "done": true])
            } catch is CancellationError {
            } catch {
                reply(id, ["error": (error as? OnDeviceAI.Failure)?.code ?? "unavailable"])
            }
            asks.removeValue(forKey: id)
        }

        @MainActor
        private func reply(_ id: String, _ msg: [String: Any]) {
            guard let d = try? JSONSerialization.data(withJSONObject: msg), let s = String(data: d, encoding: .utf8),
                  let idj = try? JSONSerialization.data(withJSONObject: [id]), let ids = String(data: idj, encoding: .utf8) else { return }
            web?.evaluateJavaScript("window.__lbAI&&window.__lbAI(\(ids)[0],\(s))")
        }

        // Links to outside pages, such as a lesson's sources, open in Safari.
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = action.request.url else { return decisionHandler(.cancel) }
            if url.scheme == BundleSchemeHandler.scheme || url.scheme == "about" { return decisionHandler(.allow) }
            if action.targetFrame?.isMainFrame == false, url.scheme == "https" { return decisionHandler(.allow) }
            if url.scheme == "https" || url.scheme == "http" || url.scheme == "tel" || url.scheme == "mailto" { UIApplication.shared.open(url) }
            decisionHandler(.cancel)
        }

        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = action.request.url, url.scheme == "https" || url.scheme == "http" { UIApplication.shared.open(url) }
            return nil
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { webView.reload() }
    }
}

/// Serves the page's files from the app bundle, so the page can fetch its own content.json and pictures.
final class BundleSchemeHandler: NSObject, WKURLSchemeHandler {
    static let scheme = "littlebean"
    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url, let base = Bundle.main.resourceURL?.appendingPathComponent("web") else { return task.didFailWithError(URLError(.badURL)) }
        var rel = url.path
        if rel.hasPrefix("/") { rel.removeFirst() }
        if rel.isEmpty { rel = "index.html" }
        let file = base.appendingPathComponent(rel).standardizedFileURL
        guard file.path.hasPrefix(base.standardizedFileURL.path), let data = try? Data(contentsOf: file) else {
            return task.didFailWithError(URLError(.fileDoesNotExist))
        }
        let mime = UTType(filenameExtension: file.pathExtension)?.preferredMIMEType ?? "application/octet-stream"
        let resp = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": mime + (mime.hasPrefix("text") || mime.contains("json") || mime.contains("javascript") ? "; charset=utf-8" : ""), "Cache-Control": "no-cache"])!
        task.didReceive(resp)
        task.didReceive(data)
        task.didFinish()
    }
    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}
}
