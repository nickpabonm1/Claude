import Foundation
@MainActor final class PokemonStore: ObservableObject {
    @Published var pokemon:[PokemonEntry]=[]
    @Published var captured:Set<Int>=[]
    init(){ load(); captured=Set(UserDefaults.standard.array(forKey:"captured") as? [Int] ?? []) }
    func load(){
        guard let u=Bundle.main.url(forResource:"pokemon_data",withExtension:"json"),
              let d=try? Data(contentsOf:u),
              let p=try? JSONDecoder().decode([PokemonEntry].self,from:d) else { return }
        pokemon=p.sorted{$0.id<$1.id}
    }
    func toggle(_ id:Int){ if captured.contains(id){captured.remove(id)}else{captured.insert(id)}
        UserDefaults.standard.set(Array(captured),forKey:"captured") }
    func routeNames()->[String]{ Array(Set(pokemon.flatMap{$0.encounters.map(\.zone)})).sorted() }
}
