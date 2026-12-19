import SwiftUI

struct DevelopScreen: View {
    @EnvironmentObject var store: AppStore
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            AdaptiveWidthReader { wide, _ in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        header
                        weekCard
                        LazyVGrid(columns: wide ? AdaptiveLayout.cardGrid : [GridItem(.flexible())], spacing: 12) {
                            NavigationLink(value: DevelopRoute.stages) { hubCard("Stages", "52 weekly chapters", "map.fill", YBABTheme.lavender) }
                            NavigationLink(value: DevelopRoute.skills) { hubCard("Skills & observations", "Observed · Not yet · Unsure", "eye.fill", YBABTheme.mint) }
                            NavigationLink(value: DevelopRoute.library) { hubCard("Parenting lessons", "\(store.lessonCompletions.count) of \(store.content.lessons.count) completed", "book.fill", YBABTheme.honey) }
                            NavigationLink(value: DevelopRoute.play) { hubCard("Play studio", "Activities and high-contrast cards", "puzzlepiece.fill", YBABTheme.sky) }
                            NavigationLink(value: DevelopRoute.health) { hubCard("Health & comfort", "Guides and symptom observation", "cross.case.fill", YBABTheme.rose) }
                        }
                        todayActivities
                        familyFeed
                        Text(store.content.curriculumDisclaimer).font(.footnote).foregroundStyle(YBABTheme.mist)
                    }
                    .padding()
                    .padding(.bottom, 88)
                }
            }
            .ybabScreen()
            .navigationTitle("Develop")
            .navigationDestination(for: DevelopRoute.self) { route in
                switch route {
                case .stages: StagesScreen()
                case .week(let n): WeekDetailScreen(week: n)
                case .skills: SkillsScreen()
                case .library: LibraryScreen()
                case .lesson(let id): LessonDetailScreen(lessonId: id)
                case .play: PlayScreen()
                case .health: HealthScreen()
                case .healthGuide(let id): HealthGuideScreen(guideId: id)
                case .symptoms: SymptomCheckScreen()
                }
            }
            .refreshable { await store.refresh() }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(AgeMath.greeting()) · \(store.babyName)").font(.caption.weight(.semibold)).foregroundStyle(YBABTheme.mist)
            Text("Hello, \(store.profile?.displayName ?? "Parent").").font(.largeTitle.bold()).foregroundStyle(YBABTheme.ivory)
            Text("\(store.age.days) days of little wonders.").foregroundStyle(YBABTheme.lavender)
            if store.isDemo {
                Text("Demo mode · fictional sample family stored only on this device")
                    .font(.caption).foregroundStyle(YBABTheme.honey)
            }
        }
    }

    private var weekCard: some View {
        let week = store.content.week(store.age.week) ?? store.content.curriculum.first
        return Group {
            if let week {
                NavigationLink(value: DevelopRoute.week(week.week)) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Chapter \(String(format: "%02d", week.week))").font(.caption.weight(.semibold)).foregroundStyle(YBABTheme.lavender)
                        Text(week.isPublished ? week.chapter : "Chapter \(week.week)").font(.title.bold()).foregroundStyle(YBABTheme.ivory)
                        Text(week.intro).foregroundStyle(YBABTheme.mist)
                        HStack {
                            chip("\(store.age.days) days")
                            chip("\(store.age.weeks)w \(store.age.remainderDays)d")
                            if store.age.usingCorrected { chip("Corrected age") }
                        }
                    }
                    .liquidGlassCard()
                }
            }
        }
    }

    private var todayActivities: some View {
        let week = store.content.week(store.age.week)
        let ids = (week?.activityIds.isEmpty == false ? week!.activityIds : ["face-time", "floor-tummy-time", "narrate-the-day"])
        return VStack(alignment: .leading, spacing: 10) {
            Text("Today’s activities").font(.headline).foregroundStyle(YBABTheme.ivory)
            ForEach(ids.prefix(3), id: \.self) { id in
                if let activity = store.content.activity(id) {
                    ActivityCardView(activity: activity)
                }
            }
        }
    }

    private var familyFeed: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Recent family activity").font(.headline).foregroundStyle(YBABTheme.ivory)
            if store.events.isEmpty {
                Text("Nothing yet — complete an activity and your partner will see it here.")
                    .foregroundStyle(YBABTheme.mist).liquidGlassCard()
            } else {
                ForEach(store.events.prefix(4)) { event in
                    HStack {
                        Text(event.actorName.prefix(1)).font(.headline).frame(width: 32, height: 32)
                            .background(YBABTheme.lavender).foregroundStyle(YBABTheme.night).clipShape(Circle())
                        Text(event.summary).foregroundStyle(YBABTheme.ivory)
                        Spacer()
                        Text(AgeMath.relativeTime(event.createdAt)).font(.caption).foregroundStyle(YBABTheme.mist)
                    }
                    .liquidGlassCard()
                }
            }
        }
    }

    private func hubCard(_ title: String, _ subtitle: String, _ icon: String, _ tint: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundStyle(tint).frame(width: 36, height: 36)
            VStack(alignment: .leading) {
                Text(title).font(.headline).foregroundStyle(YBABTheme.ivory)
                Text(subtitle).font(.caption).foregroundStyle(YBABTheme.mist)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(YBABTheme.mist)
        }
        .liquidGlassCard(tint: tint)
    }

    private func chip(_ text: String) -> some View {
        Text(text).font(.caption.weight(.semibold)).padding(.horizontal, 8).padding(.vertical, 4)
            .foregroundStyle(YBABTheme.ivory).liquidGlassPill()
    }
}

