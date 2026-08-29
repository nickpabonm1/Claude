import SwiftUI
import SwiftData

struct RootView: View {
    @Query private var profiles: [UserProfile]

    var body: some View {
        if let profile = profiles.first {
            MainTabView(profile: profile)
        } else {
            OnboardingView()
        }
    }
}

struct MainTabView: View {
    let profile: UserProfile

    var body: some View {
        TabView {
            DashboardView(profile: profile)
                .tabItem { Label("Hoy", systemImage: "flame.fill") }

            FastingView()
                .tabItem { Label("Ayuno", systemImage: "timer") }

            ProgressChartView(profile: profile)
                .tabItem { Label("Progreso", systemImage: "chart.line.uptrend.xyaxis") }

            SettingsView(profile: profile)
                .tabItem { Label("Ajustes", systemImage: "gearshape.fill") }
        }
    }
}
