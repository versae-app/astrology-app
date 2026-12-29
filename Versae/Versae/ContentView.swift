//
//  ContentView.swift
//  Versae
//
//  Created by Luke Han on 12/27/26.
//

import SwiftUI

struct ContentView: View {
    @Bindable var model: AppModel

    var body: some View {
        Group {
            switch model.state {
            case .loading:
                ProgressView()
            case .signedOut:
                SignInView(auth: model.auth)
            case .onboarding:
                OnboardingView { draft in try await model.completeOnboarding(draft) }
            case .signedIn(let profile):
                HomeView(profile: profile) { try await model.signOut() }
            case .failed(let message):
                ContentUnavailableView {
                    Label("Something went wrong", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(message)
                } actions: {
                    Button("Try Again") { Task { await model.retry() } }
                        .buttonStyle(.borderedProminent)
                    Button("Sign Out") { Task { try? await model.signOut() } }
                }
            }
        }
        .alert("Couldn't sign in", isPresented: Binding(
            get: { model.linkError != nil },
            set: { if !$0 { model.linkError = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.linkError ?? "")
        }
    }
}

#if DEBUG
#Preview("Signed out") {
    let model = AppModel(auth: PreviewAuthService(), profiles: InMemoryProfileStore())
    ContentView(model: model)
        .task { await model.start() }
}
#endif
