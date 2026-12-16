import SwiftUI

struct ScheduleEditor: View {
    @EnvironmentObject private var store: ScheduleStore
    @Environment(\.dismiss) private var dismiss
    @State private var day = Calendar.current.component(.weekday, from: Date())
    @State private var items: [ScheduleItem] = []
    @State private var showingAdd = false

    private let days = [(1,"Sunday"),(2,"Monday"),(3,"Tuesday"),(4,"Wednesday"),(5,"Thursday"),(6,"Friday"),(7,"Saturday")]

    var body: some View {
        NavigationStack {
            Form {
                Section("Day") {
                    Picker("Weekday", selection: $day) {
                        ForEach(days, id: \.0) { Text($0.1).tag($0.0) }
                    }
                    .onChange(of: day) { newDay in items = store.items(for: newDay) }
                }

                Section("Lessons and breaks") {
                    if items.isEmpty {
                        Text("Nothing added for this day yet.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(items) { item in
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text(item.title).font(.body.weight(.medium))
                                Spacer()
                                Text(item.kind.rawValue).font(.caption).foregroundStyle(.secondary)
                            }
                            Text("\(item.startText) – \(item.endText)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .onDelete { items.remove(atOffsets: $0); store.setItems(items, for: day) }

                    Button { showingAdd = true } label: {
                        Label("Add lesson or break", systemImage: "plus")
                    }
                }

            }
            .navigationTitle("Timetable")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { Button("Close") { dismiss() } }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        store.setItems(items, for: day)
                        dismiss()
                    }.fontWeight(.semibold)
                }
            }
            .onAppear { items = store.items(for: day) }
            .sheet(isPresented: $showingAdd) {
                AddScheduleItem { item in
                    items.append(item)
                    items.sort { $0.startMinutes < $1.startMinutes }
                    store.setItems(items, for: day)
                }
            }
        }
    }
}

struct AddScheduleItem: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title = "Lesson"
    @State private var kind: ItemKind = .lesson
    @State private var start = Calendar.current.date(from: DateComponents(hour: 9, minute: 0)) ?? Date()
    @State private var end = Calendar.current.date(from: DateComponents(hour: 9, minute: 45)) ?? Date()
    var onAdd: (ScheduleItem) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Details") {
                    Picker("Type", selection: $kind) {
                        ForEach(ItemKind.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    TextField("Name", text: $title)
                }
                Section("Time") {
                    DatePicker("Starts", selection: $start, displayedComponents: .hourAndMinute)
                    DatePicker("Ends", selection: $end, displayedComponents: .hourAndMinute)
                }
            }
            .navigationTitle("New timetable item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let cal = Calendar.current
                        let a = cal.component(.hour, from: start) * 60 + cal.component(.minute, from: start)
                        let b = cal.component(.hour, from: end) * 60 + cal.component(.minute, from: end)
                        guard b > a else { return }
                        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        onAdd(ScheduleItem(title: cleanTitle.isEmpty ? kind.rawValue : cleanTitle,
                                           startMinutes: a, endMinutes: b, kind: kind))
                        dismiss()
                    }
                    .disabled(Calendar.current.component(.hour, from: end) * 60 + Calendar.current.component(.minute, from: end)
                              <= Calendar.current.component(.hour, from: start) * 60 + Calendar.current.component(.minute, from: start))
                }
            }
        }
    }
}
