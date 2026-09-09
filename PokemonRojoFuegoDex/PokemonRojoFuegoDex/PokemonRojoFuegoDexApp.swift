import SwiftUI
@main struct PokemonRojoFuegoDexApp: App {
    @StateObject private var store = PokemonStore()
    var body: some Scene { WindowGroup { RootView().environmentObject(store) } }
}
