#if DEBUG
import Foundation

/// A fake sign-in service for SwiftUI previews and tests. Accepts any valid email and the
/// code ``PreviewAuthService/code``.
final class PreviewAuthService: AuthService {
    static let code = "123456"

    struct WrongCode: LocalizedError {
        var errorDescription: String? { "That code isn't right." }
    }

    private(set) var userID: UUID?
    private let newUserID: UUID
    private var continuation: AsyncStream<UUID?>.Continuation?

    init(signedInAs userID: UUID? = nil, newUserID: UUID = UUID()) {
        self.userID = userID
        self.newUserID = newUserID
    }

    func userIDs() -> AsyncStream<UUID?> {
        let (stream, continuation) = AsyncStream.makeStream(of: UUID?.self)
        self.continuation?.finish()
        self.continuation = continuation
        continuation.yield(userID)
        return stream
    }

    func sendEmailCode(to email: String) async throws {}

    func verifyEmailCode(_ code: String, email: String) async throws {
        guard code == Self.code else { throw WrongCode() }
        setUser(newUserID)
    }

    func signInWithGoogle() async throws {
        setUser(newUserID)
    }

    func handle(_ url: URL) async throws {}

    func signOut() async throws {
        setUser(nil)
    }

    private func setUser(_ id: UUID?) {
        userID = id
        continuation?.yield(id)
    }
}
#endif
