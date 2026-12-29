import AuthenticationServices
import SwiftUI

struct SignInView: View {
    let auth: any AuthService

    @State private var isSigningIn = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()
                VStack(spacing: 8) {
                    Text("✦")
                        .font(.system(size: 56))
                    Text("Versae")
                        .font(.largeTitle.bold())
                    Text("Your sky, your story.")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(spacing: 12) {
                    Button {
                        Task { await signInWithGoogle() }
                    } label: {
                        Label("Continue with Google", systemImage: "g.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)

                    NavigationLink {
                        EmailSignInView(auth: auth)
                    } label: {
                        Label("Continue with Email", systemImage: "envelope.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                .controlSize(.large)
                .disabled(isSigningIn)
            }
            .padding()
            .alert("Couldn't sign in", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private func signInWithGoogle() async {
        isSigningIn = true
        defer { isSigningIn = false }
        do {
            try await auth.signInWithGoogle()
        } catch let error as ASWebAuthenticationSessionError where error.code == .canceledLogin {
            // The user closed the Google sheet; nothing to report.
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#if DEBUG
#Preview {
    SignInView(auth: PreviewAuthService())
}
#endif
