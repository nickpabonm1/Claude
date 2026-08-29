import SwiftUI
import SwiftData

struct OnboardingView: View {
    @Environment(\.modelContext) private var modelContext

    @State private var step = 0
    @State private var age = 30
    @State private var sex: BiologicalSex = .male
    @State private var heightCm = 170.0
    @State private var currentWeightKg = 75.0
    @State private var goalWeightKg = 70.0
    @State private var activityLevel: ActivityLevel = .light
    @State private var direction: WeightGoalDirection = .lose
    @State private var weeklyRateMagnitude = 0.5

    private var weeklyRateKg: Double {
        switch direction {
        case .lose: return -weeklyRateMagnitude
        case .maintain: return 0
        case .gain: return weeklyRateMagnitude
        }
    }

    private var preview: CalorieTarget {
        CalorieCalculator.dailyTarget(
            sex: sex,
            weightKg: currentWeightKg,
            heightCm: heightCm,
            age: age,
            activity: activityLevel,
            weeklyRateKg: weeklyRateKg
        )
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ProgressView(value: Double(step + 1), total: 5)
                    .padding()

                Group {
                    switch step {
                    case 0: basicsStep
                    case 1: bodyStep
                    case 2: activityStep
                    case 3: goalStep
                    default: summaryStep
                    }
                }

                HStack {
                    if step > 0 {
                        Button("Atrás") { step -= 1 }
                    }
                    Spacer()
                    Button(step < 4 ? "Siguiente" : "Comenzar") {
                        if step < 4 {
                            step += 1
                        } else {
                            saveProfile()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            }
            .navigationTitle("Configura tu perfil")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var basicsStep: some View {
        Form {
            Section("Edad") {
                Stepper("Edad: \(age) años", value: $age, in: 14...90)
            }
            Section {
                Picker("Sexo", selection: $sex) {
                    ForEach(BiologicalSex.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)
            } header: {
                Text("Sexo biológico")
            } footer: {
                Text("Se usa para calcular tu metabolismo basal con mayor precisión (fórmula de Mifflin-St Jeor).")
            }
        }
    }

    private var bodyStep: some View {
        Form {
            Section("Altura") {
                Stepper("Altura: \(Int(heightCm)) cm", value: $heightCm, in: 120...220, step: 1)
            }
            Section("Peso actual") {
                Stepper(
                    "Peso actual: \(currentWeightKg.formatted(.number.precision(.fractionLength(1)))) kg",
                    value: $currentWeightKg, in: 35...250, step: 0.5
                )
            }
        }
    }

    private var activityStep: some View {
        Form {
            Section("Nivel de actividad") {
                Picker("Actividad", selection: $activityLevel) {
                    ForEach(ActivityLevel.allCases) { level in
                        Text(level.title).tag(level)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }
        }
    }

    private var goalStep: some View {
        Form {
            Section("¿Cuál es tu objetivo?") {
                Picker("Objetivo", selection: $direction) {
                    ForEach(WeightGoalDirection.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
            }

            if direction != .maintain {
                Section("Peso objetivo") {
                    Stepper(
                        "Peso objetivo: \(goalWeightKg.formatted(.number.precision(.fractionLength(1)))) kg",
                        value: $goalWeightKg, in: 35...250, step: 0.5
                    )
                }
                Section {
                    Stepper(
                        "\(direction == .lose ? "Bajar" : "Subir") \(weeklyRateMagnitude.formatted(.number.precision(.fractionLength(2)))) kg/semana",
                        value: $weeklyRateMagnitude, in: 0.1...1.0, step: 0.1
                    )
                    if weeklyRateMagnitude > 0.8 {
                        Label(
                            "Un ritmo tan alto puede ser difícil de sostener. Se recomienda 0.25–0.75 kg/semana.",
                            systemImage: "exclamationmark.triangle"
                        )
                        .font(.caption)
                        .foregroundStyle(.orange)
                    }
                } header: {
                    Text("Ritmo semanal")
                }
            } else {
                Section {
                    Text("Mantendremos tu peso actual (\(currentWeightKg.formatted(.number.precision(.fractionLength(1)))) kg) como objetivo.")
                }
                .onAppear { goalWeightKg = currentWeightKg }
            }
        }
    }

    private var summaryStep: some View {
        Form {
            Section("Tu plan diario") {
                SummaryRow(title: "Calorías diarias", value: "\(Int(preview.dailyCalorieGoal)) kcal")
                SummaryRow(title: "Proteína", value: "\(Int(preview.proteinGrams)) g")
                SummaryRow(title: "Carbohidratos", value: "\(Int(preview.carbGrams)) g")
                SummaryRow(title: "Grasas", value: "\(Int(preview.fatGrams)) g")
                SummaryRow(title: "Metabolismo basal (BMR)", value: "\(Int(preview.bmr)) kcal")
                SummaryRow(title: "Gasto total diario (TDEE)", value: "\(Int(preview.tdee)) kcal")
                if let projected = CalorieCalculator.projectedDate(
                    currentWeightKg: currentWeightKg,
                    goalWeightKg: goalWeightKg,
                    weeklyRateKg: weeklyRateKg
                ) {
                    SummaryRow(title: "Fecha estimada de meta", value: projected.formatted(date: .abbreviated, time: .omitted))
                }
            }

            if preview.isBelowSafeFloor {
                Section {
                    Label(
                        "Ajustamos tu meta a un mínimo seguro. Consulta a un profesional de salud antes de seguir un déficit mayor.",
                        systemImage: "heart.text.square"
                    )
                    .font(.caption)
                    .foregroundStyle(.red)
                }
            }

            Section {
                Text("Esto es una estimación, no un consejo médico. Podrás ajustar tu perfil en cualquier momento desde Ajustes.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func saveProfile() {
        let profile = UserProfile(
            age: age,
            sex: sex,
            heightCm: heightCm,
            currentWeightKg: currentWeightKg,
            goalWeightKg: direction == .maintain ? currentWeightKg : goalWeightKg,
            activityLevel: activityLevel,
            weeklyRateKg: weeklyRateKg
        )
        modelContext.insert(profile)
        modelContext.insert(WeightEntry(weightKg: currentWeightKg))
        try? modelContext.save()
    }
}

private struct SummaryRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).bold()
        }
    }
}
