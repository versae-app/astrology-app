import Foundation

/// Where user profiles are stored.
protocol ProfileStore {
    /// The user's profile, or `nil` if they haven't finished onboarding.
    func profile(for userID: UUID) async throws -> Profile?
    func save(_ profile: Profile) async throws
}

/// Keeps profiles in memory. Used for previews, tests, and running without a backend.
final class InMemoryProfileStore: ProfileStore {
    private var profiles: [UUID: Profile]

    init(_ profiles: [Profile] = []) {
        self.profiles = Dictionary(uniqueKeysWithValues: profiles.map { ($0.userID, $0) })
    }

    func profile(for userID: UUID) async throws -> Profile? { profiles[userID] }

    func save(_ profile: Profile) async throws { profiles[profile.userID] = profile }
}
