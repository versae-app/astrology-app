import SwiftUI

struct HomeView: View {
    let profile: Profile
    let onSignOut: () async throws -> Void

    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Your sun sign") {
                    SignCard(sign: profile.sunSign)
                }

                Section("Your birth details") {
                    LabeledContent("Date", value: formatted(profile.birthDate))
                    LabeledContent("Time", value: profile.birthTime.map(formatted) ?? "Unknown")
                    LabeledContent("Place", value: profile.birthPlace.name)
                }
            }
            .navigationTitle("Hi, \(profile.name)")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Sign Out") { Task { await signOut() } }
                }
            }
            .alert("Couldn't sign out", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private func formatted(_ date: LocalDate) -> String {
        date.date(in: .current)?.formatted(date: .long, time: .omitted) ?? date.string
    }

    private func formatted(_ time: LocalTime) -> String {
        Calendar.current.date(from: DateComponents(hour: time.hour, minute: time.minute))?
            .formatted(date: .omitted, time: .shortened) ?? time.string
    }

    private func signOut() async {
        do {
            try await onSignOut()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

struct SignCard: View {
    let sign: ZodiacSign

    var body: some View {
        VStack(spacing: 8) {
            Text(sign.symbol)
                .font(.system(size: 72))
            Text(sign.name)
                .font(.largeTitle.bold())
            Text(sign.dateRange)
                .foregroundStyle(.secondary)
            Label(sign.element.name, systemImage: "sparkles")
                .font(.headline)
                .foregroundStyle(.tint)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical)
    }
}

#Preview {
    HomeView(
        profile: Profile(
            userID: UUID(),
            name: "Luke",
            birthDate: LocalDate(year: 2000, month: 1, day: 1),
            birthTime: LocalTime(hour: 8, minute: 30),
            birthPlace: BirthPlace(name: "New York, NY", latitude: 40.71, longitude: -74.01, timeZoneID: "America/New_York")
        )
    ) {}
}
