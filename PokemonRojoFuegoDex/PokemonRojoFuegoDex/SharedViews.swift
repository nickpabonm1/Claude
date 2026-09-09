import SwiftUI

/// Color de cada tipo, para las etiquetas.
enum TypeColor {
    static func of(_ type: String) -> Color {
        switch type {
        case "Fuego":     return .orange
        case "Agua":      return .blue
        case "Planta":    return .green
        case "Eléctrico": return .yellow
        case "Psíquico":  return .pink
        case "Hielo":     return .cyan
        case "Dragón":    return .indigo
        case "Siniestro": return .brown
        case "Hada":      return .pink
        case "Lucha":     return .red
        case "Veneno":    return .purple
        case "Tierra":    return .brown
        case "Volador":   return .mint
        case "Bicho":     return .green
        case "Roca":      return .gray
        case "Fantasma":  return .indigo
        case "Acero":     return .gray
        default:          return .secondary
        }
    }
}

struct TypeBadge: View {
    let type: String

    var body: some View {
        Text(type)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(TypeColor.of(type).opacity(0.20), in: Capsule())
            .foregroundStyle(TypeColor.of(type))
    }
}

struct AvailabilityBadge: View {
    let kind: Availability

    var body: some View {
        Label(kind.label, systemImage: kind.icon)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.18), in: Capsule())
            .foregroundStyle(color)
    }

    private var color: Color {
        switch kind {
        case .wild:                 return .green
        case .gift, .fixed:         return .blue
        case .npcTrade, .tradeOnly: return .purple
        case .roaming:              return .orange
        case .evolution:            return .teal
        case .leafgreen:            return .gray
        case .event:                return .pink
        }
    }
}

/// Barra de probabilidad: verde cuando es seguro, ámbar/rojo cuando es raro.
struct ChanceBar: View {
    let chance: Double

    var body: some View {
        VStack(alignment: .trailing, spacing: 3) {
            Text(chanceText)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(color)
            Capsule()
                .fill(.quaternary)
                .frame(width: 54, height: 5)
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(color)
                        .frame(width: max(4, 54 * min(chance, 100) / 100), height: 5)
                }
        }
    }

    private var chanceText: String {
        chance == chance.rounded() ? String(format: "%.0f %%", chance)
                                   : String(format: "%.1f %%", chance)
    }

    private var color: Color {
        switch chance {
        case 100...:  return .green
        case 20..<100: return .mint
        case 5..<20:  return .orange
        default:      return .red
        }
    }
}

/// Fila de un encuentro: dónde, con qué método, a qué nivel y con qué probabilidad.
struct EncounterRow: View {
    let encounter: Encounter
    var showsMethod = true

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(encounter.placeName)
                    .font(.subheadline.weight(.semibold))
                Text(encounter.zoneEn)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                HStack(spacing: 8) {
                    if showsMethod {
                        Label(encounter.method, systemImage: encounter.methodIcon)
                    }
                    Text(encounter.levelText)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                if !encounter.note.isEmpty {
                    Text(encounter.note)
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
            }
            Spacer(minLength: 8)
            ChanceBar(chance: encounter.chance)
        }
        .padding(.vertical, 6)
    }
}
