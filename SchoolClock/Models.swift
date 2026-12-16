import Foundation
import Combine

struct ScheduleItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var startMinutes: Int
    var endMinutes: Int
    var kind: ItemKind

    var startText: String { Self.format(startMinutes) }
    var endText: String { Self.format(endMinutes) }

    static func format(_ minutes: Int) -> String {
        String(format: "%02d:%02d", minutes / 60, minutes % 60)
    }

    static func parse(_ text: String) -> Int? {
        let parts = text.split(separator: ":")
        guard parts.count == 2,
              let h = Int(parts[0]), let m = Int(parts[1]),
              (0...23).contains(h), (0...59).contains(m) else { return nil }
        return h * 60 + m
    }
}

enum ItemKind: String, Codable, CaseIterable {
    case lesson = "Lesson"
    case breakTime = "Break"
}

struct DaySchedule: Codable {
    var weekday: Int
    var items: [ScheduleItem]
}

final class ScheduleStore: ObservableObject {
    @Published var days: [DaySchedule] = [] {
        didSet { save() }
    }

    private let key = "schoolclock.days.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode([DaySchedule].self, from: data) {
            days = saved
        } else {
            let sample: [ScheduleItem] = [
                ScheduleItem(title: "Lesson 1", startMinutes: 9*60, endMinutes: 9*60+45, kind: .lesson),
                ScheduleItem(title: "Break", startMinutes: 9*60+45, endMinutes: 9*60+55, kind: .breakTime),
                ScheduleItem(title: "Lesson 2", startMinutes: 9*60+55, endMinutes: 10*60+40, kind: .lesson),
                ScheduleItem(title: "Break", startMinutes: 10*60+40, endMinutes: 10*60+50, kind: .breakTime),
                ScheduleItem(title: "Lesson 3", startMinutes: 10*60+50, endMinutes: 11*60+35, kind: .lesson)
            ]
            days = (2...6).map { DaySchedule(weekday: $0, items: sample) }
        }
    }

    func items(for weekday: Int) -> [ScheduleItem] {
        days.first(where: { $0.weekday == weekday })?.items.sorted { $0.startMinutes < $1.startMinutes } ?? []
    }

    func setItems(_ items: [ScheduleItem], for weekday: Int) {
        if let index = days.firstIndex(where: { $0.weekday == weekday }) {
            days[index].items = items.sorted { $0.startMinutes < $1.startMinutes }
        } else {
            days.append(DaySchedule(weekday: weekday, items: items.sorted { $0.startMinutes < $1.startMinutes }))
        }
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(days) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

struct CountdownInfo {
    let title: String
    let subtitle: String
    let target: Date
    let isSchoolDay: Bool
}
