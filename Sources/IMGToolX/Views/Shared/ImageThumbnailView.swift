import SwiftUI
import SDWebImageSwiftUI

struct ImageThumbnailView: View {
    let url: URL
    var size: CGFloat = 100

    var body: some View {
        WebImage(url: url) { image in
            image
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: size, height: size)
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 8))
        } placeholder: {
            RoundedRectangle(cornerRadius: 8)
                .fill(.quaternary)
                .frame(width: size, height: size)
                .overlay {
                    ProgressView()
                        .scaleEffect(0.6)
                }
        }
        .indicator(.activity)
        .transition(.fade(duration: 0.2))
    }
}
