import SwiftUI

struct PhotoThumbnailView: View {
    let asset: PhotoAssetReference
    let client: any PhotoLibraryClient

    @State private var image: UIImage?
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.quaternary)

            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "photo")
                    .foregroundStyle(.tertiary)
            }
        }
        .clipped()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .task(id: asset.id) {
            image = await client.thumbnail(
                for: asset.id,
                targetSize: CGSize(width: 180 * displayScale, height: 180 * displayScale)
            )
        }
    }

    private var accessibilityLabel: String {
        guard let creationDate = asset.creationDate else { return "Photo" }
        return "Photo from \(creationDate.formatted(date: .long, time: .omitted))"
    }
}
