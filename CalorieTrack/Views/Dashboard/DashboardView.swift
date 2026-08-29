import SwiftUI
import SwiftData

struct DashboardView: View {
    let profile: UserProfile
    @Environment(\.modelContext) private var modelContext

    @Query private var allEntries: [FoodEntry]
    @Query(filter: #Predicate<FastingSession> { $0.endDate == nil })
    private var activeFasts: [FastingSession]

    @State private var showingAddFood = false

    private var todayEntries: [FoodEntry] {
        allEntries
            .filter { Calendar.current.isDateInToday($0.date) }
            .sorted { $0.date > $1.date }
    }

    private var target: CalorieTarget { profile.calorieTarget }

    private var consumedCalories: Double { todayEntries.reduce(0) { $0 + $1.calories } }
    private var consumedProtein: Double { todayEntries.reduce(0) { $0 + $1.proteinGrams } }
    private var consumedCarbs: Double { todayEntries.reduce(0) { $0 + $1.carbGrams } }
    private var consumedFat: Double { todayEntries.reduce(0) { $0 + $1.fatGrams } }

    var body: some View {
        NavigationStack {
            List {
                if let session = activeFasts.first {
                    Section {
                        FastingBanner(session: session)
                            .listRowSeparator(.hidden)
                    }
                }

                Section {
                    CalorieRingView(consumed: consumedCalories, goal: target.dailyCalorieGoal)
                        .listRowSeparator(.hidden)
                    MacroSummaryView(
                        protein: (consumedProtein, target.proteinGrams),
                        carbs: (consumedCarbs, target.carbGrams),
                        fat: (consumedFat, target.fatGrams)
                    )
                    .listRowSeparator(.hidden)
                }

                Section("Comidas de hoy") {
                    if todayEntries.isEmpty {
                        Text("Aún no registras comidas hoy. Toca + para agregar una foto.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(todayEntries) { entry in
                            FoodEntryRow(entry: entry)
                        }
                        .onDelete(perform: deleteEntries)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Hoy")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAddFood = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
            .sheet(isPresented: $showingAddFood) {
                AddFoodView()
            }
        }
    }

    private func deleteEntries(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(todayEntries[index])
        }
        try? modelContext.save()
    }
}

private struct FastingBanner: View {
    let session: FastingSession

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { _ in
            HStack {
                Image(systemName: "timer")
                    .foregroundStyle(Color.accentColor)
                VStack(alignment: .leading) {
                    Text("Ayuno activo · \(session.protocolType.title)")
                        .font(.subheadline.bold())
                    Text(elapsedText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                ProgressView(value: session.progress)
                    .frame(width: 60)
            }
            .padding(.vertical, 4)
        }
    }

    private var elapsedText: String {
        let hours = Int(session.elapsed / 3600)
        let minutes = Int(session.elapsed.truncatingRemainder(dividingBy: 3600) / 60)
        return "\(hours)h \(minutes)m de \(Int(session.targetHours))h"
    }
}
