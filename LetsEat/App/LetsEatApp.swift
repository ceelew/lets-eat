import SwiftUI

@main
struct LetsEatApp: App {
    @State private var store = RestaurantStore()

    var body: some Scene {
        WindowGroup {
            MainView()
                .environment(store)
        }
    }
}
