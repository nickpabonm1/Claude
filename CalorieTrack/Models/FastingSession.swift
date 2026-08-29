import Foundation
import SwiftData

enum FastingProtocolType: String, Codable, CaseIterable, Identifiable {
    case sixteenEight, eighteenSix, twentyFour, custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sixteenEight: return "16:8"
        case .eighteenSix: return "18:6"
        case .twentyFour: return "20:4"
        case .custom: return "Personalizado"
        }
    }

    var targetHours: Double {
        switch self {
        case .sixteenEight: return 16
        case .eighteenSix: return 18
        case .twentyFour: return 20
        case .custom: return 16
        }
    }
}

@Model
final class FastingSession {
    var startDate: Date
    var endDate: Date?
    var targetHours: Double
    var protocolType: FastingProtocolType

    init(startDate: Date = .now, endDate: Date? = nil, targetHours: Double, protocolType: FastingProtocolType) {
        self.startDate = startDate
        self.endDate = endDate
        self.targetHours = targetHours
        self.protocolType = protocolType
    }

    var isActive: Bool { endDate == nil }

    var elapsed: TimeInterval {
        (endDate ?? .now).timeIntervalSince(startDate)
    }

    var progress: Double {
        guard targetHours > 0 else { return 0 }
        return min(elapsed / (targetHours * 3600), 1.0)
    }
}
