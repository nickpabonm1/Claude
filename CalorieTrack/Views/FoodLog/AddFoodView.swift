import SwiftUI
import PhotosUI
import SwiftData
import UIKit

struct AddFoodView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var photoItem: PhotosPickerItem?
    @State private var selectedImage: UIImage?
    @State private var isAnalyzing = false
    @State private var analysisError: String?

    @State private var name = ""
    @State private var mealType: MealType = .snack
    @State private var calories = 0.0
    @State private var protein = 0.0
    @State private var carbs = 0.0
    @State private var fat = 0.0
    @State private var notes = ""
    @State private var source: EntrySource = .manual

    private let visionService = FoodVisionService()

    var body: some View {
        NavigationStack {
            Form {
                Section("Foto de la comida") {
                    if let selectedImage {
                        Image(uiImage: selectedImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 220)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .frame(maxWidth: .infinity)
                    }

                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Label(selectedImage == nil ? "Elegir foto" : "Cambiar foto", systemImage: "photo.on.rectangle")
                    }

                    if selectedImage != nil {
                        Button {
                            analyzePhoto()
                        } label: {
                            HStack {
                                if isAnalyzing {
                                    ProgressView()
                                        .padding(.trailing, 4)
                                }
                                Label(isAnalyzing ? "Analizando..." : "Analizar con IA", systemImage: "sparkles")
                            }
                        }
                        .disabled(isAnalyzing)
                    }

                    if let analysisError {
                        Text(analysisError)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }

                Section("Detalles") {
                    TextField("Nombre del alimento", text: $name)
                    Picker("Comida", selection: $mealType) {
                        ForEach(MealType.allCases) { Text($0.title).tag($0) }
                    }
                }

                Section("Calorías y macros") {
                    LabeledNumberField(title: "Calorías (kcal)", value: $calories)
                    LabeledNumberField(title: "Proteína (g)", value: $protein)
                    LabeledNumberField(title: "Carbohidratos (g)", value: $carbs)
                    LabeledNumberField(title: "Grasa (g)", value: $fat)
                }

                Section("Notas") {
                    TextField("Notas opcionales", text: $notes, axis: .vertical)
                }
            }
            .navigationTitle("Agregar comida")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { save() }
                        .disabled(name.isEmpty || calories <= 0)
                }
            }
            .onChange(of: photoItem) { _, newItem in
                Task {
                    if let newItem, let data = try? await newItem.loadTransferable(type: Data.self) {
                        selectedImage = UIImage(data: data)
                        analysisError = nil
                    }
                }
            }
        }
    }

    private func analyzePhoto() {
        guard let selectedImage else { return }
        isAnalyzing = true
        analysisError = nil
        Task {
            do {
                let result = try await visionService.analyze(image: selectedImage)
                name = result.foodName
                calories = result.calories
                protein = result.proteinGrams
                carbs = result.carbGrams
                fat = result.fatGrams
                notes = "\(result.estimatedPortion) · Confianza: \(result.confidence). \(result.notes)"
                source = .photoAI
            } catch {
                analysisError = error.localizedDescription
            }
            isAnalyzing = false
        }
    }

    private func save() {
        let entry = FoodEntry(
            name: name,
            mealType: mealType,
            calories: calories,
            proteinGrams: protein,
            carbGrams: carbs,
            fatGrams: fat,
            source: source,
            notes: notes,
            photoData: selectedImage?.jpegData(compressionQuality: 0.6)
        )
        modelContext.insert(entry)
        try? modelContext.save()
        dismiss()
    }
}

private struct LabeledNumberField: View {
    let title: String
    @Binding var value: Double

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            TextField(title, value: $value, format: .number)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 100)
        }
    }
}
