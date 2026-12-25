import SwiftUI

struct HealthTrackerCard: View {
    @EnvironmentObject var store: AppStore
    @Binding var showHealth: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Health, Meds & Teeth").font(.headline).foregroundStyle(YBABTheme.ivory)
            Text("Vitamins, medicine, temperature, CDC vaccine checklist, and teething. Educational only — not medical advice.")
                .font(.caption).foregroundStyle(YBABTheme.mist)
            HStack {
                Button("Vitamin D drop") {
                    Task {
                        await store.saveHealth(
                            entryType: .vitamin,
                            name: HealthMath.vitaminDName,
                            dosage: HealthMath.vitaminDDosage,
                            temperatureC: nil,
                            toothCode: nil,
                            notes: "",
                            loggedAt: Date()
                        )
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 48)
                .liquidGlassCard(radius: 16, tint: YBABTheme.health)
                Button("Health log") { showHealth = true }
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .liquidGlassCard(radius: 16, tint: YBABTheme.health)
            }
            if let last = HealthMath.lastTemperature(from: store.health), let temp = last.temperatureC {
                Text("Last temp · \(GrowthMath.displayTemperature(temp, unit: store.temperatureUnit))\(GrowthMath.isFever(temp) ? " · Fever" : "")")
                    .font(.caption)
                    .foregroundStyle(GrowthMath.isFever(temp) ? YBABTheme.rose : YBABTheme.mist)
            }
        }
        .liquidGlassCard(tint: YBABTheme.health)
    }
}

struct HealthLogSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    @State private var section: HealthSection = .meds

    var body: some View {
        NavigationStack {
            AdaptiveWidthReader { wide, _ in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Picker("Section", selection: $section) {
                            ForEach(HealthSection.allCases) { Text($0.label).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        if wide {
                            HStack(alignment: .top, spacing: 16) {
                                sectionBody.frame(maxWidth: .infinity, alignment: .top)
                                recentHealth.frame(maxWidth: .infinity, alignment: .top)
                            }
                        } else {
                            sectionBody
                            recentHealth
                        }
                    }
                    .padding()
                }
            }
            .ybabScreen()
            .navigationTitle("Health")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } }
        }
    }

    @ViewBuilder
    private var sectionBody: some View {
        switch section {
        case .meds: MedicineSection()
        case .temperature: TemperatureSection()
        case .vaccines: VaccineChecklistSection()
        case .teething: TeethingSection()
        }
    }

    private var recentHealth: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Recent health logs").font(.headline).foregroundStyle(YBABTheme.ivory)
            ForEach(store.health.sorted { $0.loggedAt > $1.loggedAt }.prefix(12)) { log in
                VStack(alignment: .leading) {
                    Text(HealthMath.detail(for: log, unit: store.temperatureUnit)).foregroundStyle(YBABTheme.ivory)
                    Text(log.loggedAt.formatted()).font(.caption).foregroundStyle(YBABTheme.mist)
                }
                .liquidGlassCard()
                .contextMenu { Button("Delete", role: .destructive) { Task { await store.deleteHealth(log.id) } } }
            }
        }
    }
}

private enum HealthSection: String, CaseIterable, Identifiable {
    case meds, temperature, vaccines, teething
    var id: String { rawValue }
    var label: String {
        switch self {
        case .meds: return "Meds"
        case .temperature: return "Temp"
        case .vaccines: return "Vaccines"
        case .teething: return "Teeth"
        }
    }
}