enum DevelopRoute: Hashable {
    case stages, week(Int), skills, library, lesson(String), play, health, healthGuide(String), symptoms
}

struct StagesScreen: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        AdaptiveWidthReader { wide, _ in
            ScrollView {
                LazyVGrid(columns: wide ? AdaptiveLayout.cardGrid : [GridItem(.flexible())], spacing: 12) {
                    ForEach(store.content.curriculum) { week in
                        NavigationLink(value: DevelopRoute.week(week.week)) {
                            weekRow(week)
                        }
                    }
                }
                .padding()
                .padding(.bottom, 88)
            }
        }
        .ybabScreen()
        .navigationTitle("Stages")
    }

    private func weekRow(_ week: CurriculumWeek) -> some View {
        let current = week.week == store.age.week
        return VStack(alignment: .leading, spacing: 6) {
            if current { Text("YOU ARE HERE").font(.caption2.weight(.bold)).foregroundStyle(YBABTheme.night).padding(.horizontal, 8).padding(.vertical, 3).background(YBABTheme.lavender).clipShape(Capsule()) }
            Text("Week \(String(format: "%02d", week.week))").font(.caption.weight(.semibold)).foregroundStyle(YBABTheme.lavender)
            Text(week.isPublished ? week.chapter : "Chapter in development").font(.headline).foregroundStyle(YBABTheme.ivory)
            if let skill = week.skill { Text("Skill · \(skill.name)").font(.caption).foregroundStyle(YBABTheme.mint) }
            if let challenge = week.challenge { Text("Challenge · \(challenge.title)").font(.caption).foregroundStyle(YBABTheme.rose) }
        }
        .liquidGlassCard(tint: current ? YBABTheme.lavender : nil)
    }
}

struct WeekDetailScreen: View {
    @EnvironmentObject var store: AppStore
    let week: Int

