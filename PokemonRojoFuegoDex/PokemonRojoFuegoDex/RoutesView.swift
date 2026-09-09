import SwiftUI

struct RoutesView: View {
    @EnvironmentObject var store: PokemonStore
    @State private var query = ""

    private func zones(in region: String) -> [Zone] {
        store.zones(for: region).filter {
            query.isEmpty
                || $0.name.localizedCaseInsensitiveContains(query)
                || $0.nameEn.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.regions, id: \.self) { region in
                    let list = zones(in: region)
                    if !list.isEmpty {
                        Section(region) {
                            ForEach(list) { zone in
                                NavigationLink {
                                    ZoneDetailView(zone: zone).environmentObject(store)
                                } label: {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(zone.name)
                                            .font(.body.weight(.medium))
                                        Text("\(zone.nameEn) · \(zone.rows.count) Pokémon")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .searchable(text: $query, prompt: "Buscar ruta o zona")
            .navigationTitle("Rutas")
            .overlay {
                if store.regions.allSatisfy({ zones(in: $0).isEmpty }) {
                    ContentUnavailableView("Sin rutas", systemImage: "map",
                                           description: Text("Ninguna zona coincide con «\(query)»."))
                }
            }
        }
    }
}

struct ZoneDetailView: View {
    @EnvironmentObject var store: PokemonStore
    let zone: Zone

    /// Filas agrupadas por método de captura (hierba, surf, caña…).
    private var groups: [ZoneMethodGroup] { zone.rows.groupedByMethod() }

    var body: some View {
        List {
            ForEach(groups) { group in
                Section {
                    ForEach(group.rows) { row in
                        NavigationLink {
                            PokemonDetailView(entry: row.entry).environmentObject(store)
                        } label: {
                            HStack(spacing: 12) {
                                RemotePokemonImage(entry: row.entry, size: 52)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("\(row.entry.numberText) \(row.entry.name)")
                                        .font(.subheadline.weight(.semibold))
                                    HStack(spacing: 6) {
                                        Text(row.encounter.levelText)
                                        if !row.encounter.area.isEmpty {
                                            Text("· \(row.encounter.area)")
                                        }
                                    }
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    if !row.encounter.note.isEmpty {
                                        Text(row.encounter.note)
                                            .font(.caption2)
                                            .foregroundStyle(.orange)
                                    }
                                }
                                Spacer(minLength: 8)
                                ChanceBar(chance: row.encounter.chance)
                            }
                            .padding(.vertical, 2)
                        }
                    }
                } header: {
                    Label("\(group.method) · \(group.rows.count)", systemImage: group.icon)
                }
            }
        }
        .navigationTitle(zone.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}
