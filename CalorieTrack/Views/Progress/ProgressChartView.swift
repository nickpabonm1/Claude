import SwiftUI
import SwiftData
import Charts

struct ProgressChartView: View {
    let profile: UserProfile
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \WeightEntry.date) private var weightEntries: [WeightEntry]
    @Query private var allFoodEntries: [FoodEntry]

    @State private var showingAddWeight = false
    @State private var newWeight: Double = 0

    private var latestWeight: Double {
        weightEntries.last?.weightKg ?? profile.currentWeightKg
    }

    private var projectedDate: Date? {
        CalorieCalculator.projectedDate(
            currentWeightKg: latestWeight,
            goalWeightKg: profile.goalWeightKg,
            weeklyRateKg: profile.weeklyRateKg
        )
    }

    private var last7DaysAverageCalories: Double? {
        let cutoff = Calendar.current.date(byAdding: .day, value: -6, to: Calendar.current.startOfDay(for: .now))!
        let recent = allFoodEntries.filter { $0.date >= cutoff }
        guard !recent.isEmpty else { return nil }
        let grouped = Dictionary(grouping: recent) { Calendar.current.startOfDay(for: $0.date) }
        let dailyTotals = grouped.values.map { entries in entries.reduce(0) { $0 + $1.calories } }
        return dailyTotals.reduce(0, +) / Double(dailyTotals.count)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if weightEntries.count >= 2 {
                        Chart(weightEntries) { entry in
                            LineMark(x: .value("Fecha", entry.date), y: .value("Peso", entry.weightKg))
                                .interpolationMethod(.catmullRom)
                            PointMark(x: .value("Fecha", entry.date), y: .value("Peso", entry.weightKg))
                        }
                        .frame(height: 220)
                    } else {
                        Text("Registra al menos dos pesos para ver tu tendencia.")
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Resumen") {
                    LabeledContent("Peso actual", value: "\(latestWeight.formatted(.number.precision(.fractionLength(1)))) kg")
                    LabeledContent("Peso objetivo", value: "\(profile.goalWeightKg.formatted(.number.precision(.fractionLength(1)))) kg")
                    if let projectedDate {
                        LabeledContent("Fecha estimada de meta", value: projectedDate.formatted(date: .abbreviated, time: .omitted))
                    }
                    if let average = last7DaysAverageCalories {
                        LabeledContent("Promedio últimos 7 días", value: "\(Int(average)) kcal")
                        LabeledContent("Meta diaria", value: "\(Int(profile.calorieTarget.dailyCalorieGoal)) kcal")
                        Text(adherenceMessage(average: average))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Historial de peso") {
                    ForEach(weightEntries.reversed()) { entry in
                        HStack {
                            Text(entry.date.formatted(date: .abbreviated, time: .omitted))
                            Spacer()
                            Text("\(entry.weightKg.formatted(.number.precision(.fractionLength(1)))) kg")
                        }
                    }
                    .onDelete(perform: deleteWeight)
                }
            }
            .navigationTitle("Progreso")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        newWeight = latestWeight
                        showingAddWeight = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
            .sheet(isPresented: $showingAddWeight) {
                addWeightSheet
            }
        }
    }

    private var addWeightSheet: some View {
        NavigationStack {
            Form {
                Stepper(
                    "Peso: \(newWeight.formatted(.number.precision(.fractionLength(1)))) kg",
                    value: $newWeight, in: 35...250, step: 0.1
                )
            }
            .navigationTitle("Nuevo peso")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { showingAddWeight = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        let entry = WeightEntry(weightKg: newWeight)
                        modelContext.insert(entry)
                        profile.currentWeightKg = newWeight
                        try? modelContext.save()
                        showingAddWeight = false
                    }
                }
            }
        }
    }

    private func adherenceMessage(average: Double) -> String {
        let goal = profile.calorieTarget.dailyCalorieGoal
        let diff = average - goal
        if abs(diff) <= 100 {
            return "Vas muy bien: tu promedio está dentro de tu meta diaria."
        } else if diff > 0 {
            return "En promedio comiste \(Int(diff)) kcal más de tu meta diaria."
        } else {
            return "En promedio comiste \(Int(abs(diff))) kcal menos de tu meta diaria."
        }
    }

    private func deleteWeight(at offsets: IndexSet) {
        let reversed = Array(weightEntries.reversed())
        for index in offsets {
            modelContext.delete(reversed[index])
        }
        try? modelContext.save()
    }
}
