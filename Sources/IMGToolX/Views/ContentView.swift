import SwiftUI

struct ContentView: View {
    @Environment(AppViewModel.self) private var vm

    var body: some View {
        @Bindable var vm = vm

        NavigationSplitView {
            SidebarView()
        } detail: {
            switch vm.selectedNavItem {
            case .allImages, .referencedImages, .unreferencedImages:
                ImageBrowserView()
            case .mappings:
                MappingListView()
            case .applyReplacements:
                ReplaceConfirmView()
            case .imageTsBrowser:
                ImageTsBrowserView()
            case .compressImages:
                CompressImagesView()
            case nil:
                EmptyStateView(
                    icon: "photo.on.rectangle.angled",
                    title: "IMGToolX",
                    subtitle: "Select a project folder to get started"
                )
            }
        }
        .navigationTitle(vm.projectFolderURL?.lastPathComponent ?? "IMGToolX")
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                if vm.selectedProjectImage != nil && vm.selectedReplacementImage != nil {
                    Button("Map Selected") {
                        vm.mapSelected()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .alert("Error", isPresented: .init(
            get: { vm.errorMessage != nil },
            set: { if !$0 { vm.errorMessage = nil } }
        )) {
            Button("OK") { vm.errorMessage = nil }
        } message: {
            Text(vm.errorMessage ?? "")
        }
    }
}