    var body: some View {
        let chapter = store.content.week(week)
        AdaptiveWidthReader { wide, _ in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let chapter {
                        Text(chapter.intro).foregroundStyle(YBABTheme.mist).liquidGlassCard()
                        if chapter.isPublished, let skill = chapter.skill, let challenge = chapter.challenge {
                            skillSection(skill)
                            challengeSection(challenge)
                            Text("Play together").font(.headline).foregroundStyle(YBABTheme.ivory)
                            LazyVGrid(columns: wide ? AdaptiveLayout.cardGrid : [GridItem(.flexible())], spacing: 12) {
                                ForEach(chapter.activityIds, id: \.self) { id in
                                    if let activity = store.content.activity(id) { ActivityCardView(activity: activity) }
                                }
                            }
                            Text("Parenting lessons").font(.headline).foregroundStyle(YBABTheme.ivory)
                            LazyVGrid(columns: wide ? AdaptiveLayout.cardGrid : [GridItem(.flexible())], spacing: 12) {
                                ForEach(chapter.lessonIds, id: \.self) { id in
                                    if let lesson = store.content.lesson(id) {
                                        NavigationLink(value: DevelopRoute.lesson(id)) { lessonRow(lesson) }
                                    }
                                }
                            }
                            references(chapter.references)
                        } else {
                            Text("This chapter is being written. Use the CDC milestone checkpoints and the parenting library in the meantime.")
                                .foregroundStyle(YBABTheme.mist).liquidGlassCard()
                        }
                    }
                }
                .padding()
                .padding(.bottom, 88)
            }
        }
        .ybabScreen()
        .navigationTitle(store.content.week(week)?.chapter ?? "Week \(week)")
    }

    private func skillSection(_ skill: WeekSkill) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Signature skill").font(.caption.weight(.semibold)).foregroundStyle(YBABTheme.mint)
            Text(skill.name).font(.title3.bold()).foregroundStyle(YBABTheme.ivory)
            Text(skill.whyItMatters).foregroundStyle(YBABTheme.mist)
            bulletList("What to observe", skill.observe)
            bulletList("How to encourage it", skill.encourage)
            Text("Visual cue: \(skill.visualCue)").foregroundStyle(YBABTheme.ivory)
            ObservationControlView(skillId: skill.skillId, label: skill.name)
        }
        .liquidGlassCard(tint: YBABTheme.mint)
    }

    private func challengeSection(_ challenge: WeekChallenge) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Possible challenge").font(.caption.weight(.semibold)).foregroundStyle(YBABTheme.rose)
            Text(challenge.title).font(.title3.bold()).foregroundStyle(YBABTheme.ivory)
            Text(challenge.description).foregroundStyle(YBABTheme.mist)
            Text(challenge.whyItMayOccur).foregroundStyle(YBABTheme.mist)
            bulletList("Common signs", challenge.commonSigns)
            bulletList("Step by step", challenge.steps)
            bulletList("What to avoid", challenge.avoid)
            bulletList("Call your pediatrician if", challenge.callPediatrician)
            bulletList("Seek urgent care", challenge.urgentSigns)
        }
        .liquidGlassCard(tint: YBABTheme.rose)
    }

    private func lessonRow(_ lesson: ParentingLesson) -> some View {
        let done = store.lessonCompletions.contains { $0.lessonId == lesson.id }
        return HStack {
            VStack(alignment: .leading) {
                Text(lesson.title).font(.headline).foregroundStyle(YBABTheme.ivory)
                Text(lesson.summary).font(.caption).foregroundStyle(YBABTheme.mist)
            }
            Spacer()
            if done { Image(systemName: "checkmark.circle.fill").foregroundStyle(YBABTheme.mint) }
        }
        .liquidGlassCard()
    }
}

struct SkillsScreen: View {
    @EnvironmentObject var store: AppStore
    @State private var category = "all"

    var body: some View {
        let observed = store.observations.filter { $0.status == .observed }.count
        AdaptiveWidthReader { wide, _ in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("A keepsake of what you’ve noticed — not a score.").foregroundStyle(YBABTheme.mist)
                    Text("\(observed) of \(store.content.skills.count) moments observed").font(.headline).foregroundStyle(YBABTheme.ivory)
                        .liquidGlassCard(tint: YBABTheme.mint)
                    ForEach(store.content.milestoneCheckpoints, id: \.months) { checkpoint in
                        VStack(alignment: .leading, spacing: 8) {
                            Text("By \(checkpoint.months) months").font(.headline).foregroundStyle(YBABTheme.ivory)
                            ForEach(checkpoint.groups, id: \.area) { group in
                                Text(group.area).font(.caption.weight(.semibold)).foregroundStyle(YBABTheme.lavender)
                                ForEach(group.items, id: \.self) { Text("• \($0)").foregroundStyle(YBABTheme.ivory) }
                            }
                        }
                        .liquidGlassCard()
                    }
                    Text(store.content.actEarlyNote).font(.footnote).foregroundStyle(YBABTheme.mist)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            filterChip("All", "all")
                            ForEach(store.content.skillCategories.keys.sorted(), id: \.self) { key in
                                filterChip(store.content.skillCategories[key] ?? key, key)
                            }
                        }
                    }
                    LazyVGrid(columns: wide ? AdaptiveLayout.cardGrid : [GridItem(.flexible())], spacing: 12) {
                        ForEach(visibleSkills) { skill in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(store.content.skillCategories[skill.category] ?? skill.category).font(.caption).foregroundStyle(YBABTheme.lavender)
                                Text(skill.name).font(.headline).foregroundStyle(YBABTheme.ivory)
                                Text(skill.lookFor).font(.caption).foregroundStyle(YBABTheme.mist)
                                ObservationControlView(skillId: skill.id, label: skill.name)
                            }
                            .liquidGlassCard()
                        }
                    }
                }
                .padding()
                .padding(.bottom, 88)
            }
        }
        .ybabScreen()
        .navigationTitle("Tracking")
    }

    private var visibleSkills: [DevelopmentalSkill] {
        category == "all" ? store.content.skills : store.content.skills.filter { $0.category == category }
    }

    private func filterChip(_ title: String, _ value: String) -> some View {
        Button(title) { category = value }
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10).padding(.vertical, 6)
            .foregroundStyle(category == value ? YBABTheme.night : YBABTheme.ivory)
            .background(category == value ? Color.white : Color.white.opacity(0.08))
            .clipShape(Capsule())
    }
}

