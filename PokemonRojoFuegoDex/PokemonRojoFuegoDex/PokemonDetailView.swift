import SwiftUI

struct PokemonDetailView: View {
    @EnvironmentObject var store: PokemonStore
    @Environment(\.dismiss) private var dismiss
    let entry: PokemonEntry

    /// Encuentros agrupados por método, respetando el orden con el que vienen.
    private var groups: [EncounterGroup] { entry.encounters.groupedByMethod() }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    head
                    howToGet
                    if entry.encounters.isEmpty {
                        noEncounters
                    } else {
                        ForEach(groups) { group in
                            GroupBox {
                                VStack(spacing: 0) {
                                    ForEach(group.encounters.indices, id: \.self) { index in
                                        EncounterRow(encounter: group.encounters[index], showsMethod: false)
                                        if index < group.encounters.count - 1 { Divider() }
                                    }
                                }
                            } label: {
                                Label("\(group.method) · \(group.encounters.count) sitios",
                                      systemImage: group.icon)
                            }
                        }
                    }
                }
                .padding()
            }
            .navigationTitle(entry.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }

    private var head: some View {
        HStack(alignment: .top, spacing: 16) {
            RemotePokemonImage(entry: entry, size: 150)
            VStack(alignment: .leading, spacing: 6) {
                Text(entry.numberText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(entry.name)
                    .font(.title.weight(.black))
                HStack(spacing: 4) {
                    ForEach(entry.types, id: \.self) { TypeBadge(type: $0) }
                }
                AvailabilityBadge(kind: entry.kind)
                Button {
                    store.toggle(entry.id)
                } label: {
                    Label(store.isCaptured(entry.id) ? "Capturado" : "Marcar capturado",
                          systemImage: store.isCaptured(entry.id) ? "checkmark.seal.fill" : "circle")
                }
                .buttonStyle(.borderedProminent)
                .tint(store.isCaptured(entry.id) ? .green : .red)
                .padding(.top, 2)
            }
        }
    }

    private var howToGet: some View {
        VStack(alignment: .leading, spacing: 12) {
            GroupBox {
                Text(entry.howToGet)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } label: {
                Label("Cómo conseguirlo", systemImage: "questionmark.circle")
            }

            if !entry.evolutionNote.isEmpty {
                GroupBox {
                    Text(entry.evolutionNote)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } label: {
                    Label("Evolución", systemImage: "arrow.triangle.branch")
                }
            }

            if let best = entry.bestEncounter, best.isWild {
                GroupBox {
                    EncounterRow(encounter: best)
                } label: {
                    Label("Mejor sitio para buscarlo", systemImage: "target")
                }
            }
        }
    }

    private var noEncounters: some View {
        GroupBox {
            Text(entry.kind == .leafgreen
                 ? "No aparece en Rojo Fuego. Tendrás que intercambiarlo con Verde Hoja."
                 : "No tiene encuentros salvajes: se consigue como dice arriba.")
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        } label: {
            Label("Dónde encontrarlo", systemImage: "mappin.slash")
        }
    }
}
