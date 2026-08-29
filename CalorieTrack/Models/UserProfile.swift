import Foundation
import SwiftData

@Model
final class UserProfile {
    var name: String
    var age: Int
    var sex: BiologicalSex
    var heightCm: Double
    var currentWeightKg: Double
    var goalWeightKg: Double
    var activityLevel: ActivityLevel
    /// Negativo para bajar de peso, positivo para subir, 0 para mantener.
    var weeklyRateKg: Double
    var createdAt: Date

    init(
        name: String = "",
        age: Int,
        sex: BiologicalSex,
        heightCm: Double,
        currentWeightKg: Double,
        goalWeightKg: Double,
        activityLevel: ActivityLevel,
        weeklyRateKg: Double,
        createdAt: Date = .now
    ) {
        self.name = name
        self.age = age
        self.sex = sex
        self.heightCm = heightCm
        self.currentWeightKg = currentWeightKg
        self.goalWeightKg = goalWeightKg
        self.activityLevel = activityLevel
        self.weeklyRateKg = weeklyRateKg
        self.createdAt = createdAt
    }

    var calorieTarget: CalorieTarget {
        CalorieCalculator.dailyTarget(
            sex: sex,
            weightKg: currentWeightKg,
            heightCm: heightCm,
            age: age,
            activity: activityLevel,
            weeklyRateKg: weeklyRateKg
        )
    }
}
