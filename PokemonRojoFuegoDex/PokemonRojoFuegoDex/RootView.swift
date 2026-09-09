import SwiftUI
struct RootView: View {
    var body: some View {
        TabView {
            PokedexView().tabItem{Label("Pokédex",systemImage:"square.grid.2x2.fill")}
            RoutesView().tabItem{Label("Rutas",systemImage:"map.fill")}
            CapturedView().tabItem{Label("Capturados",systemImage:"checkmark.seal.fill")}
        }.tint(.red)
    }
}
