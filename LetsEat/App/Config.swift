import Foundation

enum Config {
    /// Google Places API key — injected from Secrets.xcconfig via Info.plist.
    static var googlePlacesAPIKey: String {
        guard
            let key = Bundle.main.object(forInfoDictionaryKey: "GOOGLE_PLACES_API_KEY") as? String,
            !key.isEmpty,
            key != "$(GOOGLE_PLACES_API_KEY)",
            key != "YOUR_GOOGLE_PLACES_API_KEY_HERE"
        else { return "" }
        return key
    }

    static var isConfigured: Bool { !googlePlacesAPIKey.isEmpty }
}
