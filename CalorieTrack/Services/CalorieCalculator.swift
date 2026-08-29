import Foundation

enum BiologicalSex: String, Codable, CaseIterable, Identifiable {
    case male, female

    var id: String { rawValue }

    var label: String {
        switch self {
        case .male: return "Hombre"
        case .female: return "Mujer"
        }
    }
}

enum ActivityLevel: String, Codable, CaseIterable, Identifiable {
    case sedentary, light, moderate, active, veryActive

    var id: String { rawValue }

    /// Multiplicador de Harris/Mifflin sobre el BMR para estimar el gasto diario total.
    var multiplier: Double {
        switch self {
        case .sedentary: return 1.2
        case .light: return 1.375
        case .moderate: return 1.55
        case .active: return 1.725
        case .veryActive: return 1.9
        }
    }

    var title: String {
        switch self {
        case .sedentary: return "Sedentario (poco o nada de ejercicio)"
        case .light: return "Ligero (ejercicio 1-3 días/semana)"
        case .moderate: return "Moderado (ejercicio 3-5 días/semana)"
        case .active: return "Activo (ejercicio 6-7 días/semana)"
        case .veryActive: return "Muy activo (trabajo físico o 2 sesiones/día)"
        }
    }
}

enum WeightGoalDirection: String, Codable, CaseIterable, Identifiable {
    case lose, maintain, gain

    var id: String { rawValue }

    var title: String {
        switch self {
        case .lose: return "Bajar de peso"
        case .maintain: return "Mantener peso"
        case .gain: return "Subir de peso"
        }
    }
}

struct CalorieTarget {
    let bmr: Double
    let tdee: Double
    let dailyCalorieGoal: Double
    let proteinGrams: Double
    let fatGrams: Double
    let carbGrams: Double
    let isBelowSafeFloor: Bool
}

/// Cálculos de metabolismo y metas calóricas.
/// BMR: fórmula de Mifflin-St Jeor. Regla de conversión: ~7700 kcal ≈ 1 kg de grasa corporal.
enum CalorieCalculator {
    static let kcalPerKgFat: Double = 7700
    static let safeFloorMale: Double = 1500
    static let safeFloorFemale: Double = 1200

    static func bmr(sex: BiologicalSex, weightKg: Double, heightCm: Double, age: Int) -> Double {
        let base = 10 * weightKg + 6.25 * heightCm - 5 * Double(age)
        return sex == .male ? base + 5 : base - 161
    }

    static func tdee(bmr: Double, activity: ActivityLevel) -> Double {
        bmr * activity.multiplier
    }

    /// - Parameter weeklyRateKg: negativo para bajar de peso, positivo para subir, 0 para mantener.
    static func dailyTarget(
        sex: BiologicalSex,
        weightKg: Double,
        heightCm: Double,
        age: Int,
        activity: ActivityLevel,
        weeklyRateKg: Double
    ) -> CalorieTarget {
        let bmrValue = bmr(sex: sex, weightKg: weightKg, heightCm: heightCm, age: age)
        let tdeeValue = tdee(bmr: bmrValue, activity: activity)
        let dailyDelta = (weeklyRateKg * kcalPerKgFat) / 7.0

        let floor = sex == .male ? safeFloorMale : safeFloorFemale
        let rawTarget = tdeeValue + dailyDelta
        let belowFloor = rawTarget < floor
        let target = belowFloor ? floor : rawTarget

        let proteinPerKg = weeklyRateKg < 0 ? 2.0 : 1.6
        let proteinGrams = weightKg * proteinPerKg
        let fatGrams = (target * 0.25) / 9.0
        let proteinCalories = proteinGrams * 4
        let fatCalories = fatGrams * 9
        let carbCalories = max(target - proteinCalories - fatCalories, 0)
        let carbGrams = carbCalories / 4

        return CalorieTarget(
            bmr: bmrValue,
            tdee: tdeeValue,
            dailyCalorieGoal: target.rounded(),
            proteinGrams: proteinGrams.rounded(),
            fatGrams: fatGrams.rounded(),
            carbGrams: carbGrams.rounded(),
            isBelowSafeFloor: belowFloor
        )
    }

    /// Fecha estimada para alcanzar el peso objetivo al ritmo semanal indicado.
    static func projectedDate(
        currentWeightKg: Double,
        goalWeightKg: Double,
        weeklyRateKg: Double,
        from date: Date = Date()
    ) -> Date? {
        guard weeklyRateKg != 0 else { return nil }
        let delta = goalWeightKg - currentWeightKg
        guard (delta < 0 && weeklyRateKg < 0) || (delta > 0 && weeklyRateKg > 0) else { return nil }
        let weeks = delta / weeklyRateKg
        return Calendar.current.date(byAdding: .day, value: Int((weeks * 7).rounded()), to: date)
    }
}
