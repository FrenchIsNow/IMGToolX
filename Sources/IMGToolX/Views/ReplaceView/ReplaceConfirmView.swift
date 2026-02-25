import SwiftUI

struct ReplaceConfirmView: View {
    @Environment(AppViewModel.self) private var vm

    var body: some View {
        @Bindable var vm = vm

        VStack(spacing: 0) {
            if vm.mappings.isEmpty {
                EmptyStateView(
                    icon: "arrow.triangle.2.circlepath",
                    title: "No Mappings to Apply",
                    subtitle: "Create image mappings first by dragging replacement images onto project images"
                )
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        // Summary
                        GroupBox {
                            VStack(alignment: .leading, spacing: 12) {
                                Label("Summary", systemImage: "doc.text")
                                    .font(.headline)

                                HStack(spacing: 24) {
                                    SummaryItem(
                                        value: "\(vm.mappings.count)",
                                        label: "Images to replace",
                                        color: .blue
                                    )
                                    SummaryItem(
                                        value: "\(vm.extensionChanges)",
                                        label: "Extension changes",
                                        color: vm.extensionChanges > 0 ? .orange : .green
                                    )
                                    SummaryItem(
                                        value: formatBytes(vm.mappings.reduce(0) { $0 + $1.replacementImage.fileSize }),
                                        label: "New data",
                                        color: .secondary
                                    )
                                }
                            }
                            .padding(4)
                        }

                        // Options
                        GroupBox {
                            VStack(alignment: .leading, spacing: 12) {
                                Label("Options", systemImage: "gearshape")
                                    .font(.headline)

                                Toggle(isOn: $vm.createBackup) {
                                    VStack(alignment: .leading) {
                                        Text("Create backup of originals")
                                        Text("Saves original images to .image-swapper-backup/")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }

                                Toggle(isOn: $vm.updateCodeRefs) {
                                    VStack(alignment: .leading) {
                                        Text("Update code references")
                                        Text("Automatically update src, url(), import paths when extension changes")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .disabled(vm.extensionChanges == 0)
                            }
                            .padding(4)
                        }

                        // Image Processing
                        GroupBox {
                            VStack(alignment: .leading, spacing: 12) {
                                Label("Image Processing", systemImage: "photo.stack")
                                    .font(.headline)

                                HStack {
                                    Text("Output Format")
                                        .frame(width: 120, alignment: .leading)
                                    Picker("Format", selection: $vm.outputFormat) {
                                        ForEach(ImageFormat.allCases) { format in
                                            Text(format.rawValue).tag(format)
                                        }
                                    }
                                    .pickerStyle(.segmented)
                                }

                                HStack {
                                    Text("Compression")
                                        .frame(width: 120, alignment: .leading)
                                    Picker("Quality", selection: $vm.compressionLevel) {
                                        ForEach(CompressionLevel.allCases) { level in
                                            Text(level.label).tag(level)
                                        }
                                    }
                                }
                                
                                Text("Compression is applied to JPEG and WebP formats.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(4)
                        }

                        // Changes preview
                        GroupBox {
                            VStack(alignment: .leading, spacing: 8) {
                                Label("Changes Preview", systemImage: "list.bullet")
                                    .font(.headline)

                                ForEach(vm.mappings) { mapping in
                                    HStack {
                                        Text(mapping.projectImage.relativePath)
                                            .font(.system(.caption, design: .monospaced))
                                            .foregroundStyle(.red)

                                        Image(systemName: "arrow.right")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)

                                        Text(mapping.replacementImage.fileName)
                                            .font(.system(.caption, design: .monospaced))
                                            .foregroundStyle(.green)

                                        if mapping.requiresCodeUpdate {
                                            Image(systemName: "exclamationmark.triangle.fill")
                                                .font(.caption)
                                                .foregroundStyle(.orange)
                                                .help("Extension will change from .\(mapping.projectImage.fileExtension) to .\(mapping.replacementImage.fileExtension)")
                                        }
                                    }
                                }
                            }
                            .padding(4)
                        }

                        // Apply button
                        HStack {
                            Spacer()
                            Button {
                                Task { await vm.applyReplacements() }
                            } label: {
                                Label("Apply \(vm.mappings.count) Replacement\(vm.mappings.count == 1 ? "" : "s")", systemImage: "checkmark.circle.fill")
                                    .font(.headline)
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                            .tint(.green)
                            .disabled(vm.isReplacing)
                            Spacer()
                        }
                    }
                    .padding()
                }
            }
        }
        .overlay {
            if vm.isReplacing {
                ZStack {
                    Color.black.opacity(0.3)
                    VStack(spacing: 16) {
                        ProgressView(value: vm.replaceProgress)
                            .frame(width: 300)
                        Text(vm.replaceProgressLabel)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(32)
                    .background(.ultraThickMaterial, in: RoundedRectangle(cornerRadius: 16))
                }
            }
        }
        .sheet(isPresented: $vm.showResultSheet) {
            ResultSheet()
        }
        .onChange(of: vm.outputFormat) {
            vm.updateAllMappingsFormat()
        }
    }

    private func formatBytes(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }
}

struct SummaryItem: View {
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title)
                .fontWeight(.bold)
                .foregroundStyle(color)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

struct ResultSheet: View {
    @Environment(AppViewModel.self) private var vm
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 16) {
            if let result = vm.lastResult {
                Image(systemName: result.failed.isEmpty ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(result.failed.isEmpty ? .green : .orange)

                Text(result.failed.isEmpty ? "All Replacements Applied!" : "Completed with Errors")
                    .font(.title2)
                    .fontWeight(.semibold)

                VStack(alignment: .leading, spacing: 8) {
                    Label("\(result.succeeded.count) images replaced", systemImage: "checkmark")
                        .foregroundStyle(.green)

                    if !result.failed.isEmpty {
                        Label("\(result.failed.count) failed", systemImage: "xmark")
                            .foregroundStyle(.red)
                    }

                    if result.codeFilesUpdated > 0 {
                        Label("\(result.codeFilesUpdated) code files updated", systemImage: "doc.text")
                            .foregroundStyle(.blue)
                    }

                    if let backupURL = result.backupDirectoryURL {
                        Label("Backup: \(backupURL.lastPathComponent)", systemImage: "folder")
                            .foregroundStyle(.secondary)
                            .font(.caption)
                    }
                }
            }

            Button("Done") { dismiss() }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
        }
        .padding(32)
        .frame(minWidth: 400)
    }
}
