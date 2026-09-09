import SwiftUI
struct RoutesView:View{
    @EnvironmentObject var store:PokemonStore; @State var q=""
    var routes:[String]{let r=store.routeNames();return q.isEmpty ? r:r.filter{$0.localizedCaseInsensitiveContains(q)}}
    var body:some View{NavigationStack{List(routes,id:\.self){r in NavigationLink(r){RouteDetailView(route:r).environmentObject(store)}}
        .searchable(text:$q,prompt:"Buscar ruta o zona").navigationTitle("Rutas")}}
}
struct RouteDetailView:View{
    @EnvironmentObject var store:PokemonStore;let route:String
    var list:[PokemonEntry]{store.pokemon.filter{$0.encounters.contains{$0.zone==route}}}
    var body:some View{List(list){p in NavigationLink{PokemonDetailView(entry:p).environmentObject(store)}label:{
        HStack{RemotePokemonImage(entry:p,size:56);VStack(alignment:.leading){Text("\(p.numberText) \(p.name)").fontWeight(.semibold)
            if let e=p.encounters.first(where:{$0.zone==route}){Text("\(e.probability) • \(e.odds)").font(.caption).foregroundStyle(.secondary)}}}}}
        .navigationTitle(route).navigationBarTitleDisplayMode(.inline)}
}