struct ObservationControlView: View {
    @EnvironmentObject var store: AppStore
    let skillId: String
    let label: String
    @State private var notes = ""

    var body: some View {
        let obs = store.observations.first { $0.skillId == skillId }
        VStack(alignment: .leading, spacing: 8) {
            Text("Have you noticed \(label.lowercased())?").font(.caption).foregroundStyle(YBABTheme.mist)
            HStack {
                ForEach(ObservationStatus.allCases) { status in
                    Button(status.label) {
                        Task { await store.setObservation(skillId: skillId, status: status, notes: notes, observedOn: status == .observed ? (obs?.observedOn ?? AgeMath.isoDate(Date())) : nil) }
                    }
                    .font(.caption.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 40)
                    .foregroundStyle(obs?.status == status ? YBABTheme.night : YBABTheme.ivory)
                    .background(obs?.status == status ? color(status) : Color.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            TextField("Optional notes…", text: $notes, axis: .vertical)
                .padding(10).background(YBABTheme.night2).clipShape(RoundedRectangle(cornerRadius: 12))
            if let obs {
                Text("Last updated by \(obs.recordedByName)").font(.caption2).foregroundStyle(YBABTheme.mist)
            }
        }
        .onAppear { notes = obs?.notes ?? "" }
    }

    private func color(_ status: ObservationStatus) -> Color {
        switch status {
        case .observed: return YBABTheme.mint
        case .notYet: return YBABTheme.honey
        case .unsure: return YBABTheme.sky
        }
    }
}

struct LibraryScreen: View {
    @EnvironmentObject var store: AppStore
    @State private var query = ""
    @State private var category = "all"

    var body: some View {
        AdaptiveWidthReader { wide, _ in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    TextField("Search lessons…", text: $query)
                        .padding().background(YBABTheme.night2).clipShape(RoundedRectangle(cornerRadius: 16))
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            catChip("All", "all")
                            ForEach(store.content.lessonCategories.keys.sorted(), id: \.self) { key in
                                catChip(store.content.lessonCategories[key] ?? key, key)
                            }
                        }
                    }
                    LazyVGrid(columns: wide ? AdaptiveLayout.cardGrid : [GridItem(.flexible())], spacing: 12) {
                        ForEach(filtered) { lesson in
                            NavigationLink(value: DevelopRoute.lesson(lesson.id)) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(store.content.lessonCategories[lesson.category] ?? lesson.category).font(.caption).foregroundStyle(YBABTheme.lavender)
                                    Text(lesson.title).font(.headline).foregroundStyle(YBABTheme.ivory)
                                    Text(lesson.summary).font(.caption).foregroundStyle(YBABTheme.mist)
                                    if store.lessonCompletions.contains(where: { $0.lessonId == lesson.id }) {
                                        Text("Completed").font(.caption.weight(.semibold)).foregroundStyle(YBABTheme.mint)
                                    }
                                }
                                .liquidGlassCard()
                            }
                        }
                    }
                }
                .padding()
                .padding(.bottom, 88)
            }
        }
        .ybabScreen()
        .navigationTitle("Library")
    }

    private var filtered: [ParentingLesson] {
        store.content.lessons.filter { lesson in
            if category != "all" && lesson.category != category { return false }
            if query.trimmingCharacters(in: .whitespaces).isEmpty { return true }
            let hay = "\(lesson.title) \(lesson.summary) \(lesson.explanation.joined(separator: " "))".lowercased()
            return hay.contains(query.lowercased())
        }
    }

    private func catChip(_ title: String, _ value: String) -> some View {
        Button(title) { category = value }
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10).padding(.vertical, 6)
            .foregroundStyle(category == value ? YBABTheme.night : YBABTheme.ivory)
            .background(category == value ? Color.white : Color.white.opacity(0.08))
            .clipShape(Capsule())
    }
}

