import SwiftUI

struct SidebarView: View {
    @Environment(AppViewModel.self) private var vm

    var body: some View {
        @Bindable var vm = vm

        List(selection: $vm.selectedNavItem) {
            Section("Project") {
                NavigationLink(value: NavigationItem.allImages) {
                    Label {
                        HStack {
                            Text("All Images")
                            Spacer()
                            if !vm.projectImages.isEmpty {
                                Text("\(vm.projectImages.count)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(.quaternary, in: Capsule())
                            }
                        }
                    } icon: {
                        Image(systemName: "photo.stack")
                    }
                }

                NavigationLink(value: NavigationItem.referencedImages) {
                    Label {
                        HStack {
                            Text("Referenced")
                            Spacer()
                            let count = vm.projectImages.filter(\.isReferenced).count
                            if count > 0 {
                                Text("\(count)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(.quaternary, in: Capsule())
                            }
                        }
                    } icon: {
                        Image(systemName: "link")
                    }
                }

                NavigationLink(value: NavigationItem.unreferencedImages) {
                    Label {
                        HStack {
                            Text("Unreferenced")
                            Spacer()
                            let count = vm.projectImages.filter { !$0.isReferenced }.count
                            if count > 0 {
                                Text("\(count)")
                                    .font(.caption)
                                    .foregroundStyle(.orange)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(.orange.opacity(0.15), in: Capsule())
                            }
                        }
                    } icon: {
                        Image(systemName: "questionmark.circle")
                    }
                }
            }

            Section("Tools") {
                NavigationLink(value: NavigationItem.imageTsBrowser) {
                    Label {
                        HStack {
                            Text("Images.ts")
                            Spacer()
                            if !vm.imageTsEntries.isEmpty {
                                Text("\(vm.imageTsEntries.count)")
                                    .font(.caption)
                                    .foregroundStyle(.purple)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(.purple.opacity(0.15), in: Capsule())
                            }
                        }
                    } icon: {
                        Image(systemName: "doc.text.image")
                    }
                }
                
                NavigationLink(value: NavigationItem.compressImages) {
                    Label("Bulk Compress", systemImage: "arrow.down.right.and.arrow.up.left")
                }
            }

            Section("Workflow") {
                NavigationLink(value: NavigationItem.mappings) {
                    Label {
                        HStack {
                            Text("Mappings")
                            Spacer()
                            if vm.mappingCount > 0 {
                                Text("\(vm.mappingCount)")
                                    .font(.caption)
                                    .foregroundStyle(.blue)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(.blue.opacity(0.15), in: Capsule())
                            }
                        }
                    } icon: {
                        Image(systemName: "arrow.left.arrow.right")
                    }
                }

                NavigationLink(value: NavigationItem.applyReplacements) {
                    Label {
                        HStack {
                            Text("Apply")
                            Spacer()
                            if vm.mappingCount > 0 {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                            }
                        }
                    } icon: {
                        Image(systemName: "arrow.triangle.2.circlepath")
                    }
                }
            }

            Section("Folders") {
                Button {
                    vm.selectProjectFolder()
                } label: {
                    Label(
                        vm.projectFolderURL?.lastPathComponent ?? "Select Project...",
                        systemImage: "folder"
                    )
                }
                .buttonStyle(.plain)

                Button {
                    vm.selectReplacementFolder()
                } label: {
                    Label(
                        vm.replacementFolderURL?.lastPathComponent ?? "Select Replacements...",
                        systemImage: "folder.badge.plus"
                    )
                }
                .buttonStyle(.plain)
            }

            if !vm.skippedDirectories.isEmpty {
                Section("Skipped") {
                    ForEach(vm.skippedDirectories, id: \.self) { dir in
                        Label(dir, systemImage: "folder.badge.minus")
                            .foregroundStyle(.secondary)
                            .font(.caption)
                    }
                }
            }
        }
        .listStyle(.sidebar)
    }
}
