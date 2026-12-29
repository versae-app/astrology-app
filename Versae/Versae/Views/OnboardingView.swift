import MapKit
import SwiftUI

struct OnboardingView: View {
    let onFinish: (ProfileDraft) async throws -> Void

    @State private var draft = ProfileDraft()
    @State private var isChoosingPlace = false
    @State private var isSaving = false
    @State private var errorMessage: String?

    private var isComplete: Bool { draft.profile(for: UUID()) != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("Your name") {
                    TextField("Name", text: $draft.name)
                        .textContentType(.givenName)
                }

                Section("Birth date") {
                    DatePicker("Birth date", selection: $draft.birthDate, in: ...Date.now, displayedComponents: .date)
                }

                Section {
                    Toggle("I know my birth time", isOn: $draft.knowsBirthTime)
                    if draft.knowsBirthTime {
                        DatePicker("Birth time", selection: $draft.birthTime, displayedComponents: .hourAndMinute)
                    }
                } header: {
                    Text("Birth time")
                } footer: {
                    Text("Your birth time sets your rising sign. Check your birth certificate if you're not sure.")
                }

                Section("Birth place") {
                    Button {
                        isChoosingPlace = true
                    } label: {
                        LabeledContent("Birth place", value: draft.birthPlace?.name ?? "Choose")
                    }
                }

                Section {
                    Button("Continue") { Task { await finish() } }
                        .disabled(!isComplete || isSaving)
                }
            }
            .navigationTitle("About You")
            .overlay { if isSaving { ProgressView() } }
            .sheet(isPresented: $isChoosingPlace) {
                BirthPlacePicker { draft.birthPlace = $0 }
            }
            .alert("Couldn't save", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private func finish() async {
        isSaving = true
        defer { isSaving = false }
        do {
            try await onFinish(draft)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct BirthPlacePicker: View {
    let onSelect: (BirthPlace) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var search = BirthPlaceSearch()
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            List(search.results, id: \.self) { result in
                Button {
                    Task { await select(result) }
                } label: {
                    VStack(alignment: .leading) {
                        Text(result.title)
                        if !result.subtitle.isEmpty {
                            Text(result.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .disabled(isLoading)
            }
            .overlay {
                if isLoading {
                    ProgressView()
                } else if search.query.isEmpty {
                    ContentUnavailableView("Search for the city you were born in", systemImage: "map")
                }
            }
            .searchable(text: $search.query, placement: .navigationBarDrawer(displayMode: .always), prompt: "City")
            .navigationTitle("Birth Place")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .alert("Couldn't use that place", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private func select(_ result: MKLocalSearchCompletion) async {
        isLoading = true
        defer { isLoading = false }
        do {
            onSelect(try await search.place(for: result))
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    OnboardingView { _ in }
}
