import SwiftUI

struct MappingListView: View {
    @Environment(AppViewModel.self) private var vm

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Label("Current Mappings", systemImage: "arrow.left.arrow.right")
                    .font(.headline)
                Spacer()
                if !vm.mappings.isEmpty {
                    Text("\(vm.mappings.count) mapping\(vm.mappings.count == 1 ? "" : "s")")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Button("Clear All") {
                        vm.clearAllMappings()
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(.red)
                }
            }
            .padding()

            Divider()

            if vm.mappings.isEmpty {
                EmptyStateView(
                    icon: "arrow.left.arrow.right",
                    title: "No Mappings Yet",
                    subtitle: "Drag replacement images onto project images, or select one from each panel and click \"Map Selected\""
                )
            } else {
                List {
                    ForEach(vm.mappings) { mapping in
                        MappingRowView(mapping: mapping)
                    }
                }
                .listStyle(.inset(alternatesRowBackgrounds: true))
            }
        }
    }
}
