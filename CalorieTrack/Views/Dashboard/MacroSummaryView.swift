import SwiftUI

struct MacroSummaryView: View {
    let protein: (consumed: Double, goal: Double)
    let carbs: (consumed: Double, goal: Double)
    let fat: (consumed: Double, goal: Double)

    var body: some View {
        HStack(spacing: 16) {
            MacroBar(title: "Proteína", consumed: protein.consumed, goal: protein.goal, color: .blue)
            MacroBar(title: "Carbos", consumed: carbs.consumed, goal: carbs.goal, color: .orange)
            MacroBar(title: "Grasa", consumed: fat.consumed, goal: fat.goal, color: .green)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct MacroBar: View {
    let title: String
    let consumed: Double
    let goal: Double
    let color: Color

    private var fraction: Double { goal > 0 ? min(consumed / goal, 1.0) : 0 }

    var body: some View {
        VStack(spacing: 6) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(color.opacity(0.15))
                    .frame(width: 24, height: 60)
                RoundedRectangle(cornerRadius: 6)
                    .fill(color)
                    .frame(width: 24, height: max(4, 60 * fraction))
            }
            Text("\(Int(consumed))/\(Int(goal))g")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
