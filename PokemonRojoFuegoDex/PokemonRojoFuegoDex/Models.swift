import Foundation

/// Un sitio donde aparece un Pokémon, con su método, niveles y probabilidad reales del juego.
struct Encounter: Codable, Hashable, Identifiable {
    let zone: String
    let zoneEn: String
    let area: String
    let region: String
    let method: String
    let methodKey: String
    let minLevel: Int
    let maxLevel: Int
    let chance: Double
    let note: String

    var id: String { "\(zone)|\(area)|\(methodKey)|\(minLevel)|\(chance)|\(note)" }

    var placeName: String { area.isEmpty ? zone : "\(zone) · \(area)" }

    var levelText: String {
        minLevel == maxLevel ? "Nv. \(minLevel)" : "Nv. \(minLevel)-\(maxLevel)"
    }

    var chanceText: String {
        chance == chance.rounded() ? String(format: "%.0f %%", chance)
                                   : String(format: "%.1f %%", chance)
    }

    /// Los regalos, encuentros fijos e intercambios no fallan; los salvajes sí.
    var isGuaranteed: Bool { chance >= 100 }

    var isWild: Bool {
        ["walk", "surf", "rock-smash", "old-rod", "good-rod", "super-rod"].contains(methodKey)
    }

    var methodIcon: String {
        switch methodKey {
        case "walk": return "leaf.fill"
        case "surf": return "water.waves"
        case "rock-smash": return "hammer.fill"
        case "old-rod", "good-rod", "super-rod": return "figure.fishing"
        case "gift", "gift-egg": return "gift.fill"
        case "npc-trade": return "arrow.left.arrow.right"
        case "pokeflute", "static": return "sparkles"
        case "roaming-grass": return "figure.run"
        default: return "mappin.and.ellipse"
        }
    }
}

/// De qué forma se consigue el Pokémon en Rojo Fuego.
enum Availability: String {
    case wild, gift, fixed = "static", npcTrade = "npc-trade", roaming
    case evolution, leafgreen, event, tradeOnly = "trade-only"

    var label: String {
        switch self {
        case .wild:      return "Salvaje"
        case .gift:      return "Regalo"
        case .fixed:     return "Fijo"
        case .npcTrade:  return "Intercambio PNJ"
        case .roaming:   return "Errante"
        case .evolution: return "Evolución"
        case .leafgreen: return "Solo Verde Hoja"
        case .event:     return "Evento"
        case .tradeOnly: return "Intercambio"
        }
    }

    var icon: String {
        switch self {
        case .wild:      return "leaf.fill"
        case .gift:      return "gift.fill"
        case .fixed:     return "sparkles"
        case .npcTrade:  return "arrow.left.arrow.right"
        case .roaming:   return "figure.run"
        case .evolution: return "arrow.triangle.branch"
        case .leafgreen: return "leaf.arrow.circlepath"
        case .event:     return "star.fill"
        case .tradeOnly: return "arrow.left.arrow.right.circle"
        }
    }

    /// Lo que el jugador puede conseguir por su cuenta dentro de Rojo Fuego.
    var isObtainableInGame: Bool {
        switch self {
        case .leafgreen, .event, .tradeOnly: return false
        default: return true
        }
    }
}

struct PokemonEntry: Codable, Hashable, Identifiable {
    let id: Int
    let name: String
    let types: [String]
    let imageURL: String
    let availability: String
    let howToGet: String
    let evolutionNote: String
    let encounters: [Encounter]

    var numberText: String { String(format: "#%03d", id) }

    var kind: Availability { Availability(rawValue: availability) ?? .tradeOnly }

    var typeText: String { types.joined(separator: " / ") }

    /// El encuentro más útil: lo garantizado primero y, si no, lo más probable.
    var bestEncounter: Encounter? {
        encounters.filter { $0.isGuaranteed }.first
            ?? encounters.max(by: { $0.chance < $1.chance })
    }

    var zoneNames: [String] {
        var seen = Set<String>()
        return encounters.compactMap { seen.insert($0.zone).inserted ? $0.zone : nil }
    }

    func matches(_ query: String) -> Bool {
        let q = query.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return true }
        if name.lowercased().contains(q) || numberText.contains(q) { return true }
        if types.contains(where: { $0.lowercased().contains(q) }) { return true }
        return encounters.contains {
            $0.zone.lowercased().contains(q) || $0.zoneEn.lowercased().contains(q)
        }
    }
}

/// Una zona del juego con todo lo que aparece en ella.
struct Zone: Identifiable {
    let id: String
    let name: String
    let nameEn: String
    let region: String
    var rows: [ZoneRow]

    var wildCount: Int { rows.filter { $0.encounter.isWild }.count }
}

struct ZoneRow: Identifiable {
    let entry: PokemonEntry
    let encounter: Encounter
    var id: String { "\(entry.id)-\(encounter.id)" }
}

/// Encuentros de un Pokémon agrupados por método (los key paths no funcionan con tuplas).
struct EncounterGroup: Identifiable {
    let id: String
    let icon: String
    let encounters: [Encounter]

    var method: String { id }
}

/// Pokémon de una zona agrupados por método.
struct ZoneMethodGroup: Identifiable {
    let id: String
    let icon: String
    let rows: [ZoneRow]

    var method: String { id }
}

extension Array where Element == Encounter {
    func groupedByMethod() -> [EncounterGroup] {
        var order: [String] = []
        var byMethod: [String: [Encounter]] = [:]
        for encounter in self {
            if byMethod[encounter.method] == nil { order.append(encounter.method) }
            byMethod[encounter.method, default: []].append(encounter)
        }
        return order.map { method in
            EncounterGroup(id: method,
                           icon: byMethod[method]?.first?.methodIcon ?? "mappin.and.ellipse",
                           encounters: byMethod[method] ?? [])
        }
    }
}

extension Array where Element == ZoneRow {
    func groupedByMethod() -> [ZoneMethodGroup] {
        var order: [String] = []
        var byMethod: [String: [ZoneRow]] = [:]
        for row in self {
            if byMethod[row.encounter.method] == nil { order.append(row.encounter.method) }
            byMethod[row.encounter.method, default: []].append(row)
        }
        return order.map { method in
            ZoneMethodGroup(id: method,
                            icon: byMethod[method]?.first?.encounter.methodIcon ?? "mappin.and.ellipse",
                            rows: byMethod[method] ?? [])
        }
    }
}
