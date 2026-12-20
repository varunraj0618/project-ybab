import SwiftUI

struct AuthView: View {
    @EnvironmentObject var store: AppStore
    @State private var email = ""
    @State private var password = ""
    @State private var isSignup = false
    @State private var confirmMessage: String?
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Little Bean").font(.caption.weight(.semibold)).foregroundStyle(YBABTheme.mist)
                    Text(isSignup ? "Create your family account" : "Welcome back")
                        .font(.largeTitle.bold()).foregroundStyle(YBABTheme.ivory)
                    Text("Project YBAB · little moments, big beginnings")
                        .font(.footnote).foregroundStyle(YBABTheme.lavender)
                    Text("Sign in with your family email and password. Partners share live data; friends create their own isolated family.")
                        .foregroundStyle(YBABTheme.mist)
                    if !SupabaseConfig.isConfigured {
                        Text("Add the Supabase anon key in Settings before signing in. The project URL is already filled in.")
                            .font(.footnote).foregroundStyle(YBABTheme.honey)
                    }
                    if let error = store.error { Text(error).foregroundStyle(YBABTheme.rose) }
                    if let confirmMessage { Text(confirmMessage).foregroundStyle(YBABTheme.mint) }
                    TextField("Email", text: $email)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.emailAddress)
                        .padding().background(YBABTheme.night2).clipShape(RoundedRectangle(cornerRadius: 16))
                    SecureField("Password (8+ characters)", text: $password)
                        .padding().background(YBABTheme.night2).clipShape(RoundedRectangle(cornerRadius: 16))
                    Button(store.busy ? "Please wait…" : (isSignup ? "Create account" : "Sign in")) {
                        Task {
                            if isSignup {
                                let needs = await store.signUp(email: email, password: password)
                                if needs { confirmMessage = "Check your email to confirm the account, then sign in with your password." }
                            } else {
                                await store.signIn(email: email, password: password)
                            }
                        }
                    }
                    .buttonStyle(PrimaryButton())
                    .disabled(store.busy)
                    Button(isSignup ? "Already have an account? Sign in" : "New here? Create a family account") {
                        isSignup.toggle()
                    }
                    .foregroundStyle(YBABTheme.lavender)
                    Button("Explore Demo Mode") { store.enterDemo() }
                        .buttonStyle(PrimaryButton())
                    Text("Demo Mode keeps a fictional Little Bean family on this device so every tab works before you sign in.")
                        .font(.footnote).foregroundStyle(YBABTheme.mist)
                    Button("Supabase settings") { showSettings = true }
                        .foregroundStyle(YBABTheme.mist)
                }
                .padding(20)
                .liquidGlassCard()
                .padding()
            }
            .background(YBABTheme.night.ignoresSafeArea())
            .sheet(isPresented: $showSettings) { SettingsView() }
        }
    }
}

struct FamilySetupView: View {
    @EnvironmentObject var store: AppStore
    @State private var displayName = ""
    @State private var role = "Dad"
    @State private var familyName = ""
    @State private var baby = ""
    @State private var dob = Date()
    @State private var due = Date()
    @State private var hasDue = false
    @State private var useCorrected = false
    @State private var invite = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Join your partner") {
                    TextField("Invitation token from the Family link", text: $invite)
                    Button("Join family") {
                        Task { await store.acceptInvite(token: invite.trimmingCharacters(in: .whitespaces), displayName: displayName.isEmpty ? "Parent" : displayName, role: role) }
                    }
                }
                Section("Or create a family") {
                    TextField("Your name", text: $displayName)
                    Picker("Role", selection: $role) {
                        ForEach(["Dad", "Mom", "Guardian", "Caregiver"], id: \.self) { Text($0) }
                    }
                    TextField("Family name", text: $familyName)
                    TextField("Baby nickname", text: $baby)
                    DatePicker("Date of birth", selection: $dob, displayedComponents: .date)
                    Toggle("Born early — add due date", isOn: $hasDue)
                    if hasDue {
                        DatePicker("Due date", selection: $due, displayedComponents: .date)
                        Toggle("Use corrected age for weekly chapters", isOn: $useCorrected)
                    }
                    Button("Create family") {
                        Task {
                            await store.createFamily(
                                displayName: displayName, role: role, familyName: familyName, babyNickname: baby,
                                dob: AgeMath.isoDate(dob),
                                dueDate: hasDue ? AgeMath.isoDate(due) : nil,
                                useCorrectedAge: hasDue && useCorrected
                            )
                        }
                    }
                }
                if let error = store.error { Text(error).foregroundStyle(YBABTheme.rose) }
                Button("Sign out", role: .destructive) { store.signOut() }
            }
            .scrollContentBackground(.hidden)
            .background(YBABTheme.night)
            .navigationTitle("Your family")
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    @State private var url = SupabaseConfig.url
    @State private var key = SupabaseConfig.anonKey

    var body: some View {
        NavigationStack {
            Form {
                Section("Supabase") {
                    TextField("Project URL", text: $url).textInputAutocapitalization(.never)
                    TextField("Anon / publishable key", text: $key).textInputAutocapitalization(.never)
                    Button("Save configuration") { SupabaseConfig.save(url: url, anonKey: key) }
                    Text("Use the public project URL and anon key. Never paste the service-role key.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } }
        }
    }
}

struct PrimaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(YBABTheme.lavender)
            .foregroundStyle(YBABTheme.night)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}
