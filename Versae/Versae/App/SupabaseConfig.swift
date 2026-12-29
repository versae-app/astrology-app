import Foundation
import Supabase

enum SupabaseConfig {
    static let url = URL(string: "https://bwazrhtvtlosxeowybij.supabase.co")!
    /// The publishable key is meant to ship inside the app: it only allows what the database's
    /// row-level security policies allow. Never put the secret or service_role key in the app.
    static let publishableKey = "sb_publishable_iM_XraTTF3gmeu8Diqb96w_hZe4qlhP"
    /// Where Supabase sends users back after email links and Google sign-in.
    /// Must be listed under Authentication → URL Configuration → Redirect URLs.
    static let redirectURL = URL(string: "versae://login-callback")!

    static func makeClient() -> SupabaseClient {
        SupabaseClient(
            supabaseURL: url,
            supabaseKey: publishableKey,
            options: SupabaseClientOptions(
                auth: .init(redirectToURL: redirectURL, emitLocalSessionAsInitialSession: true)
            )
        )
    }
}
