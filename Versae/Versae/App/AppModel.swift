import Foundation
import Observation

@Observable
final class AppModel {
    enum State: Equatable {
        case loading
        case signedOut
        case onboarding
        case signedIn(Profile)
        case failed(String)
    }

    private(set) var state: State = .loading

    let auth: any AuthService
    private let profiles: any ProfileStore
    private var userID: UUID?

    init(auth: any AuthService, profiles: any ProfileStore) {
        self.auth = auth
        self.profiles = profiles
    }

    /// Follows sign-in changes for as long as the calling task runs.
    func start() async {
        for await id in auth.userIDs() {
            await userChanged(to: id)
        }
    }

    func retry() async {
        await userChanged(to: userID)
    }

    func completeOnboarding(_ draft: ProfileDraft) async throws {
        guard let userID, let profile = draft.profile(for: userID) else {
            throw OnboardingError.incomplete
        }
        try await profiles.save(profile)
        if self.userID == userID {
            state = .signedIn(profile)
        }
    }

    func signOut() async throws {
        try await auth.signOut()
    }

    /// An error from opening an emailed sign-in link, shown as an alert.
    var linkError: String?

    func openSignInLink(_ url: URL) async {
        do {
            try await auth.handle(url)
        } catch {
            linkError = error.localizedDescription
        }
    }

    private func userChanged(to id: UUID?) async {
        userID = id
        guard let id else {
            state = .signedOut
            return
        }
        state = .loading
        do {
            let profile = try await profiles.profile(for: id)
            // Ignore the result if the user changed while it was loading.
            guard userID == id else { return }
            state = profile.map(State.signedIn) ?? .onboarding
        } catch {
            guard userID == id else { return }
            state = .failed(error.localizedDescription)
        }
    }
}

enum OnboardingError: LocalizedError {
    case incomplete

    var errorDescription: String? { "Please fill in your name, birth date, and birth place." }
}

/// What the user has entered during onboarding so far.
nonisolated struct ProfileDraft {
    var name = ""
    var birthDate = Calendar.current.date(from: DateComponents(year: 2000, month: 1, day: 1)) ?? .now
    var knowsBirthTime = true
    var birthTime = Calendar.current.date(from: DateComponents(hour: 12, minute: 0)) ?? .now
    var birthPlace: BirthPlace?

    static let maxNameLength = 100

    var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// A complete profile, or `nil` if something required is missing or invalid.
    func profile(for userID: UUID, calendar: Calendar = .current, now: Date = .now) -> Profile? {
        guard !trimmedName.isEmpty, trimmedName.count <= Self.maxNameLength,
              birthDate <= now, let birthPlace
        else { return nil }
        return Profile(
            userID: userID,
            name: trimmedName,
            birthDate: LocalDate(birthDate, calendar: calendar),
            birthTime: knowsBirthTime ? LocalTime(birthTime, calendar: calendar) : nil,
            birthPlace: birthPlace
        )
    }
}
