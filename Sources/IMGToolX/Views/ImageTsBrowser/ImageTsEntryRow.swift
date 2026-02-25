import SwiftUI

struct ImageTsEntryRow: View {
    @Environment(AppViewModel.self) private var vm
    let entry: ImageTsEntry

    @State private var isEditingAlt = false
    @State private var editedAlt = ""

    var body: some View {
        HStack(spacing: 16) {
            thumbnailView
            infoView
            Spacer()
            actionsView
        }
        .padding(.vertical, 6)
        .contextMenu { contextMenuContent }
        .popover(isPresented: $isEditingAlt) { altEditPopover }
    }

    // MARK: - Subviews

    @ViewBuilder
    private var thumbnailView: some View {
        if let imageURL = entry.imageURL {
            ImageThumbnailView(url: imageURL, size: 80)
                .overlay {
                    if entry.hasChanges {
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(.orange, lineWidth: 3)
                    }
                }
        } else {
            RoundedRectangle(cornerRadius: 8)
                .fill(.quaternary)
                .frame(width: 80, height: 80)
                .overlay {
                    VStack(spacing: 4) {
                        Image(systemName: "photo.badge.exclamationmark")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                        Text("Missing")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
        }
    }

    private var infoView: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Text(entry.keyPath)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(.primary)
                Text("Line \(entry.srcLineNumber)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(.quaternary, in: Capsule())
            }

            HStack(spacing: 4) {
                Image(systemName: "doc.fill")
                    .font(.caption2)
                    .foregroundStyle(.blue)
                if let newFilename = entry.newFilename {
                    Text(entry.originalFilename).font(.caption).foregroundStyle(.secondary).strikethrough()
                    Image(systemName: "arrow.right").font(.caption2).foregroundStyle(.orange)
                    Text(newFilename).font(.caption).fontWeight(.semibold).foregroundStyle(.orange)
                } else {
                    Text(entry.originalFilename).font(.caption).foregroundStyle(.primary)
                }
            }

            HStack(spacing: 4) {
                Image(systemName: "text.quote")
                    .font(.caption2)
                    .foregroundStyle(.green)
                if let newAlt = entry.newAlt {
                    Text(entry.originalAlt.isEmpty ? "(empty)" : entry.originalAlt).font(.caption).foregroundStyle(.secondary).strikethrough()
                    Image(systemName: "arrow.right").font(.caption2).foregroundStyle(.orange)
                    Text(newAlt.isEmpty ? "(empty)" : newAlt).font(.caption).fontWeight(.semibold).foregroundStyle(.orange)
                } else {
                    Text(entry.originalAlt.isEmpty ? "(no alt)" : entry.originalAlt)
                        .font(.caption)
                        .foregroundStyle(entry.originalAlt.isEmpty ? .secondary : .primary)
                        .italic(entry.originalAlt.isEmpty)
                }
            }
        }
    }

    private var actionsView: some View {
        VStack(spacing: 6) {
            Button { pickReplacementImage() } label: {
                Label("Replace", systemImage: "photo.badge.arrow.down").font(.caption)
            }
            .buttonStyle(.bordered).controlSize(.small)

            Button {
                editedAlt = entry.effectiveAlt
                isEditingAlt = true
            } label: {
                Label("Edit Alt", systemImage: "pencil").font(.caption)
            }
            .buttonStyle(.bordered).controlSize(.small)

            if entry.hasChanges {
                Button { vm.revertEntryChanges(entry) } label: {
                    Label("Revert", systemImage: "arrow.uturn.backward").font(.caption)
                }
                .buttonStyle(.bordered).controlSize(.small).tint(.red)
            }
        }
    }

    // MARK: - Context Menu

    @ViewBuilder
    private var contextMenuContent: some View {
        if let imageURL = entry.imageURL {
            Button { NSWorkspace.shared.activateFileViewerSelecting([imageURL]) } label: {
                Label("Reveal in Finder", systemImage: "folder")
            }
            Button { NSWorkspace.shared.open(imageURL) } label: {
                Label("Open with Default App", systemImage: "arrow.up.forward.app")
            }
            Button { QuickLookHelper.preview(imageURL) } label: {
                Label("Quick Look", systemImage: "eye")
            }
            Divider()
            Button {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(imageURL.path, forType: .string)
            } label: {
                Label("Copy File Path", systemImage: "doc.on.doc")
            }
            Button {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(entry.originalFilename, forType: .string)
            } label: {
                Label("Copy Filename", systemImage: "doc.on.clipboard")
            }
        }

        Button {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(entry.keyPath, forType: .string)
        } label: {
            Label("Copy Key Path", systemImage: "key")
        }

        Divider()

        Button { pickReplacementImage() } label: {
            Label("Replace Image...", systemImage: "photo.badge.arrow.down")
        }
        Button {
            editedAlt = entry.effectiveAlt
            isEditingAlt = true
        } label: {
            Label("Edit Alt Text...", systemImage: "pencil")
        }

        if entry.hasChanges {
            Divider()
            Button(role: .destructive) { vm.revertEntryChanges(entry) } label: {
                Label("Revert Changes", systemImage: "arrow.uturn.backward")
            }
        }
    }

    // MARK: - Alt Edit Popover

    private var altEditPopover: some View {
        VStack(spacing: 12) {
            Text("Edit Alt Text").font(.headline)
            Text(entry.keyPath).font(.caption).foregroundStyle(.secondary)
            TextField("Alt text", text: $editedAlt)
                .textFieldStyle(.roundedBorder)
                .frame(width: 300)
                .onSubmit { applyAltChange() }
            HStack {
                Button("Cancel") { isEditingAlt = false }
                Spacer()
                Button("Clear") { editedAlt = "" }.foregroundStyle(.red)
                Button("Save") { applyAltChange() }.buttonStyle(.borderedProminent)
            }
        }
        .padding()
        .frame(width: 340)
    }

    // MARK: - Actions

    private func applyAltChange() {
        let trimmed = editedAlt.trimmingCharacters(in: .whitespaces)
        entry.newAlt = (trimmed != entry.originalAlt) ? trimmed : nil
        isEditingAlt = false
    }

    private func pickReplacementImage() {
        let panel = NSOpenPanel()
        panel.title = "Select Replacement Image for \(entry.keyPath)"
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.png, .jpeg, .webP, .gif, .svg, .image]

        if panel.runModal() == .OK, let url = panel.url {
            vm.assignReplacementToEntry(entry, replacementURL: url)
        }
    }
}
