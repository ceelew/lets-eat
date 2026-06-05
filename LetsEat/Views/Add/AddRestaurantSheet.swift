import SwiftUI

struct AddRestaurantSheet: View {
    @Environment(RestaurantStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var urlText = ""
    @State private var resolvedPlace: PlaceResult?
    @State private var isResolving = false
    @State private var isSaving = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    urlInputSection
                    actionButtons
                    if let message = errorMessage { errorBanner(message) }
                    if let place = resolvedPlace { previewSection(place) }
                    Spacer(minLength: 40)
                }
                .padding(20)
                .animation(.easeInOut(duration: 0.2), value: resolvedPlace != nil)
                .animation(.easeInOut(duration: 0.15), value: errorMessage)
            }
            .navigationTitle("Add Restaurant")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    // MARK: - Sections

    private var urlInputSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Restaurant Link")
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(.secondary)

            HStack(alignment: .top) {
                TextField(
                    "Paste any restaurant URL…",
                    text: $urlText,
                    axis: .vertical
                )
                .keyboardType(.URL)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .lineLimit(1...4)
                .onChange(of: urlText) { _, _ in
                    resolvedPlace = nil
                    errorMessage = nil
                }

                if !urlText.isEmpty {
                    Button {
                        urlText = ""
                        resolvedPlace = nil
                        errorMessage = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 2)
                }
            }
            .padding(14)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            Text("Works with Google Maps, Yelp, OpenTable, or the restaurant's own website.")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
    }

    @ViewBuilder
    private var actionButtons: some View {
        if isResolving {
            HStack(spacing: 12) {
                ProgressView()
                Text("Looking up restaurant…")
                    .foregroundStyle(.secondary)
                    .font(.subheadline)
            }
            .frame(maxWidth: .infinity)
        } else if resolvedPlace == nil {
            Button { Task { await resolveURL() } } label: {
                Label("Find Restaurant", systemImage: "magnifyingglass")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .disabled(urlText.trimmingCharacters(in: .whitespaces).isEmpty)
        }
    }

    private func errorBanner(_ message: String) -> some View {
        Label(message, systemImage: "exclamationmark.triangle.fill")
            .font(.subheadline)
            .foregroundStyle(.red)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func previewSection(_ place: PlaceResult) -> some View {
        VStack(spacing: 16) {
            URLResolverPreview(place: place)

            Button { Task { await addRestaurant() } } label: {
                Group {
                    if isSaving {
                        ProgressView().tint(.white)
                    } else {
                        Label("Add to List", systemImage: "plus.circle.fill")
                    }
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .disabled(isSaving)
        }
    }

    // MARK: - Actions

    private func resolveURL() async {
        let trimmed = urlText.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }

        isResolving = true
        errorMessage = nil
        defer { isResolving = false }

        do {
            resolvedPlace = try await store.resolveURL(trimmed)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func addRestaurant() async {
        guard let place = resolvedPlace else { return }
        isSaving = true
        defer { isSaving = false }

        do {
            try await store.addRestaurant(from: place)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
