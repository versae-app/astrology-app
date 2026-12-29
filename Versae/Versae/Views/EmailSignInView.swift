import SwiftUI

struct EmailSignInView: View {
    let auth: any AuthService

    @State private var email = ""
    @State private var code = ""
    @State private var sentTo: String?
    @State private var isWorking = false
    @State private var errorMessage: String?

    var body: some View {
        Form {
            if let sentTo {
                Section {
                    TextField("6-digit code", text: $code)
                        .keyboardType(.numberPad)
                        .textContentType(.oneTimeCode)
                } header: {
                    Text("Check your email")
                } footer: {
                    Text("We sent a sign-in link and code to \(sentTo). Tap the link on this iPhone, or enter the code here.")
                }
                Section {
                    Button("Sign In") { Task { await verify(sentTo) } }
                        .disabled(!AuthInput.isValidCode(code) || isWorking)
                    Button("Resend Email") { Task { await send(sentTo) } }
                        .disabled(isWorking)
                    Button("Use a Different Email") {
                        self.sentTo = nil
                        code = ""
                    }
                    .disabled(isWorking)
                }
            } else {
                Section {
                    TextField("you@example.com", text: $email)
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text("Email")
                } footer: {
                    Text("We'll email you a link and a code. No password needed.")
                }
                Section {
                    Button("Send Sign-In Email") { Task { await send(email) } }
                        .disabled(!AuthInput.isValidEmail(email) || isWorking)
                }
            }
        }
        .navigationTitle("Continue with Email")
        .overlay { if isWorking { ProgressView() } }
        .alert("Couldn't sign in", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func send(_ address: String) async {
        isWorking = true
        defer { isWorking = false }
        do {
            try await auth.sendEmailCode(to: address)
            sentTo = AuthInput.normalizedEmail(address)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func verify(_ address: String) async {
        isWorking = true
        defer { isWorking = false }
        do {
            try await auth.verifyEmailCode(code, email: address)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        EmailSignInView(auth: PreviewAuthService())
    }
}
#endif
