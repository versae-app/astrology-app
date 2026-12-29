import Foundation
import Supabase

final class SupabaseAuthService: AuthService {
    private let client: SupabaseClient

    init(client: SupabaseClient) {
        self.client = client
    }

    func userIDs() -> AsyncStream<UUID?> {
        let changes = client.auth.authStateChanges
        let (stream, continuation) = AsyncStream.makeStream(of: UUID?.self)
        let task = Task {
            var lastID: UUID??
            for await (_, session) in changes {
                // Token refreshes and profile updates keep the same user; only report real changes.
                let id = session?.user.id
                if lastID != .some(id) {
                    lastID = .some(id)
                    continuation.yield(id)
                }
            }
            continuation.finish()
        }
        continuation.onTermination = { _ in task.cancel() }
        return stream
    }

    func sendEmailCode(to email: String) async throws {
        try await client.auth.signInWithOTP(email: AuthInput.normalizedEmail(email))
    }

    func verifyEmailCode(_ code: String, email: String) async throws {
        try await client.auth.verifyOTP(email: AuthInput.normalizedEmail(email), token: code, type: .email)
    }

    func signInWithGoogle() async throws {
        try await client.auth.signInWithOAuth(provider: .google)
    }

    func handle(_ url: URL) async throws {
        try await client.auth.session(from: url)
    }

    func signOut() async throws {
        try await client.auth.signOut()
    }
}
