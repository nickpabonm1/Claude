import SwiftUI
import SwiftData

struct FastingView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FastingSession.startDate, order: .reverse) private var sessions: [FastingSession]

    @State private var selectedProtocol: FastingProtocolType = .sixteenEight
    @State private var customHours: Double = 16

    private var activeSession: FastingSession? {
        sessions.first { $0.isActive }
    }

    private var pastSessions: [FastingSession] {
        sessions.filter { !$0.isActive }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if let session = activeSession {
                        activeFastView(session)
                    } else {
                        startFastView
                    }
                }

                if !pastSessions.isEmpty {
                    Section("Historial") {
                        ForEach(pastSessions) { session in
                            FastingHistoryRow(session: session)
                        }
                        .onDelete(perform: deletePast)
                    }
                }
            }
            .navigationTitle("Ayuno")
        }
    }

    @ViewBuilder
    private func activeFastView(_ session: FastingSession) -> some View {
        TimelineView(.periodic(from: .now, by: 60)) { _ in
            VStack(spacing: 16) {
                ZStack {
                    Circle().stroke(Color.secondary.opacity(0.2), lineWidth: 14)
                    Circle()
                        .trim(from: 0, to: session.progress)
                        .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack {
                        Text(elapsedString(session.elapsed))
                            .font(.title2.bold())
                        Text("de \(Int(session.targetHours))h · \(session.protocolType.title)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 180, height: 180)
                .padding(.vertical)

                Button(role: .destructive) {
                    session.endDate = .now
                    try? modelContext.save()
                } label: {
                    Label("Terminar ayuno", systemImage: "stop.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
            .frame(maxWidth: .infinity)
        }
        .listRowSeparator(.hidden)
    }

    private var startFastView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("El ayuno intermitente puede ayudarte a mantener el déficit calórico limitando tu ventana para comer. Consulta a un profesional de salud si tienes alguna condición médica.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Picker("Protocolo", selection: $selectedProtocol) {
                ForEach(FastingProtocolType.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)

            if selectedProtocol == .custom {
                Stepper("Duración: \(Int(customHours))h", value: $customHours, in: 4...48, step: 1)
            }

            Button {
                let hours = selectedProtocol == .custom ? customHours : selectedProtocol.targetHours
                let session = FastingSession(targetHours: hours, protocolType: selectedProtocol)
                modelContext.insert(session)
                try? modelContext.save()
            } label: {
                Label("Iniciar ayuno", systemImage: "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .listRowSeparator(.hidden)
    }

    private func deletePast(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(pastSessions[index])
        }
        try? modelContext.save()
    }

    private func elapsedString(_ interval: TimeInterval) -> String {
        let hours = Int(interval / 3600)
        let minutes = Int(interval.truncatingRemainder(dividingBy: 3600) / 60)
        return String(format: "%dh %02dm", hours, minutes)
    }
}

private struct FastingHistoryRow: View {
    let session: FastingSession

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(session.protocolType.title).font(.subheadline.bold())
                Text(session.startDate.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if let end = session.endDate {
                Text(durationString(end.timeIntervalSince(session.startDate)))
                    .font(.caption)
            }
        }
    }

    private func durationString(_ interval: TimeInterval) -> String {
        let hours = Int(interval / 3600)
        let minutes = Int(interval.truncatingRemainder(dividingBy: 3600) / 60)
        return "\(hours)h \(minutes)m"
    }
}
