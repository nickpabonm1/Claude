import Foundation
struct PokemonEncounter: Codable, Hashable, Identifiable {
    var id: String { "\(zone)-\(details)-\(probability)" }
    let zone: String; let details: String; let probability: String; let odds: String
}
struct PokemonEntry: Codable, Hashable, Identifiable {
    let id: Int; let name: String; let type: String; let mainRoute: String
    let howToCatch: String; let special: String; let imageURL: String
    let encounters: [PokemonEncounter]
    var numberText: String { String(format:"#%03d",id) }
    var isWild: Bool { !encounters.isEmpty }
    var bestEncounter: PokemonEncounter? {
        let x=encounters.compactMap { e -> (PokemonEncounter,Double)? in
            Double(e.probability.replacingOccurrences(of:"%",with:"")).map{(e,$0)}
        }
        return x.max(by:{$0.1<$1.1})?.0 ?? encounters.first
    }
}
