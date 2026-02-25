import SwiftUI

struct ImageBrowserView: View {
    @Environment(AppViewModel.self) private var vm
    @State private var localSearchText = ""
    @State private var hasInitializedSearch = false

    var body: some View {
        @Bindable var vm = vm

        HSplitView {
            // Left panel: Project images
            ProjectPanelView()
                .frame(minWidth: 300)

            // Right panel: Replacement images
            ReplacementPanelView()
                .frame(minWidth: 300)
        }
        .toolbar {
            ToolbarItemGroup(placement: .automatic) {
                // Search
                TextField("Search images...", text: $localSearchText)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 200)

                // Sort
                Picker("Sort", selection: $vm.sortOrder) {
                    ForEach(SortOrder.allCases, id: \.self) { order in
                        Text(order.rawValue).tag(order)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 180)

                // Auto-match
                Button {
                    vm.autoMatchByName()
                } label: {
                    Label("Auto-Match", systemImage: "wand.and.stars")
                }
                .help("Auto-match images by filename")
                .disabled(vm.projectImages.isEmpty || vm.replacementImages.isEmpty)
            }
        }
        .sheet(isPresented: $vm.showCropProposalSheet) {
            CropProposalSheet()
        }
        .onChange(of: localSearchText) { _, newValue in
            vm.searchText = newValue
        }
        .onAppear {
            if !hasInitializedSearch {
                localSearchText = vm.searchText
                hasInitializedSearch = true
            }
        }
    }
}
