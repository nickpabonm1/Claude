import SwiftUI

struct CapturedView: View {
    @EnvironmentObject var store: PokemonStore

    private var list: [PokemonEntry] { store.pokemon.filter { store.isCaptured($0.id) } }

    var body: some View {
        NavigationStack {
            Group {
                if list.isEmpty {
                    ContentUnavailableView("Sin capturas marcadas", systemImage: "circle.dashed",
                                           description: Text("Abre un Pokémon y marca su captura."))
                } else {
                    List {
                        Section {
                            VStack(alignment: .leading, spacing: 8) {
                                ProgressView(value: store.progress) {
                                    Text("\(store.capturedObtainableCount) de \(store.obtainable.count) conseguibles en Rojo Fuego")
                                        .font(.subheadline)
                                }
                                .tint(.red)
                                Text("\(list.count) marcados en total, incluidos los que necesitan intercambio.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)
                        }

                        Section("Marcados") {
                            ForEach(list) { entry in
                                NavigationLink {
                                    PokemonDetailView(entry: entry).environmentObject(store)
                                } label: {
                                    HStack(spacing: 12) {
                                        RemotePokemonImage(entry: entry, size: 52)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text("\(entry.numberText) \(entry.name)")
                                                .font(.subheadline.weight(.semibold))
                                            HStack(spacing: 4) {
                                                ForEach(entry.types, id: \.self) { TypeBadge(type: $0) }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Capturados \(list.count)")
        }
    }
}