struct MedicineSection: View {
    @EnvironmentObject var store: AppStore
    @State private var name = ""
    @State private var dosage = ""
    @State private var notes = ""
    @State private var kind: HealthEntryType = .vitamin

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Vitamins & medicine").font(.headline).foregroundStyle(YBABTheme.ivory)
            Button("Log daily Vitamin D drop") {
                Task {
                    await store.saveHealth(
                        entryType: .vitamin,
                        name: HealthMath.vitaminDName,
                        dosage: HealthMath.vitaminDDosage,
                        temperatureC: nil,
                        toothCode: nil,
                        notes: "",
                        loggedAt: Date()
                    )
                }
            }
            .buttonStyle(PrimaryButton())
            Picker("Type", selection: $kind) {
                Text("Vitamin").tag(HealthEntryType.vitamin)
                Text("Medicine").tag(HealthEntryType.medication)
                Text("Symptom").tag(HealthEntryType.symptom)
            }
            .pickerStyle(.segmented)
            TextField("Name", text: $name)
                .padding(12).foregroundStyle(YBABTheme.ivory).liquidGlassCard(radius: 16)
            TextField("Dosage (optional)", text: $dosage)
                .padding(12).foregroundStyle(YBABTheme.ivory).liquidGlassCard(radius: 16)
            TextField("Notes (optional)", text: $notes)
                .padding(12).foregroundStyle(YBABTheme.ivory).liquidGlassCard(radius: 16)
            Button("Save") {
                Task {
                    await store.saveHealth(
                        entryType: kind,
                        name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                        dosage: dosage.isEmpty ? nil : dosage,
                        temperatureC: nil,
                        toothCode: nil,
                        notes: notes,
                        loggedAt: Date()
                    )
                    name = ""; dosage = ""; notes = ""
                }
            }
            .buttonStyle(PrimaryButton())
            .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .liquidGlassCard(tint: YBABTheme.health)
    }
}

struct TemperatureSection: View {
    @EnvironmentObject var store: AppStore
    @State private var value = 98.6
    @State private var notes = ""

    private var celsius: Double {
        GrowthMath.celsius(from: store.temperatureUnit == .fahrenheit ? value : value, unit: store.temperatureUnit)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Temperature").font(.headline).foregroundStyle(YBABTheme.ivory)
            Picker("Unit", selection: Binding(get: { store.temperatureUnit }, set: { next in
                let currentC = GrowthMath.celsius(from: value, unit: store.temperatureUnit)
                store.setTemperatureUnit(next)
                value = next == .celsius ? currentC : GrowthMath.fahrenheit(fromCelsius: currentC)
            })) {
                Text("°F").tag(TemperatureUnit.fahrenheit)
                Text("°C").tag(TemperatureUnit.celsius)
            }
            .pickerStyle(.segmented)
            .onAppear {
                value = store.temperatureUnit == .fahrenheit ? 98.6 : 37.0
            }
            Text(store.temperatureUnit == .fahrenheit ? String(format: "%.1f °F", value) : String(format: "%.1f °C", value))
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(GrowthMath.isFever(celsius) ? YBABTheme.rose : YBABTheme.ivory)
            Slider(value: $value, in: store.temperatureUnit == .fahrenheit ? 95...106 : 35...41, step: 0.1)
            if GrowthMath.isFever(celsius) {
                Text("Fever highlight: 100.4°F / 38.0°C or higher. For babies under 3 months, contact a clinician promptly. Educational only.")
                    .font(.caption).foregroundStyle(YBABTheme.rose)
            }
            TextField("Notes (optional)", text: $notes)
                .padding(12).foregroundStyle(YBABTheme.ivory).liquidGlassCard(radius: 16)
            Button("Save temperature") {
                Task {
                    await store.saveHealth(
                        entryType: .temperature,
                        name: "Temperature",
                        dosage: nil,
                        temperatureC: celsius,
                        toothCode: nil,
                        notes: notes,
                        loggedAt: Date()
                    )
                }
            }
            .buttonStyle(PrimaryButton())
        }
        .liquidGlassCard(tint: GrowthMath.isFever(celsius) ? YBABTheme.rose : YBABTheme.health)
    }
}

