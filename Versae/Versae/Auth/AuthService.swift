import Foundation

/// Signs users in and out. The app only talks to this protocol, so the backend can be
/// swapped (Supabase in the app, a fake in previews and tests).
protocol AuthService {
    /// The signed-in user's ID, or `nil` when signed out. Emits the current state first,
    /// then every change.
    func userIDs() -> AsyncStream<UUID?>

    /// Emails a sign-in link and one-time code.
    func sendEmailCode(to email: String) async throws
    func verifyEmailCode(_ code: String, email: String) async throws
    func signInWithGoogle() async throws
    /// Completes a sign-in from a `versae://` link, e.g. the emailed magic link.
    func handle(_ url: URL) async throws
    func signOut() async throws
}

enum AuthInput {
    static func normalizedEmail(_ email: String) -> String {
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    static func isValidEmail(_ email: String) -> Bool {
        let parts = normalizedEmail(email).split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2, !parts[0].isEmpty, !parts[0].contains(" ") else { return false }
        let domain = parts[1]
        return domain.contains(".") && !domain.hasPrefix(".") && !domain.hasSuffix(".") && !domain.contains(" ")
    }

    /// Supabase one-time codes are 6 digits by default and can be configured up to 10.
    static func isValidCode(_ code: String) -> Bool {
        (6...10).contains(code.count) && code.allSatisfy(\.isASCII) && code.allSatisfy(\.isNumber)
    }
}
