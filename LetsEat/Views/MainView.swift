import SwiftUI
import CloudKit

struct MainView: View {
    @Environment(RestaurantStore.self) private var store

    @State private var viewMode: ViewMode = .list
    @State private var showAddSheet = false
    @State private var showShareSheet = false
    @State private var shareItems: ShareItems?
    @Environment(\.scenePhase) private var scenePhase

    enum ViewMode: String, CaseIterable {
        case list = "list.bullet"
        case map  = "map"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Toggle bar sits just below the navigation title
                toggleBar

                Divider()

                // Main content
                switch viewMode {
                case .list: RestaurantListView()
                case .map:  RestaurantMapView()
                }
            }
            .navigationTitle("Let's Eat")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .sheet(isPresented: $showAddSheet) {
                AddRestaurantSheet()
                    .environment(store)
            }
            .sheet(item: $shareItems) { items in
                CloudSharingView(share: items.share, container: items.container)
                    .ignoresSafeArea()
            }
        }
        .task { await store.setup() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await store.fetchRestaurants() } }
        }
        .alert("Setup Error", isPresented: Binding(
            get: { store.setupError != nil },
            set: { if !$0 { store.setupError = nil } }
        )) {
            Button("OK", role: .cancel) { store.setupError = nil }
        } message: {
            Text(store.setupError?.localizedDescription ?? "")
        }
    }

    // MARK: - Toggle bar (sits below nav title)

    private var toggleBar: some View {
        Picker("View", selection: $viewMode) {
            ForEach(ViewMode.allCases, id: \.self) { mode in
                Image(systemName: mode.rawValue).tag(mode)
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(.systemBackground))
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            HStack(spacing: 4) {
                Button { Task { await shareList() } } label: {
                    Image(systemName: "person.badge.plus")
                }
                .accessibilityLabel("Share list")

                Button { showAddSheet = true } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add restaurant")
            }
        }
    }

    // MARK: - Share

    private func shareList() async {
        do {
            let (share, container) = try await store.prepareShare()
            shareItems = ShareItems(share: share, container: container)
        } catch {
            store.setupError = error
        }
    }
}

// MARK: - Helpers

private struct ShareItems: Identifiable {
    let id = UUID()
    let share: CKShare
    let container: CKContainer
}