struct LessonDetailScreen: View {
    @EnvironmentObject var store: AppStore
    let lessonId: String

    var body: some View {
        let lesson = store.content.lesson(lessonId)
        let done = store.lessonCompletions.first { $0.lessonId == lessonId }
        ScrollView {
            if let lesson {
                VStack(alignment: .leading, spacing: 14) {
                    Text("\(lesson.readMinutes) min read").font(.caption).foregroundStyle(YBABTheme.honey)
                    Text(lesson.summary).foregroundStyle(YBABTheme.mist)
                    ForEach(lesson.explanation, id: \.self) { Text($0).foregroundStyle(YBABTheme.ivory) }
                    Text("What you can do").font(.headline).foregroundStyle(YBABTheme.ivory)
                    ForEach(Array(lesson.guidance.enumerated()), id: \.offset) { i, step in
                        Text("\(i + 1). \(step)").foregroundStyle(YBABTheme.ivory).liquidGlassCard()
                    }
                    bulletList("Safety", lesson.safety)
                    references(lesson.references)
                    Button(done == nil ? "Mark as completed" : "Completed by \(done!.completedByName) — undo") {
                        Task { await store.setLessonDone(lessonId: lesson.id, done: done == nil) }
                    }
                    .buttonStyle(PrimaryButton())
                }
                .padding()
                .padding(.bottom, 88)
            }
        }
        .ybabScreen()
        .navigationTitle(lesson?.title ?? "Lesson")
    }
}

struct PlayScreen: View {
    @EnvironmentObject var store: AppStore
    @State private var category = "all"

    var body: some View {
        AdaptiveWidthReader { wide, _ in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Short, supervised activities. Follow your baby’s lead.").foregroundStyle(YBABTheme.mist)
                    ContrastCardsView()
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            playChip("All", "all")
                            ForEach(store.content.playCategories.keys.sorted(), id: \.self) { key in
                                playChip(store.content.playCategories[key] ?? key, key)
                            }
                        }
                    }
                    LazyVGrid(columns: wide ? AdaptiveLayout.cardGrid : [GridItem(.flexible())], spacing: 12) {
                        ForEach(visible) { ActivityCardView(activity: $0) }
                    }
                }
                .padding()
                .padding(.bottom, 88)
            }
        }
        .ybabScreen()
        .navigationTitle("Play")
    }

    private var visible: [ActivityDefinition] {
        category == "all" ? store.content.activities : store.content.activities.filter { $0.category == category }
    }

    private func playChip(_ title: String, _ value: String) -> some View {
        Button(title) { category = value }
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10).padding(.vertical, 6)
            .foregroundStyle(category == value ? YBABTheme.night : YBABTheme.ivory)
            .background(category == value ? Color.white : Color.white.opacity(0.08))
            .clipShape(Capsule())
    }
}

struct ActivityCardView: View {
    @EnvironmentObject var store: AppStore
    let activity: ActivityDefinition
    @State private var open = false
    @State private var feedback = ""

