import PhotosUI
import SwiftUI
import UIKit

struct JournalScreen: View {
    @EnvironmentObject var store: AppStore
    @State private var editing: JournalEntry?
    @State private var creating = false

    var body: some View {
        NavigationStack {
            AdaptiveWidthReader { wide, _ in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            VStack(alignment: .leading) {
                                Text("Shared journal").font(.caption.weight(.semibold)).foregroundStyle(YBABTheme.mist)
                                Text("Magic Memories").font(.largeTitle.bold()).foregroundStyle(YBABTheme.ivory)
                                Text("\(store.journal.count) memories with \(store.babyName).").foregroundStyle(YBABTheme.lavender)
                            }
                            Spacer()
                            Button("Add") { creating = true }.buttonStyle(PrimaryButton()).frame(width: 110)
                        }
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack {
                                ForEach(JournalCategory.allCases.prefix(5)) { cat in
                                    Button(cat.label) { creating = true }
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 10).padding(.vertical, 6)
                                        .liquidGlassPill()
                                        .foregroundStyle(YBABTheme.ivory)
                                }
                            }
                        }
                        if store.journal.isEmpty {
                            Text("No memories yet. Capture a first smile, a coo, or an ordinary Tuesday that felt extraordinary.")
                                .foregroundStyle(YBABTheme.mist).liquidGlassCard()
                        } else {
                            LazyVGrid(columns: wide ? AdaptiveLayout.cardGrid : [GridItem(.flexible())], spacing: 12) {
                                ForEach(sorted) { entry in
                                    MemoryCard(entry: entry, onEdit: { editing = entry })
                                }
                            }
                        }
                    }
                    .padding()
                    .padding(.bottom, 88)
                }
            }
            .ybabScreen()
            .navigationTitle("Journal")
            .refreshable { await store.refresh() }
            .sheet(isPresented: $creating) { MemoryForm(existing: nil) }
            .sheet(item: $editing) { MemoryForm(existing: $0) }
        }
    }

    private var sorted: [JournalEntry] {
        store.journal.sorted { $0.entryDate == $1.entryDate ? ($0.createdAt ?? .distantPast) > ($1.createdAt ?? .distantPast) : $0.entryDate > $1.entryDate }
    }
}

struct MemoryCard: View {
    @EnvironmentObject var store: AppStore
    let entry: JournalEntry
    var onEdit: () -> Void
    @State private var photo: URL?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let photo {
                AsyncImage(url: photo) { image in
                    image.resizable().scaledToFill()
                } placeholder: { Color.white.opacity(0.06) }
                .frame(maxWidth: .infinity, minHeight: 140, maxHeight: 180)
                .clipped()
            }
            Text("\(entry.category.label) · \(entry.entryDate) · \(entry.babyAgeDays) days old")
                .font(.caption).foregroundStyle(YBABTheme.mist)
            Text(entry.title).font(.headline).foregroundStyle(YBABTheme.ivory)
            if !entry.description.isEmpty { Text(entry.description).foregroundStyle(YBABTheme.mist) }
            Text(entry.authorName).font(.caption).foregroundStyle(YBABTheme.lavender)
            HStack {
                Button("Edit", action: onEdit)
                Button("Delete", role: .destructive) { Task { await store.deleteJournal(entry.id) } }
            }
            .font(.caption.weight(.semibold))
        }
        .liquidGlassCard()
        .task {
            if let path = entry.photoPath { photo = await store.photoURL(path: path) }
        }
    }
}

struct MemoryForm: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    let existing: JournalEntry?
    @State private var category: JournalCategory = .custom
    @State private var title = ""
    @State private var description = ""
    @State private var date = Date()
    @State private var pickerItem: PhotosPickerItem?
    @State private var jpeg: Data?

    var body: some View {
        NavigationStack {
            Form {
                Picker("Category", selection: $category) {
                    ForEach(JournalCategory.allCases) { Text($0.label).tag($0) }
                }
                TextField("Title", text: $title)
                TextField("What happened", text: $description, axis: .vertical)
                DatePicker("Date", selection: $date, in: ...Date(), displayedComponents: .date)
                PhotosPicker("Add a photo (optional)", selection: $pickerItem, matching: .images)
                if jpeg != nil { Text("Photo ready to save").font(.caption).foregroundStyle(YBABTheme.mint) }
                Button("Save memory") {
                    Task {
                        await store.saveJournal(
                            id: existing?.id,
                            category: category,
                            title: title.trimmingCharacters(in: .whitespaces),
                            description: description.trimmingCharacters(in: .whitespaces),
                            entryDate: AgeMath.isoDate(date),
                            photoJPEG: jpeg
                        )
                        dismiss()
                    }
                }
                .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .navigationTitle(existing == nil ? "New memory" : "Edit memory")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .onAppear {
                if let existing {
                    category = existing.category
                    title = existing.title
                    description = existing.description
                    date = AgeMath.parseDate(existing.entryDate)
                }
            }
            .onChange(of: pickerItem) { _, item in
                Task {
                    if let data = try? await item?.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        jpeg = image.jpegData(compressionQuality: 0.82)
                    }
                }
            }
        }
    }
}
