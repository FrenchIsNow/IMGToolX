import SwiftUI

struct ProjectPanelView: View {
    @Environment(AppViewModel.self) private var vm

    private let columns = [
        GridItem(.adaptive(minimum: 120, maximum: 150), spacing: 12)
    ]

    var body: some View {
        @Bindable var vm = vm

        VStack(spacing: 0) {
            // Header
            HStack {
                Label("Project Images", systemImage: "photo.stack")
                    .font(.headline)
                Spacer()
                if !vm.projectImages.isEmpty {
                    Text("\(vm.filteredProjectImages.count) images")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Button {
                    vm.selectProjectFolder()
                } label: {
                    Image(systemName: "folder")
                }
                .buttonStyle(.borderless)
                .help("Select project folder")
            }
            .padding(.horizontal)
            .padding(.vertical, 8)

            // Watermark toolbar (visible when images are loaded)
            if !vm.projectImages.isEmpty {
                HStack(spacing: 8) {
                    // Select All / Deselect
                    Button {
                        if vm.selectedProjectImages.count == vm.filteredProjectImages.count {
                            vm.deselectAllProjectImages()
                        } else {
                            vm.selectAllProjectImages()
                        }
                    } label: {
                        let allSelected = vm.selectedProjectImages.count == vm.filteredProjectImages.count
                            && !vm.filteredProjectImages.isEmpty
                        Label(
                            allSelected ? "Deselect All" : "Select All",
                            systemImage: allSelected ? "square" : "checkmark.square"
                        )
                        .font(.caption)
                    }
                    .buttonStyle(.borderless)

                    if !vm.selectedProjectImages.isEmpty {
                        Text("\(vm.selectedProjectImages.count) selected")
                            .font(.caption)
                            .foregroundStyle(.purple)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.purple.opacity(0.1), in: Capsule())
                    }

                    Spacer()

                    // Watermark button
                    Button {
                        vm.showWatermarkSheet = true
                    } label: {
                        Label("Watermark ID", systemImage: "textformat.abc.dottedunderline")
                            .font(.caption)
                    }
                    .buttonStyle(.bordered)
                    .tint(.purple)
                    .disabled(vm.selectedProjectImages.isEmpty)
                    .help("Burn the ID label as a watermark onto selected images")
                }
                .padding(.horizontal)
                .padding(.vertical, 4)
            }

            Divider()

            if vm.isScanning {
                VStack(spacing: 12) {
                    ProgressView()
                    Text(vm.scanProgress)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if vm.projectImages.isEmpty {
                EmptyStateView(
                    icon: "folder.badge.questionmark",
                    title: "No Project Selected",
                    subtitle: "Select a project folder to scan for images",
                    action: { vm.selectProjectFolder() },
                    actionLabel: "Select Folder"
                )
            } else if vm.filteredProjectImages.isEmpty {
                EmptyStateView(
                    icon: "magnifyingglass",
                    title: "No Results",
                    subtitle: "No images match your search"
                )
            } else {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(vm.filteredProjectImages) { image in
                            ProjectImageCell(image: image)
                        }
                    }
                    .padding()
                }
            }
        }
        .background(.background)
        .sheet(isPresented: $vm.showWatermarkSheet) {
            WatermarkSheetView()
        }
        .sheet(isPresented: $vm.showWmResultSheet) {
            WatermarkResultSheet()
        }
        .overlay {
            if vm.isWatermarking {
                ZStack {
                    Color.black.opacity(0.3)
                    VStack(spacing: 16) {
                        ProgressView(value: vm.wmProgress)
                            .frame(width: 300)
                        Text(vm.wmProgressLabel)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(32)
                    .background(.ultraThickMaterial, in: RoundedRectangle(cornerRadius: 16))
                }
            }
        }
    }
}
