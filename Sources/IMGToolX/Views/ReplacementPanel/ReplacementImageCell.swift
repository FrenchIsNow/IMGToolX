import SwiftUI

struct ReplacementImageCell: View {
    @Environment(AppViewModel.self) private var vm
    let image: ReplacementImage

    @State private var isEditingLabel = false
    @State private var editedLabel = ""

    private var isSelected: Bool {
        vm.selectedReplacementImage == image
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
                .fill(isSelected ? Color.orange.opacity(0.08) : Color.clear)
        )
        .onTapGesture(count: 2) {
            editedLabel = image.customLabel
            isEditingLabel = true
        }
        .onTapGesture {
            if vm.selectedReplacementImage == image {
                vm.selectedReplacementImage = nil
            } else {
                vm.selectedReplacementImage = image
            }
        }
        .draggable(image.url) {
            HStack {
                ImageThumbnailView(url: image.url, size: 50)
                VStack(alignment: .leading) {
                    Text(image.displayLabel).font(.caption2).fontWeight(.bold)
                    Text(image.fileName).font(.caption)
                }
            }
            .padding(4)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
        }
        .contextMenu { contextMenuContent }
        .help("\(image.displayLabel) — \(image.fileName)")
        .popover(isPresented: $isEditingLabel) { labelEditPopover }
    }

    // MARK: - Subviews

    private var thumbnailStack: some View {
        ZStack {
            ImageThumbnailView(url: image.url, size: 110)
                .overlay { borderOverlay }
                .opacity(image.isMapped ? 0.6 : 1.0)

            idBadge
            mappedIndicator
        }
        .frame(width: 110, height: 110)
    }

    @ViewBuilder
    private var borderOverlay: some View {
        if image.isMapped {
            RoundedRectangle(cornerRadius: 8).stroke(.green, lineWidth: 3)
        } else if isSelected {
            RoundedRectangle(cornerRadius: 8).stroke(.orange, lineWidth: 3)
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
    private var mappedIndicator: some View {
        if image.isMapped {
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .background(Circle().fill(.white).padding(2))
                }
            }
            .padding(4)
        }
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

        Divider()

        Button {
            editedLabel = image.customLabel
            isEditingLabel = true
        } label: {
            Label("Edit Label...", systemImage: "tag")
        }
    }

    // MARK: - Label Edit Popover

    private var labelEditPopover: some View {
        VStack(spacing: 12) {
            Text("Edit Label").font(.headline)
            Text(image.shortID).font(.caption).foregroundStyle(.secondary)
            TextField("Custom label (e.g. new-hero, sunset)", text: $editedLabel)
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
