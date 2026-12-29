import SwiftUI

/// Connects this iPhone to the family's logs with a family code, so two parents see the same entries.
struct FamilyView: View {
    enum Mode { case start, manage }
    let mode: Mode
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var code = ""
    @State private var busy = false
    @State private var error = ""
    @State private var copied = false
    @State private var confirmSwitch = false
    @State private var pending = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(mode == .start ? "Little Bean" : "Family code").font(.system(size: 34, weight: .heavy, design: .rounded))
                if mode == .manage, let fam = model.familyKey {
                    let key = LBConfig.code(family: fam)
                    Text("Anyone with this code sees and adds to your logs. Share it only with your partner.").font(.system(.body, design: .rounded))
                    Text(key).font(.system(.body, design: .monospaced)).textSelection(.enabled).padding(14).frame(maxWidth: .infinity, alignment: .leading).background(Color.lbCard, in: RoundedRectangle(cornerRadius: 18))
                    HStack {
                        Button(copied ? "Copied" : "Copy code") { UIPasteboard.general.string = key; copied = true }.buttonStyle(Pill(primary: true))
                        ShareLink(item: key) { Text("Share") }.buttonStyle(Pill(primary: false))
                    }
                    Divider().padding(.vertical, 6)
                    Text("Join a different family").font(.system(.headline, design: .rounded))
                } else {
                    Text("Enter your setup code, or the family code from the other parent's iPhone, or start a new family.").font(.system(.body, design: .rounded))
                }
                TextField("Setup or family code", text: $code).font(.system(.body, design: .monospaced)).textInputAutocapitalization(.never).autocorrectionDisabled()
                    .padding(14).background(Color.lbCard, in: RoundedRectangle(cornerRadius: 18))
                Button(busy ? "Checking…" : "Join") { Task { await join() } }.buttonStyle(Pill(primary: true)).disabled(busy || !(LBConfig.isSetupCode(code) || LBConfig.split(code: code).family.count >= 32))
                if mode == .start && !LBConfig.supabaseKey.isEmpty {
                    Button("Start a new family") { Task { await start() } }.buttonStyle(Pill(primary: false)).disabled(busy)
                }
                if !error.isEmpty { Text(error).foregroundStyle(.red).font(.system(.subheadline, design: .rounded)) }
                if mode == .manage { Button("Close") { dismiss() }.buttonStyle(Pill(primary: false)) }
            }
            .foregroundStyle(Color.lbInk)
            .padding(24)
        }
        .background(Color.lbGround.ignoresSafeArea())
        .confirmationDialog("Switch to this family? This iPhone will show that family's logs instead.", isPresented: $confirmSwitch, titleVisibility: .visible) {
            Button("Switch") { Task { await model.use(key: pending); dismiss() } }
        }
    }

    private func join() async {
        let raw = code.trimmingCharacters(in: .whitespacesAndNewlines)
        busy = true; error = ""
        var key: String? = nil
        if LBConfig.isSetupCode(raw) {
            let fresh = LBStore.newFamilyKey()
            if await LBStore.shared.claim(raw, key: fresh) { key = LBConfig.code(family: fresh) }
        } else if await LBStore.shared.familyExists(raw) {
            key = raw
        }
        busy = false
        guard let key else { error = "That code wasn't found or was already used. Check it, and that you're online."; return }
        pending = key
        if mode == .manage { confirmSwitch = true } else { await model.use(key: key) }
    }

    private func start() async {
        busy = true; error = ""
        let key = LBStore.newFamilyKey()
        let ok = await LBStore.shared.createFamily(key)
        busy = false
        guard ok else { error = "Couldn't reach the server. Check that you're online and try again."; return }
        await model.use(key: key)
    }
}

struct Pill: ButtonStyle {
    let primary: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(.headline, design: .rounded))
            .padding(.horizontal, 20).frame(minHeight: 48)
            .foregroundStyle(primary ? Color.lbGround : Color.lbInk)
            .background(primary ? Color.lbInk : Color.lbCard, in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}
