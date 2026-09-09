import SwiftUI
struct RemotePokemonImage: View {
    let entry: PokemonEntry; var size:CGFloat=120
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius:size*0.2).fill(.thinMaterial)
            AsyncImage(url:URL(string:entry.imageURL)){ phase in
                if let image=phase.image { image.resizable().scaledToFit().padding(8) }
                else if phase.error != nil { fallback } else { ProgressView() }
            }
        }.frame(width:size,height:size)
    }
    var fallback: some View {
        VStack { Image(systemName:"circle.circle.fill").font(.system(size:size*0.34)).foregroundStyle(.red)
            Text(entry.name.prefix(2).uppercased()).font(.headline.bold()) }
    }
}
