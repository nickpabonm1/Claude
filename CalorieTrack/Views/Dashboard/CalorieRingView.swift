import SwiftUI

struct CalorieRingView: View {
    let consumed: Double
    let goal: Double

    private var remaining: Double { max(goal - consumed, 0) }
    private var fraction: Double { goal > 0 ? min(consumed / goal, 1.0) : 0 }
    private var isOverGoal: Bool { consumed > goal }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.secondary.opacity(0.2), lineWidth: 18)

            Circle()
                .trim(from: 0, to: fraction)
                .stroke(
                    isOverGoal ? Color.red : Color.accentColor,
                    style: StrokeStyle(lineWidth: 18, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut, value: fraction)

            VStack(spacing: 4) {
                Text("\(Int(isOverGoal ? consumed - goal : remaining))")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .contentTransition(.numericText())
                Text(isOverGoal ? "kcal excedidas" : "kcal restantes")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("Meta: \(Int(goal)) kcal")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 200, height: 200)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
    }
}