    var body: some View {
        let today = AgeMath.isoDate(Date())
        let done = store.activityCompletions.first { $0.activityId == activity.id && $0.completedOn == today }
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading) {
                    Text(store.content.playCategories[activity.category] ?? activity.category).font(.caption).foregroundStyle(YBABTheme.honey)
                    Text(activity.title).font(.headline).foregroundStyle(YBABTheme.ivory)
                    Text(activity.duration).font(.caption).foregroundStyle(YBABTheme.mist)
                }
                Spacer()
                Button {
                    Task { await store.setActivityDone(activityId: activity.id, date: today, done: done == nil) }
                } label: {
                    Image(systemName: done == nil ? "circle" : "checkmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(done == nil ? YBABTheme.mist : YBABTheme.mint)
                }
            }
            if let done { Text("Done today by \(done.completedByName)\(done.feedback.isEmpty ? "" : " · \(done.feedback)")").font(.caption).foregroundStyle(YBABTheme.mint) }
            Button(open ? "Hide steps" : "How to") { open.toggle() }.font(.caption).foregroundStyle(YBABTheme.lavender)
            if open {
                Text(activity.benefit).foregroundStyle(YBABTheme.mist)
                ForEach(Array(activity.steps.enumerated()), id: \.offset) { i, step in Text("\(i + 1). \(step)").foregroundStyle(YBABTheme.ivory) }
                ForEach(activity.safety, id: \.self) { Text("• \($0)").font(.caption).foregroundStyle(YBABTheme.sky) }
                if done != nil {
                    HStack {
                        TextField("How did it go?", text: $feedback)
                        Button("Save") { Task { await store.setActivityDone(activityId: activity.id, date: today, done: true, feedback: feedback) } }
                    }
                }
            }
        }
        .liquidGlassCard()
    }
}

struct ContrastCardsView: View {
    private let patterns = ["Circles", "Stripes", "Checker", "Face", "Shapes"]
    @State private var index = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("High-contrast cards").font(.headline).foregroundStyle(YBABTheme.ivory)
            Text("Keep screen looking brief. Printed cards and your face are best.").font(.caption).foregroundStyle(YBABTheme.mist)
            ZStack {
                Color.white
                pattern
            }
            .frame(maxWidth: .infinity, minHeight: 180)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            HStack {
                Button("Previous") { index = (index + patterns.count - 1) % patterns.count }
                Spacer()
                Text(patterns[index]).foregroundStyle(YBABTheme.ivory)
                Spacer()
                Button("Next") { index = (index + 1) % patterns.count }
            }
            .foregroundStyle(YBABTheme.lavender)
        }
        .liquidGlassCard()
    }

    @ViewBuilder private var pattern: some View {
        switch index {
        case 0:
            Circle().stroke(Color.black, lineWidth: 18).padding(24)
        case 1:
            HStack(spacing: 0) { ForEach(0..<8, id: \.self) { i in (i % 2 == 0 ? Color.black : Color.white) } }
        case 2:
            VStack(spacing: 0) {
                ForEach(0..<6, id: \.self) { y in
                    HStack(spacing: 0) { ForEach(0..<6, id: \.self) { x in ((x + y) % 2 == 0 ? Color.black : Color.white) } }
                }
            }
        case 3:
            VStack {
                HStack { Circle().fill(Color.black).frame(width: 18); Circle().fill(Color.black).frame(width: 18) }
                Capsule().fill(Color.black).frame(width: 70, height: 8)
            }
        default:
            HStack { Circle().fill(Color.black).frame(width: 48); Rectangle().fill(Color.black).frame(width: 48, height: 48) }
        }
    }
}

struct HealthScreen: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        AdaptiveWidthReader { wide, _ in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    bulletList("Emergency signs come first", store.content.emergencySigns)
                    NavigationLink(value: DevelopRoute.symptoms) {
                        Text("Symptom observation tool").font(.headline).foregroundStyle(YBABTheme.ivory)
                            .frame(maxWidth: .infinity, alignment: .leading).liquidGlassCard(tint: YBABTheme.sky)
                    }
                    LazyVGrid(columns: wide ? AdaptiveLayout.cardGrid : [GridItem(.flexible())], spacing: 12) {
                        ForEach(store.content.healthGuides) { guide in
                            NavigationLink(value: DevelopRoute.healthGuide(guide.id)) {
                                VStack(alignment: .leading) {
                                    Text(guide.title).font(.headline).foregroundStyle(YBABTheme.ivory)
                                    Text(guide.summary).font(.caption).foregroundStyle(YBABTheme.mist)
                                }
                                .liquidGlassCard()
                            }
                        }
                    }
                    Text(store.content.medicalDisclaimer).font(.footnote).foregroundStyle(YBABTheme.mist)
                }
                .padding()
                .padding(.bottom, 88)
            }
        }
        .ybabScreen()
        .navigationTitle("Health")
    }
}

