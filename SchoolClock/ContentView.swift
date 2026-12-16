
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: ScheduleStore
    @State private var now = Date()
    @State private var showingEditor = false
    @State private var selectedDay = Calendar.current.component(.weekday, from: Date())

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var info: CountdownInfo {
        CountdownEngine.info(now: now, store: store)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {

                    // Clock and date
                    VStack(alignment: .leading, spacing: 5) {
                        Text(now.formatted(date: .complete, time: .omitted).uppercased())
                            .font(.caption.weight(.semibold))
                            .tracking(1.3)
                            .foregroundStyle(.secondary)

                        Text(now.formatted(date: .omitted, time: .shortened))
                            .font(.system(size: 54, weight: .light, design: .rounded))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                    }

                    // Countdown
                    VStack(alignment: .leading, spacing: 12) {
                        Text(info.title.uppercased())
                            .font(.caption.weight(.semibold))
                            .tracking(1.5)
                            .foregroundStyle(.secondary)

                        Text(countdown(to: info.target))
                            .font(.system(size: 42, weight: .medium, design: .rounded))
                            .monospacedDigit()
                            .minimumScaleFactor(0.7)
                            .lineLimit(1)

                        Text(info.subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(22)
                    .background(
                        Color(uiColor: .secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 24)
                    )

                    // Today's timetable
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text("Today's schedule")
                                .font(.title3.weight(.semibold))

                            Spacer()

                            Button("Edit") {
                                showingEditor = true
                            }
                            .font(.subheadline.weight(.semibold))
                        }

                        let items = store.items(
                            for: Calendar.current.component(.weekday, from: now)
                        )

                        if items.isEmpty {
                            VStack(spacing: 8) {
                                Image(systemName: "calendar")
                                    .font(.title2)
                                    .foregroundStyle(.secondary)

                                Text("No schedule today")
                                    .font(.headline)

                                Text("Add lessons and breaks using Edit.")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 20)

                        } else {
                            ForEach(items) { item in
                                HStack(spacing: 14) {
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(
                                            item.kind == .lesson
                                            ? Color.blue
                                            : Color.green
                                        )
                                        .frame(width: 4, height: 38)

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(item.title)
                                            .font(.body.weight(.medium))

                                        Text("\(item.startText) – \(item.endText)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }

                                    Spacer()

                                    if isCurrent(item) {
                                        Text("NOW")
                                            .font(.caption2.weight(.bold))
                                            .tracking(0.8)
                                            .foregroundStyle(.blue)
                                    }
                                }
                                .padding(.vertical, 3)
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("School Clock")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingEditor = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                    }
                    .accessibilityLabel("Edit timetable")
                }
            }
            .sheet(isPresented: $showingEditor) {
                ScheduleEditor()
                    .environmentObject(store)
            }
        }
        .onReceive(timer) { newDate in
            now = newDate
        }
    }

    // Countdown formatting
    private func countdown(to target: Date) -> String {
        let seconds = max(0, Int(target.timeIntervalSince(now)))

        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let secs = seconds % 60

        return String(format: "%02d:%02d:%02d", hours, minutes, secs)
    }

    // Check whether a lesson or break is currently active
    private func isCurrent(_ item: ScheduleItem) -> Bool {
        let calendar = Calendar.current

        let minute =
            calendar.component(.hour, from: now) * 60 +
            calendar.component(.minute, from: now)

        return minute >= item.startMinutes &&
               minute < item.endMinutes
    }
}

// MARK: - Countdown Engine

enum CountdownEngine {

    static func info(now: Date, store: ScheduleStore) -> CountdownInfo {
        let calendar = Calendar.current

        let weekday = calendar.component(.weekday, from: now)

        let minute =
            calendar.component(.hour, from: now) * 60 +
            calendar.component(.minute, from: now)

        let today = store.items(for: weekday)

        // Currently inside a lesson or break
        if let current = today.first(where: {
            minute >= $0.startMinutes && minute < $0.endMinutes
        }) {
            let target = makeDate(
                at: current.endMinutes,
                from: now,
                calendar: calendar
            )

            let next = current.kind == .lesson
                ? "Break starts"
                : "Lesson starts"

            return CountdownInfo(
                title: "Time remaining",
                subtitle: "\(current.title) · \(next.lowercased()) at \(ScheduleItem.format(current.endMinutes))",
                target: target,
                isSchoolDay: true
            )
        }

        // Waiting for the next lesson or break today
        if let next = today.first(where: {
            $0.startMinutes > minute
        }) {
            let target = makeDate(
                at: next.startMinutes,
                from: now,
                calendar: calendar
            )

            return CountdownInfo(
                title: next.kind == .lesson
                    ? "Next lesson starts in"
                    : "Next break starts in",
                subtitle: "\(next.title) · \(next.startText)",
                target: target,
                isSchoolDay: true
            )
        }

        // Find the next school day
        for offset in 1...7 {
            guard let nextDay = calendar.date(
                byAdding: .day,
                value: offset,
                to: now
            ) else {
                continue
            }

            let nextWeekday = calendar.component(.weekday, from: nextDay)

            if let first = store.items(for: nextWeekday).first {
                let target = makeDate(
                    at: first.startMinutes,
                    from: nextDay,
                    calendar: calendar
                )

                return CountdownInfo(
                    title: "Next school day starts in",
                    subtitle: "\(nextDay.formatted(.dateTime.weekday(.wide))) · \(first.startText)",
                    target: target,
                    isSchoolDay: true
                )
            }
        }

        return CountdownInfo(
            title: "No upcoming lessons",
            subtitle: "Add your weekly timetable in Edit.",
            target: now,
            isSchoolDay: false
        )
    }

    // Convert minutes since midnight into a Date
    private static func makeDate(
        at minutes: Int,
        from day: Date,
        calendar: Calendar
    ) -> Date {
        return calendar.date(
            bySettingHour: minutes / 60,
            minute: minutes % 60,
            second: 0,
            of: day
        ) ?? day
    }
}
