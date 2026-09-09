import SwiftUI
struct CapturedView:View{
    @EnvironmentObject var store:PokemonStore
    var list:[PokemonEntry]{store.pokemon.filter{store.captured.contains($0.id)}}
    var body:some View{NavigationStack{Group{if list.isEmpty{ContentUnavailableView("Sin capturas marcadas",systemImage:"circle.dashed",
        description:Text("Abre un Pokémon y marca su captura."))}else{List(list){p in NavigationLink{PokemonDetailView(entry:p).environmentObject(store)}label:{
            HStack{RemotePokemonImage(entry:p,size:52);Text("\(p.numberText) \(p.name)")}}}}}.navigationTitle("Capturados \(list.count)")}}
}
