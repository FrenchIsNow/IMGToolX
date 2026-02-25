import SwiftUI

struct ImageTsBrowserView: View {
    @Environment(AppViewModel.self) private var vm
    @State private var localSearchText = ""
    @State private var hasInitializedSearch = false

    var body: some View {
        @Bindable var vm = vm

        VStack(spacing: 0) {
            // Top toolbar
            HStack(spacing: 12) {
                if let fileURL = vm.imageTsFileURL {
                    Image(systemName: "doc.text")
                        .foregroundStyle(.blue)
                    Text(fileURL.lastPathComponent)
                        .font(.headline)

                    Text("(\(vm.imageTsEntries.count) entries)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    Text("No images.ts loaded")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                // Search
                TextField("Search entries...", text: $localSearchText)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 200)

                if vm.imageTsChangedCount > 0 {
                    Text("\(vm.imageTsChangedCount) changes")
                        .font(.caption)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.orange, in: Capsule())
                }

                Button {
                    vm.revertAllImageTsChanges()
                } label: {
                    Label("Revert All", systemImage: "arrow.uturn.backward")
                }
                .disabled(vm.imageTsChangedCount == 0)

                Button {
                    vm.saveImagesTsChanges()
                } label: {
                    Label("Save Changes", systemImage: "square.and.arrow.down")
                }
                .buttonStyle(.borderedProminent)
                .disabled(vm.imageTsChangedCount == 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(.bar)

            Divider()

            // Content
            if vm.imageTsEntries.isEmpty {
                if vm.imageTsFileURL == nil {
                    EmptyStateView(
                        icon: "doc.text.magnifyingglass",
                        title: "Images.ts Browser",
                        subtitle: "Load an images.ts file to browse and replace image entries",
                        action: { vm.loadImagesTsFile() },
                        actionLabel: "Load images.ts"
                    )
                } else {
                    EmptyStateView(
                        icon: "photo.on.rectangle",
                        title: "No Entries Found",
                        subtitle: "No image entries were found in the loaded file"
                    )
                }
            } else {
                List {
                    ForEach(vm.filteredImageTsEntries) { entry in
                        ImageTsEntryRow(entry: entry)
                            .listRowSeparator(.visible)
                    }
                }
                .listStyle(.inset(alternatesRowBackgrounds: true))
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .automatic) {
                Button {
                    vm.loadImagesTsFile()
                } label: {
                    Label("Auto-Detect", systemImage: "doc.text.magnifyingglass")
                }
                .help("Auto-detect images.ts in project")

                Button {
                    vm.pickImagesTsFile()
                } label: {
                    Label("Pick File", systemImage: "doc.badge.plus")
                }
                .help("Manually pick a .ts file")
            }
        }
        .alert("Saved!", isPresented: .init(
            get: { vm.showImageTsSaveResult },
            set: { vm.showImageTsSaveResult = $0 }
        )) {
            Button("OK") { vm.showImageTsSaveResult = false }
        } message: {
            Text("Successfully updated \(vm.imageTsSaveCount) entries in images.ts")
        }
        .onChange(of: localSearchText) { _, newValue in
            vm.imageTsSearchText = newValue
        }
        .onAppear {
            if !hasInitializedSearch {
                localSearchText = vm.imageTsSearchText
                hasInitializedSearch = true
            }
        }
    }
}
