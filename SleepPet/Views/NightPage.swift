import SwiftUI

struct NightPage: View {
    var store: PetStore

    var body: some View {
        List {
            Section("Last night") {
                if let night = store.lastNight {
                    row("Asleep", duration(night.asleep))
                    if night.deep + night.rem > 0 {
                        row("Deep", duration(night.deep))
                        row("REM", duration(night.rem))
                    }
                    row("Growth", "+\(night.score)")
                } else {
                    Text("No sleep recorded yet today.").foregroundStyle(.secondary)
                }
            }
            Section(store.shown.name) {
                let stage = PetStage(growth: store.shown.seenGrowth)
                row("Stage", stage.title)
                row("Nights", "\(store.shown.nights.count)")
                if let next = stage.next {
                    row("Until \(next.title)", "\(next.threshold - store.shown.seenGrowth)")
                }
            }
        }
    }

    private func row(_ label: String, _ value: String) -> some View {
        LabeledContent(label) { Text(value).monospacedDigit() }
    }

    private func duration(_ seconds: TimeInterval) -> String {
        let minutes = Int(seconds / 60)
        return "\(minutes / 60)h \(minutes % 60)m"
    }
}
