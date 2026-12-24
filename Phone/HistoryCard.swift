import Charts
import SwiftUI

struct HistoryCard: View {
    var pet: Pet
    @State private var range = 7
    @State private var selected: Date?

    var body: some View {
        let calendar = Calendar.current
        let days = pet.history(days: range, now: .now, calendar: calendar)
        let picked = selected.flatMap { date in days.first { calendar.isDate($0.date, inSameDayAs: date) } }

        VStack(alignment: .leading, spacing: 14) {
            Text("Sleep").font(.title2.bold())
            Picker("Range", selection: $range) {
                Text("7 nights").tag(7)
                Text("30 nights").tag(30)
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 2) {
                Text(picked.map { day($0.date) } ?? "Average asleep").foregroundStyle(Cozy.plum)
                Text(headline(picked: picked, days: days)).font(.title.bold()).monospacedDigit()
            }
            .accessibilityElement(children: .combine)

            chart(days)

            let recorded = days.filter { $0.night != nil }.reversed()
            if !recorded.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(recorded)) { entry in
                        if let night = entry.night { row(entry.date, night) }
                    }
                }
            }
        }
        .modifier(Card())
        .onChange(of: range) { selected = nil }
    }

    private func chart(_ days: [HistoryDay]) -> some View {
        Chart {
            ForEach(days) { entry in
                if let night = entry.night {
                    BarMark(x: .value("Morning", entry.date, unit: .day),
                            y: .value("Hours asleep", night.asleep / 3600),
                            width: .ratio(0.6))
                        .foregroundStyle(Cozy.plum)
                        .cornerRadius(4)
                }
            }
            RuleMark(y: .value("Goal", pet.goalHours))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                .foregroundStyle(Cozy.ink.opacity(0.6))
                .annotation(position: .top, alignment: .trailing) {
                    Text("Goal \(pet.goalHours.formatted()) h").font(.caption2).foregroundStyle(Cozy.ink)
                }
        }
        .chartXScale(domain: domain(days))
        .chartYScale(domain: 0...12)
        .chartYAxis {
            AxisMarks(values: [0, 4, 8, 12]) { value in
                AxisGridLine().foregroundStyle(Cozy.ink.opacity(0.1))
                AxisValueLabel { if let hours = value.as(Int.self) { Text("\(hours) h") } }
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: range == 7 ? 1 : 7)) { _ in
                AxisValueLabel(format: range == 7 ? .dateTime.weekday(.abbreviated) : .dateTime.month().day(),
                               centered: range == 7)
            }
        }
        .chartXSelection(value: $selected)
        .frame(height: 190)
    }

    /// Keeps the full range on screen even when some nights are missing.
    private func domain(_ days: [HistoryDay]) -> ClosedRange<Date> {
        let first = days.first?.date ?? .now
        let last = days.last?.date ?? .now
        return first...(Calendar.current.date(byAdding: .day, value: 1, to: last) ?? last)
    }

    private func headline(picked: HistoryDay?, days: [HistoryDay]) -> String {
        if let picked { return picked.night.map { duration($0.asleep) } ?? "No data" }
        return days.averageAsleep.map(duration) ?? "No sleep yet"
    }

    private func row(_ date: Date, _ night: Night) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(day(date))
                if night.deep + night.rem > 0 {
                    Text("Deep \(duration(night.deep)) · REM \(duration(night.rem))")
                        .font(.footnote)
                        .foregroundStyle(Cozy.plum)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(duration(night.asleep)).bold()
                Text("+\(night.score) growth").font(.footnote).foregroundStyle(Cozy.plum)
            }
        }
        .monospacedDigit()
        .padding(.vertical, 10)
        .overlay(alignment: .top) { Divider() }
        .accessibilityElement(children: .combine)
    }

    private func day(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }

    private func duration(_ seconds: TimeInterval) -> String {
        let minutes = Int(seconds / 60)
        return "\(minutes / 60)h \(minutes % 60)m"
    }
}