struct HealthGuideScreen: View {
    @EnvironmentObject var store: AppStore
    let guideId: String

    var body: some View {
        ScrollView {
            if let guide = store.content.health(guideId) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(guide.summary).foregroundStyle(YBABTheme.mist)
                    bulletList("Seek urgent care", guide.seekUrgentCare)
                    bulletList("Often normal", guide.oftenNormal)
                    bulletList("Things you can try at home", guide.tryAtHome)
                    bulletList("Call your pediatrician if", guide.callPediatrician)
                    references(guide.references)
                    Text(store.content.medicalDisclaimer).font(.footnote).foregroundStyle(YBABTheme.mist)
                }
                .padding()
            }
        }
        .ybabScreen()
        .navigationTitle(store.content.health(guideId)?.title ?? "Guide")
    }
}

struct SymptomCheckScreen: View {
    @EnvironmentObject var store: AppStore
    @State private var answers: [String: String] = [:]

    var body: some View {
        let result = ContentLibrary.evaluateSymptoms(answers: answers, ageDays: store.age.days, questions: store.content.symptomQuestions)
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("This tool never diagnoses and can’t rule out illness. If you’re worried, call your pediatrician.")
                    .foregroundStyle(YBABTheme.mist)
                if result.level == "urgent" {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Seek medical care now").font(.headline).foregroundStyle(YBABTheme.rose)
                        ForEach(result.urgentReasons, id: \.self) { Text("• \($0)").foregroundStyle(YBABTheme.ivory) }
                        Link("Call 911", destination: URL(string: "tel:911")!).buttonStyle(PrimaryButton())
                    }
                    .liquidGlassCard(tint: YBABTheme.rose)
                }
                ForEach(store.content.symptomQuestions) { question in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(question.label).font(.headline).foregroundStyle(YBABTheme.ivory)
                        if let help = question.help { Text(help).font(.caption).foregroundStyle(YBABTheme.mist) }
                        ForEach(question.options, id: \.value) { option in
                            Button(option.label) { answers[question.id] = option.value }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(10)
                                .foregroundStyle(answers[question.id] == option.value ? YBABTheme.night : YBABTheme.ivory)
                                .background(answers[question.id] == option.value ? tint(option.level) : Color.white.opacity(0.08))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .liquidGlassCard()
                }
                if result.level == "call" {
                    VStack(alignment: .leading) {
                        Text("Call your pediatrician").font(.headline).foregroundStyle(YBABTheme.honey)
                        ForEach(result.reasons, id: \.self) { Text("• \($0)").foregroundStyle(YBABTheme.ivory) }
                    }
                    .liquidGlassCard(tint: YBABTheme.honey)
                }
                if result.level == "ok" && answers.count == store.content.symptomQuestions.count {
                    Text("Nothing you noted is on the warning list. That doesn’t rule out illness.").foregroundStyle(YBABTheme.mint).liquidGlassCard()
                }
                if !answers.isEmpty { Button("Start over") { answers = [:] }.foregroundStyle(YBABTheme.lavender) }
            }
            .padding()
            .padding(.bottom, 88)
        }
        .ybabScreen()
        .navigationTitle("How is \(store.babyName) doing?")
    }

    private func tint(_ level: String) -> Color {
        if level == "urgent" { return YBABTheme.rose }
        if level == "call" { return YBABTheme.honey }
        return YBABTheme.lavender
    }
}

func bulletList(_ title: String, _ items: [String]) -> some View {
    VStack(alignment: .leading, spacing: 6) {
        Text(title).font(.caption.weight(.semibold)).foregroundStyle(YBABTheme.lavender)
        ForEach(items, id: \.self) { Text("• \($0)").foregroundStyle(YBABTheme.ivory) }
    }
}

func references(_ ids: [String]) -> some View {
    VStack(alignment: .leading, spacing: 6) {
        Text("Sources").font(.caption.weight(.semibold)).foregroundStyle(YBABTheme.mist)
        ForEach(ids, id: \.self) { id in
            if let ref = ContentLibrary.shared.reference(id), let url = URL(string: ref.url) {
                Link(ref.title, destination: url).font(.caption).foregroundStyle(YBABTheme.lavender)
            }
        }
    }
}
