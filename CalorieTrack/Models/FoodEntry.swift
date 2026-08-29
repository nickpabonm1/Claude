import Foundation
import SwiftData

enum MealType: String, Codable, CaseIterable, Identifiable {
    case breakfast, lunch, dinner, snack

    var id: String { rawValue }

    var title: String {
        switch self {
        case .breakfast: return "Desayuno"
        case .lunch: return "Almuerzo"
        case .dinner: return "Cena"
        case .snack: return "Snack"
        }
    }
}

enum EntrySource: String, Codable {
    case photoAI, manual
}

@Model
final class FoodEntry {
    var name: String
    var date: Date
    var mealType: MealType
    var calories: Double
    var proteinGrams: Double
    var carbGrams: Double
    var fatGrams: Double
    var source: EntrySource
    var notes: String
    @Attribute(.externalStorage) var photoData: Data?

    init(
        name: String,
        date: Date = .now,
        mealType: MealType,
        calories: Double,
        proteinGrams: Double,
        carbGrams: Double,
        fatGrams: Double,
        source: EntrySource,
        notes: String = "",
        photoData: Data? = nil
    ) {
        self.name = name
        self.date = date
        self.mealType = mealType
        self.calories = calories
        self.proteinGrams = proteinGrams
        self.carbGrams = carbGrams
        self.fatGrams = fatGrams
        self.source = source
        self.notes = notes
        self.photoData = photoData
    }
}
