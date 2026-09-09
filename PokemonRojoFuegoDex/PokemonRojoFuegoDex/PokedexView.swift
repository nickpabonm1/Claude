import SwiftUI

struct PokedexView: View {
    @EnvironmentObject var store: PokemonStore
    @State private var query = ""
    @State private var typeFilter: String?
    @State private var scope: Scope = .all
    @State private var selected: PokemonEntry?

    enum Scope: String, CaseIterable, Identifiable {
        case all = "Todos"
        case wild = "Salvajes"
        case missing = "Me faltan"
        var id: String { rawValue }
    }

    private let columns = [GridItem(.adaptive(minimum: 150), spacing: 12)]

    var filtered: [PokemonEntry] {
        store.pokemon.filter { entry in
            guard entry.matches(query) else { return false }
            if let typeFilter, !entry.types.contains(typeFilter) { return false }
            switch scope {
            case .all:     return true
            case .wild:    return entry.kind == .wild
            case .missing: return !store.isCaptured(entry.id) && entry.kind.isObtainableInGame
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    header
                    typeFilters
                    Picker("Filtro", selection: $scope) {
                        ForEach(Scope.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    if filtered.isEmpty {
                        ContentUnavailableView("Sin resultados", systemImage: "magnifyingglass",
                                               description: Text("Prueba con otro nombre, tipo o ruta."))
                            .padding(.top, 40)
                    } else {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(filtered) { entry in
                                Button { selected = entry } label: {
                                    PokemonCard(entry: entry, captured: store.isCaptured(entry.id))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Rojo Fuego")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, prompt: "Pokémon, número, tipo o ruta")
            .sheet(item: $selected) { entry in
                PokemonDetailView(entry: entry).environmentObject(store)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("POKÉDEX")
                        .font(.largeTitle.weight(.black))
                    Text("Rojo Fuego · Kanto e Islas Sete")
                        .font(.caption)
                        .opacity(0.85)
                }
                Spacer()
                Text("\(filtered.count)")
                    .font(.title2.bold())
            }
            ProgressView(value: store.progress)
                .tint(.white)
            Text("\(store.capturedObtainableCount) de \(store.obtainable.count) conseguibles en el juego")
                .font(.caption2)
                .opacity(0.85)
        }
        .padding()
        .background(.red.gradient, in: RoundedRectangle(cornerRadius: 22))
        .foregroundStyle(.white)
    }

    private var typeFilters: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(title: "Todos los tipos", selected: typeFilter == nil) {
                    typeFilter = nil
                }
                ForEach(store.types, id: \.self) { type in
                    FilterChip(title: type, color: TypeColor.of(type),
                               selected: typeFilter == type) {
                        typeFilter = (typeFilter == type) ? nil : type
                    }
                }
            }
            .padding(.horizontal, 2)
        }
    }
}

struct FilterChip: View {
    let title: String
    var color: Color = .red
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(selected ? color : Color(.secondarySystemBackground), in: Capsule())
                .foregroundStyle(selected ? .white : .primary)
        }
        .buttonStyle(.plain)
    }
}

struct PokemonCard: View {
    let entry: PokemonEntry
    let captured: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .topTrailing) {
                RemotePokemonImage(entry: entry, size: 135)
                if captured {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(.green)
                        .padding(6)
                }
            }
            Text(entry.numberText)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(entry.name)
                .font(.headline)
                .lineLimit(1)
            HStack(spacing: 4) {
                ForEach(entry.types, id: \.self) { TypeBadge(type: $0) }
            }
            if let best = entry.bestEncounter {
                Label {
                    Text("\(best.zone) · \(best.chanceText)")
                } icon: {
                    Image(systemName: best.methodIcon)
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(2)
            } else {
                AvailabilityBadge(kind: entry.kind)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(.background, in: RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.06), radius: 8, y: 4)
    }
}
