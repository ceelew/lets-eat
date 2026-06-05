import SwiftUI

/// Shows the resolved place details before the user confirms adding it.
struct URLResolverPreview: View {
    let place: PlaceResult

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Restaurant found", systemImage: "checkmark.circle.fill")
                .font(.caption)
                .fontWeight(.medium)
                .foregroundStyle(.secondary)
                .symbolRenderingMode(.multicolor)

            VStack(alignment: .leading, spacing: 8) {
                Text(place.displayName.text)
                    .font(.headline)

                if let address = place.formattedAddress {
                    Label(address, systemImage: "mappin.circle.fill")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                if !place.neighborhood.isEmpty {
                    Label(place.neighborhood, systemImage: "building.2")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                if let phone = place.internationalPhoneNumber {
                    Label(phone, systemImage: "phone.circle.fill")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
