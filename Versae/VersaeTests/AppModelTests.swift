import Foundation
import Testing
@testable import Versae

@MainActor
struct AppModelTests {
    let userID = UUID()

    @Test func startsSignedOut() async {
        let model = AppModel(auth: PreviewAuthService(), profiles: InMemoryProfileStore())
        let task = Task { await model.start() }
        defer { task.cancel() }
        await waitFor(model) { $0 == .signedOut }
    }

    @Test func newUserGoesToOnboardingThenHome() async throws {
        let auth = PreviewAuthService(newUserID: userID)
        let store = InMemoryProfileStore()
        let model = AppModel(auth: auth, profiles: store)
        let task = Task { await model.start() }
        defer { task.cancel() }
        await waitFor(model) { $0 == .signedOut }

        try await auth.verifyEmailCode(PreviewAuthService.code, email: "luke@example.com")
        await waitFor(model) { $0 == .onboarding }

        try await model.completeOnboarding(Self.draft())
        guard case .signedIn(let profile) = model.state else {
            Issue.record("Expected signed in, got \(model.state)")
            return
        }
        #expect(profile.userID == userID)
        #expect(profile.name == "Luke")
        #expect(try await store.profile(for: userID) == profile)
    }

    @Test func returningUserGoesStraightHome() async {
        let profile = ProfileTests.profile(userID: userID)
        let model = AppModel(auth: PreviewAuthService(signedInAs: userID), profiles: InMemoryProfileStore([profile]))
        let task = Task { await model.start() }
        defer { task.cancel() }
        await waitFor(model) { $0 == .signedIn(profile) }
    }

    @Test func signingOutReturnsToSignIn() async throws {
        let profile = ProfileTests.profile(userID: userID)
        let model = AppModel(auth: PreviewAuthService(signedInAs: userID), profiles: InMemoryProfileStore([profile]))
        let task = Task { await model.start() }
        defer { task.cancel() }
        await waitFor(model) { $0 == .signedIn(profile) }

        try await model.signOut()
        await waitFor(model) { $0 == .signedOut }
    }

    @Test func wrongCodeDoesNotSignIn() async {
        let auth = PreviewAuthService()
        await #expect(throws: PreviewAuthService.WrongCode.self) {
            try await auth.verifyEmailCode("000000", email: "luke@example.com")
        }
        #expect(auth.userID == nil)
    }

    @Test func profileLoadFailureCanBeRetried() async {
        let store = FlakyProfileStore()
        let model = AppModel(auth: PreviewAuthService(signedInAs: userID), profiles: store)
        let task = Task { await model.start() }
        defer { task.cancel() }
        await waitFor(model) { if case .failed = $0 { true } else { false } }

        store.isFailing = false
        await model.retry()
        #expect(model.state == .onboarding)
    }

    @Test func incompleteOnboardingIsRejected() async {
        let model = AppModel(auth: PreviewAuthService(signedInAs: userID), profiles: InMemoryProfileStore())
        let task = Task { await model.start() }
        defer { task.cancel() }
        await waitFor(model) { $0 == .onboarding }

        var draft = Self.draft()
        draft.birthPlace = nil
        await #expect(throws: OnboardingError.self) { try await model.completeOnboarding(draft) }
        #expect(model.state == .onboarding)
    }

    static func draft() -> ProfileDraft {
        var draft = ProfileDraft()
        draft.name = "  Luke "
        draft.birthPlace = BirthPlace(name: "New York, NY", latitude: 40.71, longitude: -74.01, timeZoneID: "America/New_York")
        return draft
    }

    /// Waits until the model reaches a state, failing the test after a few seconds.
    private func waitFor(_ model: AppModel, _ condition: (AppModel.State) -> Bool) async {
        for _ in 0..<200 {
            if condition(model.state) { return }
            try? await Task.sleep(for: .milliseconds(10))
        }
        Issue.record("Timed out waiting; state is \(model.state)")
    }
}

@MainActor
private final class FlakyProfileStore: ProfileStore {
    struct Offline: Error {}

    var isFailing = true

    func profile(for userID: UUID) async throws -> Profile? {
        if isFailing { throw Offline() }
        return nil
    }

    func save(_ profile: Profile) async throws {}
}
