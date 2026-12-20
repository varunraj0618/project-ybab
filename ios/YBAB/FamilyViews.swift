import SwiftUI

struct FamilyScreen: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var live: LiveActivityManager
    @State private var displayName = ""
    @State private var role = "Dad"
    @State private var nickname = ""
    @State private var dob = Date()
    @State private var due = Date()
    @State private var hasDue = false
    @State private var useCorrected = false
    @State private var inviteEmail = ""
    @State private var inviteToken: String?
    @State private var url = SupabaseConfig.url
    @State private var key = SupabaseConfig.anonKey
    @State private var feature = "Tracker"
    @State private var rating = 5
    @State private var feedback = ""
    @State private var bug = ""
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            AdaptiveWidthReader { wide, _ in
                ScrollView {
                    LazyVGrid(columns: wide ? AdaptiveLayout.cardGrid : [GridItem(.flexible())], spacing: 16) {
                        parentsCard
                        inviteCard
                        activityCard
                        profileCard
                        babyCard
                        settingsCard
                        ReminderSettingsCard()
                        SiriPresetsCard()
                        privacyCard
                        feedbackCard
                        dataCard
                    }
                    .padding()
                    .padding(.bottom, 88)
                }
            }
            .ybabScreen()
            .navigationTitle("Family")
            .refreshable { await store.refresh() }
            .onAppear(perform: hydrate)
            .alert("Delete family data?", isPresented: $confirmDelete) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) { Task { await store.deleteFamilyData(); if !store.isDemo { store.signOut() } } }
            } message: {
                Text("This removes the family workspace for the owner, or leaves the family if you are the co-parent.")
            }
        }
    }

    private var parentsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(store.family?.name ?? "Family").font(.headline).foregroundStyle(YBABTheme.ivory)
            if store.isDemo {
                Text("Little Bean Demo Mode · switch which fictional parent is using the app")
                    .font(.caption).foregroundStyle(YBABTheme.honey)
                HStack {
                    Button("Alex") { store.switchDemoParent(false) }
                    Button("Sam") { store.switchDemoParent(true) }
                }
            }
            ForEach(store.members) { member in
                HStack {
                    Text(member.displayName.prefix(1)).frame(width: 36, height: 36)
                        .background(YBABTheme.lavender.opacity(0.3)).clipShape(Circle())
                    VStack(alignment: .leading) {
                        Text(member.displayName + (member.userId == store.profile?.id ? " (you)" : "")).foregroundStyle(YBABTheme.ivory)
                        Text("\(member.role) · \(member.memberRole == "owner" ? "Owner" : "Co-parent")").font(.caption).foregroundStyle(YBABTheme.mist)
                    }
                    Spacer()
                }
            }
        }
        .liquidGlassCard()
    }

    private var inviteCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Invite your partner").font(.headline).foregroundStyle(YBABTheme.ivory)
            Text("Your partner joins as a co-parent with equal access. Tokens expire in 72 hours and work once. Friends who create their own account get an isolated family.")
                .font(.caption).foregroundStyle(YBABTheme.mist)
            if store.members.count >= 2 {
                Text("Both parents are here.").foregroundStyle(YBABTheme.mint)
            } else {
                TextField("Partner email (optional)", text: $inviteEmail).textInputAutocapitalization(.never)
                Button("Create invitation token") {
                    Task { inviteToken = await store.createInvite(email: inviteEmail) }
                }
                .buttonStyle(PrimaryButton())
                if let inviteToken {
                    Text(inviteToken).font(.footnote).textSelection(.enabled).foregroundStyle(YBABTheme.lavender)
                    Text("Share this token. Your partner signs in, then pastes it on the Join screen.")
                        .font(.caption).foregroundStyle(YBABTheme.mist)
                }
                ForEach(store.invitations.filter { $0.acceptedAt == nil && $0.revokedAt == nil && $0.expiresAt > Date() }) { invite in
                    HStack {
                        Text("Open invite · expires \(invite.expiresAt.formatted(date: .abbreviated, time: .omitted))")
                            .font(.caption).foregroundStyle(YBABTheme.mist)
                        Spacer()
                        Button("Revoke") { Task { await store.revokeInvite(invite.id) } }.foregroundStyle(YBABTheme.rose)
                    }
                }
            }
        }
        .liquidGlassCard()
    }

    private var activityCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Recent family activity").font(.headline).foregroundStyle(YBABTheme.ivory)
            if store.events.isEmpty {
                Text("Completed activities, lessons and memories appear here for both parents.")
                    .font(.caption).foregroundStyle(YBABTheme.mist)
            } else {
                ForEach(store.events.prefix(12)) { event in
                    VStack(alignment: .leading) {
                        Text(event.summary).foregroundStyle(YBABTheme.ivory)
                        Text(AgeMath.relativeTime(event.createdAt)).font(.caption).foregroundStyle(YBABTheme.mist)
                    }
                }
            }
        }
        .liquidGlassCard()
    }

    private var profileCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Your profile").font(.headline).foregroundStyle(YBABTheme.ivory)
            if let email = store.session?.email { Text(email).font(.caption).foregroundStyle(YBABTheme.mist) }
            TextField("Display name", text: $displayName)
            Picker("Role", selection: $role) {
                ForEach(["Dad", "Mom", "Guardian", "Caregiver"], id: \.self) { Text($0) }
            }
            Button("Save profile") { Task { await store.updateProfile(displayName: displayName, role: role) } }
        }
        .liquidGlassCard()
    }

    private var babyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Baby profile").font(.headline).foregroundStyle(YBABTheme.ivory)
            TextField("Nickname", text: $nickname)
            DatePicker("Date of birth", selection: $dob, displayedComponents: .date)
            Toggle("Born early — add due date", isOn: $hasDue)
            if hasDue {
                DatePicker("Due date", selection: $due, displayedComponents: .date)
                Toggle("Use corrected age", isOn: $useCorrected)
            }
            Button("Save baby profile") {
                Task {
                    await store.updateBaby(
                        nickname: nickname,
                        dateOfBirth: AgeMath.isoDate(dob),
                        dueDate: hasDue ? AgeMath.isoDate(due) : nil,
                        useCorrectedAge: hasDue && useCorrected
                    )
                }
            }
        }
        .liquidGlassCard()
    }

    private var settingsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("App settings").font(.headline).foregroundStyle(YBABTheme.ivory)
            Toggle("Demo Mode", isOn: Binding(
                get: { store.isDemo },
                set: { on in if on { store.enterDemo() } else { store.exitDemo() } }
            ))
            TextField("Project URL", text: $url).textInputAutocapitalization(.never)
            TextField("Anon / publishable key", text: $key).textInputAutocapitalization(.never)
            Button("Save configuration") { SupabaseConfig.save(url: url, anonKey: key) }
            Toggle("Show time since last feed", isOn: $live.enabled)
                .onChange(of: live.enabled) { _, on in
                    Task { if on { await store.refreshLiveActivity() } else { await live.endAll() } }
                }
            Button("Start Live Activity") {
                Task { await live.startManual(babyName: store.babyName, lastFeed: store.lastFeed, unit: store.unit) }
            }
            Button("End Live Activity", role: .destructive) { Task { await live.endAll() } }
            Text("Live Activities use SwiftUI’s built-in ticking clock, so they work with a free Apple ID and no paid entitlements.")
                .font(.caption).foregroundStyle(YBABTheme.mist)
        }
        .liquidGlassCard()
    }

    private var privacyCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Privacy & terms").font(.headline).foregroundStyle(YBABTheme.ivory)
            Text("Only the parents in your family can read baby records. Photos stay in a private bucket. There is no advertising or third-party tracking. Little Bean (Project YBAB) is educational only and is not medical advice.")
                .font(.caption).foregroundStyle(YBABTheme.mist)
        }
        .liquidGlassCard()
    }

    private var feedbackCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Send feedback").font(.headline).foregroundStyle(YBABTheme.ivory)
            TextField("Feature", text: $feature)
            Stepper("Rating \(rating)", value: $rating, in: 1...5)
            TextField("Feedback", text: $feedback, axis: .vertical)
            TextField("Bug description", text: $bug, axis: .vertical)
            Button("Send") { Task { await store.submitFeedback(feature: feature, rating: rating, feedback: feedback, bug: bug) } }
        }
        .liquidGlassCard()
    }

    private var dataCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Your data").font(.headline).foregroundStyle(YBABTheme.ivory)
            Button("Delete family workspace", role: .destructive) { confirmDelete = true }
            if store.isDemo {
                Button("Reset demo family") { DemoStore.shared.reset(); store.enterDemo() }
                Button("Leave Demo Mode") { store.exitDemo() }
            } else {
                Button("Sign out", role: .destructive) { store.signOut() }
            }
        }
        .liquidGlassCard()
    }

    private func hydrate() {
        displayName = store.profile?.displayName ?? ""
        role = store.profile?.role ?? "Dad"
        nickname = store.baby?.nickname ?? ""
        if let baby = store.baby {
            dob = AgeMath.parseDate(baby.dateOfBirth)
            if let dueDate = baby.dueDate {
                hasDue = true
                due = AgeMath.parseDate(dueDate)
            }
            useCorrected = baby.useCorrectedAge
        }
    }
}
