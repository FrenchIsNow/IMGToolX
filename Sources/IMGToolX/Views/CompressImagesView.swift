import SwiftUI

struct CompressImagesView: View {
    @Environment(AppViewModel.self) private var vm

    var body: some View {
        @Bindable var vm = vm

        VStack(spacing: 0) {
            // Header
            HStack {
                Label("Batch Compress & Convert", systemImage: "photo.badge.arrow.down")
                    .font(.title2)
                    .fontWeight(.semibold)
                Spacer()
                if !vm.compressImageURLs.isEmpty {
                    Button("Clear All") {
                        vm.compressImageURLs.removeAll()
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.red)
                }
            }
            .padding()

            if vm.compressImageURLs.isEmpty {
                EmptyStateView(
                    icon: "arrow.down.doc",
                    title: "Drag & Drop Images",
                    subtitle: "Drop folders or individual images here to process them",
                    action: { selectFiles() },
                    actionLabel: "Select Images..."
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(style: StrokeStyle(lineWidth: 2, dash: [8]))
                        .foregroundStyle(.secondary.opacity(0.3))
                        .padding()
                )
            } else {
                HStack(spacing: 24) {
                    // Left Column: List of files
                    VStack(alignment: .leading) {
                        Text("\(vm.compressImageURLs.count) files selected")
                            .font(.headline)
                            .foregroundStyle(.secondary)
                        
                        List {
                            ForEach(vm.compressImageURLs, id: \.self) { url in
                                HStack {
                                    Image(systemName: "photo")
                                    Text(url.lastPathComponent)
                                        .truncationMode(.middle)
                                        .lineLimit(1)
                                    Spacer()
                                    Text(url.deletingLastPathComponent().lastPathComponent)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .listStyle(.inset(alternatesRowBackgrounds: true))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(.quaternary)
                        )
                    }
                    .frame(minWidth: 300)

                    // Right Column: Options
                    VStack(alignment: .leading, spacing: 24) {
                        GroupBox("Settings") {
                            VStack(alignment: .leading, spacing: 16) {
                                HStack {
                                    Text("Format")
                                        .frame(width: 80, alignment: .leading)
                                    Picker("", selection: $vm.compressOptions.outputFormat) {
                                        ForEach(ImageFormat.allCases) { format in
                                            Text(format.rawValue).tag(format)
                                        }
                                    }
                                    .pickerStyle(.segmented)
                                }
                                
                                HStack {
                                    Text("Quality")
                                        .frame(width: 80, alignment: .leading)
                                    Picker("", selection: $vm.compressOptions.compressionLevel) {
                                        ForEach(CompressionLevel.allCases) { level in
                                            Text(level.label).tag(level)
                                        }
                                    }
                                }

                                Toggle(isOn: $vm.compressOverwrite) {
                                    VStack(alignment: .leading) {
                                        Text("Overwrite originals")
                                        Text("If unchecked, '.min' will be added to the filename.")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .padding(.top, 8)
                            }
                            .padding(12)
                        }

                        Spacer()

                        Button(action: {
                            Task { await processImages() }
                        }) {
                            Label("Process \(vm.compressImageURLs.count) Images", systemImage: "play.circle.fill")
                                .font(.title3)
                                .padding(.vertical, 8)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .disabled(vm.isCompressing)
                    }
                    .frame(width: 320)
                }
                .padding()
            }
        }
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            handleDrop(providers: providers)
            return true
        }
        .overlay {
            if vm.isCompressing {
                ZStack {
                    Color.black.opacity(0.3)
                    VStack(spacing: 16) {
                        ProgressView(value: vm.compressProgress)
                            .frame(width: 300)
                        Text(vm.compressProgressLabel)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(32)
                    .background(.ultraThickMaterial, in: RoundedRectangle(cornerRadius: 16))
                }
            }
        }
        .alert("Complete", isPresented: $vm.showCompressResultSheet) {
            Button("OK") { 
                if vm.compressResult?.failed == 0 {
                    vm.compressImageURLs.removeAll()
                }
            }
        } message: {
            if let result = vm.compressResult {
                Text("Successfully processed \(result.succeeded) images.\(result.failed > 0 ? "\nFailed to process \(result.failed) images." : "")")
            }
        }
    }

    private func handleDrop(providers: [NSItemProvider]) {
        for provider in providers {
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                guard let url = url else { return }
                DispatchQueue.main.async {
                    self.addURLs([url])
                }
            }
        }
    }

    private func selectFiles() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = [.image, .folder]
        
        if panel.runModal() == .OK {
            addURLs(panel.urls)
        }
    }

    private func addURLs(_ urls: [URL]) {
        let fm = FileManager.default
        var newFiles: [URL] = []
        
        for url in urls {
            var isDir: ObjCBool = false
            if fm.fileExists(atPath: url.path, isDirectory: &isDir) {
                if isDir.boolValue {
                    if let enumerator = fm.enumerator(at: url, includingPropertiesForKeys: [.isRegularFileKey]) {
                        for case let fileURL as URL in enumerator {
                            if FileExtensions.isImage(fileURL.pathExtension) {
                                newFiles.append(fileURL)
                            }
                        }
                    }
                } else if FileExtensions.isImage(url.pathExtension) {
                    newFiles.append(url)
                }
            }
        }
        
        let existingPaths = Set(vm.compressImageURLs.map(\.path))
        let missing = newFiles.filter { !existingPaths.contains($0.path) }
        vm.compressImageURLs.append(contentsOf: missing)
    }

    private func processImages() async {
        vm.isCompressing = true
        vm.compressProgress = 0
        let total = Double(vm.compressImageURLs.count)
        var succeeded = 0
        var failed = 0
        
        for (index, url) in vm.compressImageURLs.enumerated() {
            vm.compressProgressLabel = "Processing \(url.lastPathComponent)..."
            vm.compressProgress = Double(index) / total
            
            // Artificial slight delay for UI thread to update if synchronous workload is heavy
            try? await Task.sleep(nanoseconds: 10_000_000) 
            
            let destURL: URL
            let baseName = url.deletingPathExtension().lastPathComponent
            let originalExt = url.pathExtension
            
            let outExt = vm.compressOptions.outputFormat == .original ? originalExt : vm.compressOptions.outputFormat.fileExtension
            
            if vm.compressOverwrite {
                if outExt.lowercased() == originalExt.lowercased() {
                    destURL = url // Process directly or temp file? We better use a temp file then overwrite.
                } else {
                    destURL = url.deletingLastPathComponent().appendingPathComponent("\(baseName).\(outExt)")
                }
            } else {
                destURL = url.deletingLastPathComponent().appendingPathComponent("\(baseName).min.\(outExt)")
            }
            
            do {
                let tempURL: URL? = (vm.compressOverwrite && destURL == url) ? 
                    URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(UUID().uuidString + ".\(outExt)") : nil
                
                let targetURL = tempURL ?? destURL
                
                try ImageProcessor.processImage(
                    at: url,
                    to: targetURL,
                    options: vm.compressOptions
                )
                
                if let temp = tempURL {
                    try FileManager.default.removeItem(at: destURL)
                    try FileManager.default.moveItem(at: temp, to: destURL)
                } else if vm.compressOverwrite && destURL != url {
                    try? FileManager.default.removeItem(at: url)
                }
                
                succeeded += 1
            } catch {
                failed += 1
                print("Failed: \(error.localizedDescription)")
            }
        }
        
        vm.compressProgress = 1.0
        vm.compressResult = (succeeded, failed)
        vm.isCompressing = false
        vm.showCompressResultSheet = true
    }
}
