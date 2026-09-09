import SwiftUI
struct PokemonDetailView:View{
    @EnvironmentObject var store:PokemonStore; @Environment(\.dismiss) var dismiss
    let entry:PokemonEntry
    var body:some View{NavigationStack{ScrollView{VStack(alignment:.leading,spacing:18){
        HStack(spacing:16){RemotePokemonImage(entry:entry,size:150)
            VStack(alignment:.leading){Text(entry.numberText).font(.caption).foregroundStyle(.secondary)
                Text(entry.name).font(.largeTitle.weight(.black));Text(entry.type).font(.subheadline.bold())
                Button{store.toggle(entry.id)}label:{Label(store.captured.contains(entry.id) ? "Capturado":"Marcar capturado",
                    systemImage:store.captured.contains(entry.id) ? "checkmark.seal.fill":"circle")}
                    .buttonStyle(.borderedProminent).tint(store.captured.contains(entry.id) ? .green:.red)}}
        if let b=entry.bestEncounter{GroupBox("Mejor zona"){VStack(alignment:.leading){
            Text(b.zone).font(.headline);Text(b.details).foregroundStyle(.secondary)
            Text("\(b.probability) • \(b.odds)").font(.title3.bold()).foregroundStyle(.red)}}}
        GroupBox("Dónde encontrarlo"){if entry.encounters.isEmpty{
            Text(entry.special.isEmpty ? "No tiene encuentro salvaje directo cargado.":entry.special)
        }else{VStack(spacing:0){ForEach(entry.encounters){e in HStack(alignment:.top){
            VStack(alignment:.leading){Text(e.zone).fontWeight(.semibold);Text(e.details).font(.caption).foregroundStyle(.secondary)}
            Spacer();VStack(alignment:.trailing){Text(e.probability).font(.headline).foregroundStyle(.red);Text(e.odds).font(.caption2).foregroundStyle(.secondary)}
        }.padding(.vertical,8);Divider()}}}}
        GroupBox("Cómo conseguirlo / capturarlo"){Text(entry.howToCatch.isEmpty ? "Baja sus PS y aplica un estado si es posible.":entry.howToCatch)}
    }.padding()}.navigationTitle(entry.name).navigationBarTitleDisplayMode(.inline)
      .toolbar{ToolbarItem(placement:.topBarTrailing){Button("Cerrar"){dismiss()}}}}}
}
