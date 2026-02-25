import SwiftUI

struct WatermarkSheetView: View {
    @Environment(AppViewModel.self) private var vm
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var vm = vm

        VStack(spacing: 20) {
            // Title
            HStack {
                Image(systemName: "textformat.abc.dottedunderline")
                    .font(.title2)
                    .foregroundStyle(.purple)
                Text("Watermark Images")
                    .font(.title2)
                    .fontWeight(.semibold)
            }

            Text("Burn the unique ID label as a watermark directly onto the selected images. This modifies the actual image files (dimensions stay the same).")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 400)

            // Selection info
            GroupBox {
                HStack {
                    Image(systemName: "photo.stack")
                        .foregroundStyle(.purple)
                    Text("\(vm.selectedProjectImages.count) image\(vm.selectedProjectImages.count == 1 ? "" : "s") selected")
                        .fontWeight(.medium)
                    Spacer()
                }
                .padding(2)
            }

            // Options
            GroupBox {
                VStack(alignment: .leading, spacing: 14) {
                    Label("Options", systemImage: "gearshape")
                        .font(.headline)

                    // Font size
                    VStack(alignment: .leading, spacing: 4) {
                        Toggle(isOn: $vm.wmFontSizeAuto) {
                            Text("Auto font size")
                            Text("Proportional to each image (~8% of smallest dimension)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        if !vm.wmFontSizeAuto {
                            HStack {
                                Text("Font size:")
                                    .font(.caption)
                                Slider(value: $vm.wmFontSize, in: 10...200, step: 2)
                                Text("\(Int(vm.wmFontSize))px")
                                    .font(.system(.caption, design: .monospaced))
                                    .frame(width: 45, alignment: .trailing)
                            }
                        }
                    }

                    Divider()

                    // Color
                    HStack {
                        Text("Text color:")
                        Picker("", selection: $vm.wmColorWhite) {
                            Text("White").tag(true)
                            Text("Black").tag(false)
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 160)
                    }

                    // Opacity
                    HStack {
                        Text("Opacity:")
                            .font(.body)
                        Slider(value: $vm.wmOpacity, in: 0.1...1.0, step: 0.05)
                        Text("\(Int(vm.wmOpacity * 100))%")
                            .font(.system(.caption, design: .monospaced))
                            .frame(width: 40, alignment: .trailing)
                    }

                    // Rotation
                    HStack {
                        Text("Rotation:")
                            .font(.body)
                        Slider(value: $vm.wmRotation, in: -90...90, step: 5)
                        Text("\(Int(vm.wmRotation))")
                            .font(.system(.caption, design: .monospaced))
                            .frame(width: 35, alignment: .trailing)
                    }

                    Divider()

                    // Repeat
                    Toggle(isOn: $vm.wmRepeated) {
                        Text("Repeat across image")
                        Text("Tile the text diagonally across the entire image")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    // Backup
                    Toggle(isOn: $vm.wmBackup) {
                        Text("Backup originals before watermarking")
                        Text("Saves originals to .image-swapper-backup/")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(4)
            }

            // Preview hint
            GroupBox {
                HStack {
                    Image(systemName: "info.circle")
                        .foregroundStyle(.blue)
                    Text("Each image gets its own ID label (e.g. P-01, or your custom label) burned as a watermark.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(2)
            }

            // Actions
            HStack(spacing: 16) {
                Button("Cancel") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Button {
                    dismiss()
                    vm.applyWatermark()
                } label: {
                    Label(
                        "Apply Watermark to \(vm.selectedProjectImages.count) Image\(vm.selectedProjectImages.count == 1 ? "" : "s")",
                        systemImage: "checkmark.circle.fill"
                    )
                }
                .buttonStyle(.borderedProminent)
                .tint(.purple)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 500)
    }
}

struct WatermarkResultSheet: View {
    @Environment(AppViewModel.self) private var vm
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 16) {
            if let result = vm.wmResult {
                Image(systemName: result.failed.isEmpty ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(result.failed.isEmpty ? .green : .orange)

                Text(result.failed.isEmpty ? "Watermarks Applied!" : "Completed with Errors")
                    .font(.title2)
                    .fontWeight(.semibold)

                VStack(alignment: .leading, spacing: 8) {
                    Label("\(result.succeeded.count) images watermarked", systemImage: "checkmark")
                        .foregroundStyle(.green)

                    if !result.failed.isEmpty {
                        Label("\(result.failed.count) failed", systemImage: "xmark")
                            .foregroundStyle(.red)
                        ForEach(result.failed, id: \.image.id) { item in
                            Text("  \(item.image.fileName): \(item.error)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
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
