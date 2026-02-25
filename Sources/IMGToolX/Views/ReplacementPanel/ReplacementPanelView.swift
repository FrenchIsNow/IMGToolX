import SwiftUI

struct ReplacementPanelView: View {
    @Environment(AppViewModel.self) private var vm

    private let columns = [
        GridItem(.adaptive(minimum: 120, maximum: 150), spacing: 12)
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Label("Replacement Images", systemImage: "photo.badge.plus")
                    .font(.headline)
                Spacer()
                if !vm.replacementImages.isEmpty {
                    Text("\(vm.filteredReplacementImages.count) images")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Button {
                    vm.selectReplacementFolder()
                } label: {
                    Image(systemName: "folder.badge.plus")
                }
                .buttonStyle(.borderless)
                .help("Select replacement folder")
            }
            .padding(.horizontal)
            .padding(.vertical, 8)

            Divider()

            if vm.replacementImages.isEmpty {
                EmptyStateView(
                    icon: "photo.badge.plus",
                    title: "No Replacement Folder",
                    subtitle: "Select a folder with replacement images",
                    action: { vm.selectReplacementFolder() },
                    actionLabel: "Select Folder"
                )
            } else if vm.filteredReplacementImages.isEmpty {
                EmptyStateView(
                    icon: "magnifyingglass",
                    title: "No Results",
                    subtitle: "No replacement images match your search"
                )
            } else {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(vm.filteredReplacementImages) { image in
                            ReplacementImageCell(image: image)
                        }
                    }
                    .padding()
                }
            }
        }
        .background(.background)
    }
}