struct VaccineChecklistSection: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        let done = HealthMath.completedVaccines(from: store.health)
        VStack(alignment: .leading, spacing: 12) {
            Text("CDC infant vaccines").font(.headline).foregroundStyle(YBABTheme.ivory)
            Text("Birth, 2, 4, 6, 12, 15, and 18 month milestones. Educational reference only — follow your clinician, not this checklist.")
                .font(.caption).foregroundStyle(YBABTheme.mist)
            ForEach(HealthMath.cdcSchedule) { dose in
                Button {
                    Task { await toggle(dose, completed: done[dose.name] != nil) }
                } label: {
                    HStack {
                        Image(systemName: done[dose.name] == nil ? "circle" : "checkmark.circle.fill")
                            .foregroundStyle(done[dose.name] == nil ? YBABTheme.mist : YBABTheme.mint)
                        VStack(alignment: .leading) {
                            Text(dose.name).foregroundStyle(YBABTheme.ivory)
                            Text(done[dose.name]?.formatted(date: .abbreviated, time: .omitted) ?? dose.milestone)
                                .font(.caption).foregroundStyle(YBABTheme.mist)
                        }
                        Spacer()
                    }
                }
            }
        }
        .liquidGlassCard(tint: YBABTheme.health)
    }

    private func toggle(_ dose: CDCVaccineDose, completed: Bool) async {
        if completed {
            if let existing = store.health.first(where: { $0.entryType == .vaccine && $0.name == dose.name }) {
                await store.deleteHealth(existing.id)
            }
        } else {
            await store.saveHealth(
                entryType: .vaccine,
                name: dose.name,
                dosage: nil,
                temperatureC: nil,
                toothCode: nil,
                notes: "CDC milestone \(dose.milestone)",
                loggedAt: Date()
            )
        }
    }
}

struct TeethingSection: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        let erupted = HealthMath.eruptedTeeth(from: store.health)
        VStack(alignment: .leading, spacing: 12) {
            Text("Teething tracker").font(.headline).foregroundStyle(YBABTheme.ivory)
            Text("\(erupted.count) of 20 primary teeth marked. Tap a tooth to record the erupted date.")
                .font(.caption).foregroundStyle(YBABTheme.mist)
            jawMap("Upper jaw", teeth: HealthMath.primaryTeeth.filter { $0.jaw == .upper }, erupted: erupted)
            jawMap("Lower jaw", teeth: HealthMath.primaryTeeth.filter { $0.jaw == .lower }, erupted: erupted)
        }
        .liquidGlassCard(tint: YBABTheme.health)
    }

    private func jawMap(_ title: String, teeth: [PrimaryTooth], erupted: [String: Date]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(YBABTheme.ivory)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 6) {
                ForEach(teeth) { tooth in
                    Button {
                        Task { await toggle(tooth, erupted: erupted[tooth.code] != nil) }
                    } label: {
                        VStack(spacing: 4) {
                            Text(shortCode(tooth.code))
                                .font(.caption2.weight(.bold))
                            Text(erupted[tooth.code] == nil ? "—" : erupted[tooth.code]!.formatted(.dateTime.month(.abbreviated).day()))
                                .font(.caption2)
                        }
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .foregroundStyle(erupted[tooth.code] == nil ? YBABTheme.ivory : YBABTheme.night)
                        .background(erupted[tooth.code] == nil ? Color.white.opacity(0.08) : YBABTheme.honey)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
            }
        }
    }

    private func shortCode(_ code: String) -> String {
        code.split(separator: "-").last.map(String.init) ?? code
    }

    private func toggle(_ tooth: PrimaryTooth, erupted: Bool) async {
        if erupted {
            if let existing = store.health.first(where: { $0.entryType == .teething && $0.toothCode == tooth.code }) {
                await store.deleteHealth(existing.id)
            }
        } else {
            await store.saveHealth(
                entryType: .teething,
                name: tooth.name,
                dosage: nil,
                temperatureC: nil,
                toothCode: tooth.code,
                notes: "",
                loggedAt: Date()
            )
        }
    }
}
