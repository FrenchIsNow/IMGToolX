import SwiftUI

struct ProjectImageCell: View {
    @Environment(AppViewModel.self) private var vm
    let image: ProjectImage

    @State private var isTargeted = false
    @State private var isEditingLabel = false
    @State private var editedLabel = ""

    private var isSelected: Bool {
        vm.selectedProjectImage == image
    }

    private var isMapped: Bool {
        vm.mappings.contains { $0.projectImage == image }
    }

    private var isCheckedForWatermark: Bool {
        vm.selectedProjectImages.contains(image.id)
    }

    var body: some View {
        VStack(spacing: 4) {
            thumbnailStack
            Text(image.fileName)
                .font(.caption)
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(width: 110)
            Text(image.fileExtension.uppercased())
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(6)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(cellBackground)
        )
        .onTapGesture(count: 2) {
            editedLabel = image.customLabel
            isEditingLabel = true
        }
        .onTapGesture {
            if vm.selectedProjectImage == image {
                vm.selectedProjectImage = nil
            } else {
                vm.selectedProjectImage = image
            }
        }
        .dropDestination(for: URL.self) { urls, _ in
            guard let droppedURL = urls.first,
                  let replacement = vm.replacementImages.first(where: { $0.url == droppedURL }) else {
                return false
            }
            vm.createMapping(project: image, replacement: replacement)
            return true
        } isTargeted: { targeted in
            isTargeted = targeted
        }
        .contextMenu { contextMenuContent }
        .help("\(image.displayLabel) — \(image.relativePath)")
        .popover(isPresented: $isEditingLabel) { labelEditPopover }
    }

    // MARK: - Subviews

    private var cellBackground: Color {
        if isCheckedForWatermark { return Color.purple.opacity(0.06) }
        if isSelected { return Color.blue.opacity(0.08) }
        return Color.clear
    }

    private var thumbnailStack: some View {
        ZStack {
            ImageThumbnailView(url: image.url, size: 110)
                .overlay { borderOverlay }

            idBadge
            referenceCountBadge
            bottomIndicators
        }
        .frame(width: 110, height: 110)
    }

    @ViewBuilder
    private var borderOverlay: some View {
        if isCheckedForWatermark {
            RoundedRectangle(cornerRadius: 8)
                .stroke(.purple, lineWidth: 3)
                .background(RoundedRectangle(cornerRadius: 8).fill(.purple.opacity(0.08)))
        } else if isMapped {
            RoundedRectangle(cornerRadius: 8).stroke(.green, lineWidth: 3)
        } else if isSelected {
            RoundedRectangle(cornerRadius: 8).stroke(.blue, lineWidth: 3)
        } else if isTargeted {
            RoundedRectangle(cornerRadius: 8)
                .stroke(.blue.opacity(0.5), lineWidth: 2)
                .background(RoundedRectangle(cornerRadius: 8).fill(.blue.opacity(0.1)))
        }
    }

    private var idBadge: some View {
        VStack {
            HStack {
                Text(image.displayLabel)
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(
                        image.customLabel.isEmpty ? Color.gray.opacity(0.85) : Color.purple.opacity(0.85),
                        in: RoundedRectangle(cornerRadius: 4)
                    )
                Spacer()
            }
            Spacer()
        }
        .padding(4)
    }

    @ViewBuilder
    private var referenceCountBadge: some View {
        if image.referenceCount > 0 {
            VStack {
                HStack {
                    Spacer()
                    Text("\(image.referenceCount)")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(.blue, in: Capsule())
                }
                Spacer()
            }
            .padding(4)
        }
    }

    private var bottomIndicators: some View {
        VStack {
            Spacer()
            HStack {
                Image(systemName: isCheckedForWatermark ? "checkmark.square.fill" : "square")
                    .font(.system(size: 14))
                    .foregroundStyle(isCheckedForWatermark ? .purple : .white.opacity(0.7))
                    .shadow(color: .black.opacity(0.5), radius: 1, x: 0, y: 1)
                    .onTapGesture { vm.toggleImageSelection(image) }
                Spacer()
                if isMapped {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .background(Circle().fill(.white).padding(2))
                }
            }
        }
        .padding(4)
    }

    // MARK: - Context Menu

    @ViewBuilder
    private var contextMenuContent: some View {
        Button { NSWorkspace.shared.activateFileViewerSelecting([image.url]) } label: {
            Label("Reveal in Finder", systemImage: "folder")
        }
        Button { NSWorkspace.shared.open(image.url) } label: {
            Label("Open with Default App", systemImage: "arrow.up.forward.app")
        }
        Button { QuickLookHelper.preview(image.url) } label: {
            Label("Quick Look", systemImage: "eye")
        }

        Divider()

        Button {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(image.url.path, forType: .string)
        } label: {
            Label("Copy File Path", systemImage: "doc.on.doc")
        }
        Button {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(image.fileName, forType: .string)
        } label: {
            Label("Copy Filename", systemImage: "doc.on.clipboard")
        }
        Button {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(image.relativePath, forType: .string)
        } label: {
            Label("Copy Relative Path", systemImage: "link")
        }

        Divider()

        Button {
            editedLabel = image.customLabel
            isEditingLabel = true
        } label: {
            Label("Edit Label...", systemImage: "tag")
        }
        Button { vm.toggleImageSelection(image) } label: {
            Label(
                isCheckedForWatermark ? "Deselect for Watermark" : "Select for Watermark",
                systemImage: isCheckedForWatermark ? "checkmark.square.fill" : "square"
            )
        }
    }

    // MARK: - Label Edit Popover

    private var labelEditPopover: some View {
        VStack(spacing: 12) {
            Text("Edit Label").font(.headline)
            Text(image.shortID).font(.caption).foregroundStyle(.secondary)
            TextField("Custom label (e.g. hero, logo, banner)", text: $editedLabel)
                .textFieldStyle(.roundedBorder)
                .frame(width: 220)
                .onSubmit {
                    image.customLabel = editedLabel.trimmingCharacters(in: .whitespaces)
                    isEditingLabel = false
                }
            HStack {
                Button("Clear") {
                    image.customLabel = ""
                    isEditingLabel = false
                }
                .buttonStyle(.borderless).foregroundStyle(.red)
                Spacer()
                Button("Cancel") { isEditingLabel = false }
                Button("Save") {
                    image.customLabel = editedLabel.trimmingCharacters(in: .whitespaces)
                    isEditingLabel = false
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
        .frame(width: 260)
    }
}
