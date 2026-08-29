import SwiftUI
import SwiftData

struct SettingsView: View {
    @Bindable var profile: UserProfile
    @Environment(\.modelContext) private var modelContext

    @State private var apiKey: String = KeychainService.loadAPIKey() ?? ""
    @State private var savedConfirmation = false
    @AppStorage("anthropicModelID") private var modelID: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Perfil") {
                    Stepper("Edad: \(profile.age) años", value: $profile.age, in: 14...90)
                    Picker("Sexo", selection: $profile.sex) {
                        ForEach(BiologicalSex.allCases) { Text($0.label).tag($0) }
                    }
                    Stepper("Altura: \(Int(profile.heightCm)) cm", value: $profile.heightCm, in: 120...220, step: 1)
                    Picker("Actividad", selection: $profile.activityLevel) {
                        ForEach(ActivityLevel.allCases) { Text($0.title).tag($0) }
                    }
                }

                Section("Objetivo") {
                    Stepper(
                        "Peso objetivo: \(profile.goalWeightKg.formatted(.number.precision(.fractionLength(1)))) kg",
                        value: $profile.goalWeightKg, in: 35...250, step: 0.5
                    )
                    Stepper(
                        "Ritmo: \(profile.weeklyRateKg.formatted(.number.precision(.fractionLength(2)))) kg/semana",
                        value: $profile.weeklyRateKg, in: -1.0...1.0, step: 0.1
                    )
                }

                Section {
                    LabeledContent("Calorías diarias", value: "\(Int(profile.calorieTarget.dailyCalorieGoal)) kcal")
                    LabeledContent("Proteína", value: "\(Int(profile.calorieTarget.proteinGrams)) g")
                    LabeledContent("Carbohidratos", value: "\(Int(profile.calorieTarget.carbGrams)) g")
                    LabeledContent("Grasa", value: "\(Int(profile.calorieTarget.fatGrams)) g")
                    LabeledContent("BMR", value: "\(Int(profile.calorieTarget.bmr)) kcal")
                    LabeledContent("TDEE", value: "\(Int(profile.calorieTarget.tdee)) kcal")
                } header: {
                    Text("Plan calculado")
                } footer: {
                    Text("Se recalcula automáticamente según tu perfil actual.")
                }

                Section {
                    SecureField("Clave de API de Anthropic", text: $apiKey)
                        .textContentType(.password)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)

                    Button("Guardar clave") {
                        KeychainService.saveAPIKey(apiKey)
                        savedConfirmation = true
                    }
                    .disabled(apiKey.isEmpty)

                    if !apiKey.isEmpty {
                        Button("Eliminar clave", role: .destructive) {
                            KeychainService.deleteAPIKey()
                            apiKey = ""
                        }
                    }
                } header: {
                    Text("Análisis de fotos con IA")
                } footer: {
                    Text("Tu clave se guarda de forma segura en el Llavero de tu iPhone y solo se usa para analizar tus fotos de comida. Obtén una clave en console.anthropic.com.")
                }

                Section {
                    TextField("ID del modelo (opcional)", text: $modelID)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                } header: {
                    Text("Modelo de IA (avanzado)")
                } footer: {
                    Text("Déjalo vacío para usar el modelo por defecto (\(FoodVisionService.defaultModel)). Cámbialo solo si Anthropic publica un nuevo identificador de modelo con soporte de visión.")
                }
            }
            .navigationTitle("Ajustes")
            .onChange(of: profile.age) { saveProfile() }
            .onChange(of: profile.sex) { saveProfile() }
            .onChange(of: profile.heightCm) { saveProfile() }
            .onChange(of: profile.activityLevel) { saveProfile() }
            .onChange(of: profile.goalWeightKg) { saveProfile() }
            .onChange(of: profile.weeklyRateKg) { saveProfile() }
            .alert("Clave guardada", isPresented: $savedConfirmation) {
                Button("OK", role: .cancel) { }
            }
        }
    }

    private func saveProfile() {
        try? modelContext.save()
    }
}
