import Foundation

@MainActor
final class PokemonStore: ObservableObject {
    @Published private(set) var pokemon: [PokemonEntry] = []
    @Published private(set) var zones: [Zone] = []
    @Published private(set) var types: [String] = []
    @Published var captured: Set<Int> = []

    private let capturedKey = "captured"

    init() {
        load()
        captured = Set(UserDefaults.standard.array(forKey: capturedKey) as? [Int] ?? [])
    }

    private func load() {
        guard let url = Bundle.main.url(forResource: "pokemon_data", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([PokemonEntry].self, from: data)
        else { return }

        pokemon = decoded.sorted { $0.id < $1.id }
        types = Set(pokemon.flatMap(\.types)).sorted()
        zones = Self.buildZones(from: pokemon)
    }

    private static func buildZones(from pokemon: [PokemonEntry]) -> [Zone] {
        var byZone: [String: Zone] = [:]
        for entry in pokemon {
            for encounter in entry.encounters {
                var zone = byZone[encounter.zone] ?? Zone(id: encounter.zone,
                                                          name: encounter.zone,
                                                          nameEn: encounter.zoneEn,
                                                          region: encounter.region,
                                                          rows: [])
                zone.rows.append(ZoneRow(entry: entry, encounter: encounter))
                byZone[encounter.zone] = zone
            }
        }
        return byZone.values
            .map { zone in
                var zone = zone
                zone.rows.sort {
                    if $0.encounter.chance != $1.encounter.chance {
                        return $0.encounter.chance > $1.encounter.chance
                    }
                    return $0.entry.id < $1.entry.id
                }
                return zone
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    // MARK: - Progreso

    func toggle(_ id: Int) {
        if captured.contains(id) { captured.remove(id) } else { captured.insert(id) }
        UserDefaults.standard.set(Array(captured), forKey: capturedKey)
    }

    func isCaptured(_ id: Int) -> Bool { captured.contains(id) }

    /// Solo cuentan los que se pueden conseguir jugando a Rojo Fuego.
    var obtainable: [PokemonEntry] { pokemon.filter { $0.kind.isObtainableInGame } }

    var capturedObtainableCount: Int { obtainable.filter { captured.contains($0.id) }.count }

    var progress: Double {
        obtainable.isEmpty ? 0 : Double(capturedObtainableCount) / Double(obtainable.count)
    }

    func zones(for region: String) -> [Zone] { zones.filter { $0.region == region } }

    /// Kanto primero, después las Islas Sete.
    var regions: [String] {
        let present = Set(zones.map(\.region))
        return ["Kanto", "Islas Sete"].filter(present.contains)
            + present.subtracting(["Kanto", "Islas Sete"]).sorted()
    }
}
