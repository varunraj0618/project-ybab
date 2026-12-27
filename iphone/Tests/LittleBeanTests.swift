import WebKit
import XCTest
@testable import LittleBean

final class LogStoreTests: XCTestCase {
    private let file = URL.temporaryDirectory.appending(path: "\(UUID().uuidString)/logs.json")
    private let bottle = "months/2026-01/events/a1"

    private func backup(_ docs: [String: Any], format: String = "little-bean") throws -> Data {
        try JSONSerialization.data(withJSONObject: ["format": format, "version": 1, "docs": docs])
    }

    func testEntriesSurviveARelaunch() throws {
        try LogStore(file: file).set(bottle, json: #"{"kind":"feed","t":1767225600123,"ml":90,"dur":null}"#)
        let doc = try XCTUnwrap(LogStore(file: file).load()[bottle])
        XCTAssertEqual(doc["t"] as? Int, 1_767_225_600_123)
        XCTAssertTrue(doc["dur"] is NSNull)
        try LogStore(file: file).delete(bottle)
        XCTAssertTrue(try LogStore(file: file).load().isEmpty)
    }

    func testImportAddsWithoutDuplicatingOrOverwriting() throws {
        let store = LogStore(file: file)
        try store.set(bottle, json: #"{"kind":"feed","ml":90}"#)
        try store.set("settings/main", json: #"{"name":"","dob":"","unit":"oz"}"#)
        let data = try backup([
            bottle: ["kind": "feed", "ml": 10],
            "months/2026-01/events/b2": ["kind": "diaper"],
            "live/pump": ["startedAt": 1],
            "settings/main": ["name": "Sample", "dob": "2026-01-01"],
        ])
        var result = try store.merge(data)
        XCTAssertEqual([result.added, result.kept], [1, 1])
        result = try store.merge(data)
        XCTAssertEqual([result.added, result.kept], [0, 2])
        let docs = try store.load()
        XCTAssertEqual(docs[bottle]?["ml"] as? Int, 90)
        XCTAssertEqual(docs["settings/main"]?["name"] as? String, "Sample")
        XCTAssertNil(docs["live/pump"])
    }

    func testBackupRestoresOnANewPhone() throws {
        let store = LogStore(file: file)
        try store.set(bottle, json: #"{"kind":"feed","ml":90}"#)
        let other = LogStore(file: URL.temporaryDirectory.appending(path: "\(UUID().uuidString)/logs.json"))
        XCTAssertEqual(try other.merge(store.export()).added, 1)
    }

    func testRejectsOtherFilesAndPaths() throws {
        let store = LogStore(file: file)
        XCTAssertThrowsError(try store.merge(Data("[]".utf8)))
        XCTAssertThrowsError(try store.merge(backup([:], format: "other")))
        XCTAssertThrowsError(try store.merge(backup(["../evil": [:]])))
        XCTAssertThrowsError(try store.set("months/x/events/1", json: "{}"))
    }

    func testDamagedFileIsNeverOverwritten() throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("{broken".utf8).write(to: file)
        XCTAssertThrowsError(try LogStore(file: file).load())
        XCTAssertThrowsError(try LogStore(file: file).set(bottle, json: "{}"))
        XCTAssertEqual(try Data(contentsOf: file), Data("{broken".utf8))
    }
}

/// Runs the real page in a real web view, against a store in a temporary folder.
@MainActor
final class PageTests: XCTestCase {
    private var window: UIWindow!

    private func open(_ store: LogStore) async throws -> WKWebView {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let controller = BeanViewController(store: store)
        window = UIWindow(windowScene: scene)
        window.rootViewController = controller
        window.makeKeyAndVisible()
        try await wait(controller.webView, for: "!!(window.LB && LB.S.got && window.LBX && LBX.weekMascot())")
        return controller.webView
    }

    private func wait(_ web: WKWebView, for script: String) async throws {
        for _ in 0..<150 {
            if (try? await web.evaluateJavaScript(script)) as? Bool == true { return }
            try await Task.sleep(for: .milliseconds(100))
        }
        XCTFail("Timed out waiting for: \(script)")
    }

    func testTappingAnAmountSavesItAndItIsThereNextLaunch() async throws {
        let file = URL.temporaryDirectory.appending(path: "\(UUID().uuidString)/logs.json")
        let web = try await open(LogStore(file: file))
        // The page enables its buttons one frame after the logs load.
        try await wait(web, for: "!!document.querySelector('#presetBtns [data-ml=\"90\"][aria-disabled=false]')")
        _ = try await web.evaluateJavaScript("LB.$('presetBtns').querySelector('[data-ml=\"90\"]').click(); true")
        try await wait(web, for: "document.querySelectorAll('#v_today .it').length === 1")

        let saved = try LogStore(file: file).load().filter { $0.key.hasPrefix("months/") }
        XCTAssertEqual(saved.count, 1)
        XCTAssertEqual(saved.first?.value["ml"] as? Int, 90)

        let again = try await open(LogStore(file: file))
        try await wait(again, for: "document.querySelectorAll('#v_today .it').length === 1")
    }

    func testBundledFilesLoadWithoutTheNetwork() async throws {
        let web = try await open(LogStore(file: URL.temporaryDirectory.appending(path: "\(UUID().uuidString)/logs.json")))
        try await wait(web, for: "document.fonts.check('16px Nunito') && [...document.fonts].some(f => f.status === 'loaded')")
        for tab in ["feeds", "history", "stages", "library", "journal"] {
            _ = try await web.evaluateJavaScript("location.hash = '\(tab)'; true")
            try await wait(web, for: "!document.getElementById('v_\(tab)').hidden && document.getElementById('v_\(tab)').innerText.length > 40")
        }
        try await wait(web, for: "document.getElementById('banner').hidden")
    }
}
