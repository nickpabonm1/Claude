import SwiftUI
struct PokedexView: View {
    @EnvironmentObject var store:PokemonStore
    @State var q=""; @State var committed=""; @State var selected:PokemonEntry?
    let cols=[GridItem(.adaptive(minimum:150),spacing:12)]
    var filtered:[PokemonEntry]{
        let s=committed.lowercased().trimmingCharacters(in:.whitespacesAndNewlines)
        return store.pokemon.filter{ p in s.isEmpty || p.name.lowercased().contains(s) ||
            p.numberText.lowercased().contains(s) || p.mainRoute.lowercased().contains(s) ||
            p.encounters.contains{$0.zone.lowercased().contains(s)} }
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing:14) {
                    HStack {
                        VStack(alignment:.leading){ Text("POKÉDEX").font(.largeTitle.weight(.black))
                            Text("Rojo Fuego • Kanto + Archi7").font(.caption).foregroundStyle(.secondary)}
                        Spacer(); Text("\(filtered.count)").font(.title2.bold())
                    }.padding().background(.red.gradient,in:RoundedRectangle(cornerRadius:22)).foregroundStyle(.white)
                    HStack {
                        TextField("Pokémon, número o ruta…",text:$q).textFieldStyle(.roundedBorder)
                            .onSubmit{committed=q}
                        Button("Buscar"){committed=q}.buttonStyle(.borderedProminent).tint(.red)
                    }
                    LazyVGrid(columns:cols,spacing:12){
                        ForEach(filtered){p in Button{selected=p} label:{PokemonCard(p:p,c:store.captured.contains(p.id))}.buttonStyle(.plain)}
                    }
                }.padding()
            }.navigationTitle("Rojo Fuego").navigationBarTitleDisplayMode(.inline)
            .sheet(item:$selected){PokemonDetailView(entry:$0).environmentObject(store)}
        }
    }
}
struct PokemonCard:View{
    let p:PokemonEntry;let c:Bool
    var body:some View{VStack(alignment:.leading,spacing:6){
        ZStack(alignment:.topTrailing){RemotePokemonImage(entry:p,size:135)
            if c{Image(systemName:"checkmark.seal.fill").foregroundStyle(.green).padding(6)}}
        Text(p.numberText).font(.caption2).foregroundStyle(.secondary)
        Text(p.name).font(.headline)
        Text(p.type).font(.caption).foregroundStyle(.secondary)
        Label(p.mainRoute.isEmpty ? "Sin ruta directa":p.mainRoute,systemImage:"mappin.and.ellipse")
            .font(.caption2).foregroundStyle(.secondary).lineLimit(2)
    }.padding(10).background(.background,in:RoundedRectangle(cornerRadius:18)).shadow(color:.black.opacity(0.06),radius:8,y:4)}
}
