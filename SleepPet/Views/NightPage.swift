import SwiftUI

struct NightPage: View {
    var store: PetStore
    var body: some View {
        let growth = store.shown.seenGrowth
        let stage = PetStage(growth: growth)
        ScrollView {
            VStack(spacing: 6) {
                Text("Last night").font(.headline)
                if let night = store.lastNight {
                    Text(duration(night.asleep)).font(.title.bold()).minimumScaleFactor(0.7)
                    if night.asleep >= night.deep + night.rem && night.deep + night.rem > 0 {
                        let other = night.asleep - night.deep - night.rem
                        GeometryReader { g in
                            let unit = g.size.width / night.asleep
                            HStack(spacing: 0) {
                                Cozy.plum.frame(width: unit * night.deep)
                                Color(hex: 0x639BBA).frame(width: unit * night.rem)
                                Color(hex: 0xEBAC86).frame(width: unit * other)
                            }.clipShape(Capsule())
                        }.frame(height: 9).accessibilityHidden(true)
                        row("Deep", night.deep, Cozy.plum)
                        row("REM", night.rem, Color(hex: 0x639BBA))
                        row("Other", other, Color(hex: 0xEBAC86))
                    }
                    Text("+\(night.score) growth").bold().foregroundStyle(Cozy.plum)
                } else {
                    Image(systemName: "moon.zzz.fill").font(.title2).foregroundStyle(Cozy.plum)
                    Text(store.problem ?? "Wear your watch to bed to see your sleep here.")
                        .multilineTextAlignment(.center)
                }
                Divider()
                let count = store.shown.nights.count
                Text("\(stage.title) · \(count) \(count == 1 ? "night" : "nights")")
                if let next = stage.next {
                    ProgressView(value: stage.progress(growth: growth)).tint(Cozy.plum)
                        .accessibilityLabel("Growth toward \(next.title)")
                    Text("\(next.threshold - growth) points to \(next.title)").font(.caption)
                }
            }
            .font(.footnote).foregroundStyle(Cozy.ink).padding(10)
        }
    }

    private func row(_ label: String, _ seconds: TimeInterval, _ color: Color) -> some View {
        HStack {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label)
            Spacer()
            Text(duration(seconds)).monospacedDigit()
        }.accessibilityElement(children: .combine)
    }

    private func duration(_ seconds: TimeInterval) -> String {
        let minutes = Int(seconds / 60)
        return "\(minutes / 60)h \(minutes % 60)m"
    }
}
