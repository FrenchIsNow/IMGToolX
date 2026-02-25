import SwiftUI

struct MappingRowView: View {
    @Environment(AppViewModel.self) private var vm
    let mapping: ImageMapping

    var body: some View {
        HStack(spacing: 16) {
            // Original image
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    ImageThumbnailView(url: mapping.projectImage.url, size: 60)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(mapping.projectImage.displayLabel)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(
                                mapping.projectImage.customLabel.isEmpty
                                    ? Color.gray.opacity(0.85)
                                    : Color.purple.opacity(0.85),
                                in: RoundedRectangle(cornerRadius: 4)
                            )
                        Text(mapping.projectImage.fileName)
                            .font(.caption)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Text(mapping.projectImage.relativePath)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                }
            }
            .frame(width: 200, alignment: .leading)

            // Arrow
            VStack(spacing: 4) {
                Image(systemName: "arrow.right")
                    .font(.title2)
                    .foregroundStyle(.blue)

                if mapping.requiresCodeUpdate {
                    Label("Extension change", systemImage: "exclamationmark.triangle.fill")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
            }

            // Replacement image
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    ImageThumbnailView(url: mapping.replacementImage.url, size: 60)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(mapping.replacementImage.displayLabel)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(
                                mapping.replacementImage.customLabel.isEmpty
                                    ? Color.gray.opacity(0.85)
                                    : Color.purple.opacity(0.85),
                                in: RoundedRectangle(cornerRadius: 4)
                            )
                        Text(mapping.replacementImage.fileName)
                            .font(.caption)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        if mapping.requiresCodeUpdate {
                            Text("\(mapping.projectImage.fileExtension) -> \(mapping.replacementImage.fileExtension)")
                                .font(.caption2)
                                .foregroundStyle(.orange)
                        }
                    }
                }
            }
            .frame(width: 200, alignment: .leading)

            Spacer()

            // Remove button
            Button {
                vm.removeMapping(mapping)
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.borderless)
            .help("Remove mapping")
        }
        .padding(.vertical, 4)
    }
}
