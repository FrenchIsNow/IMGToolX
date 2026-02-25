import SwiftUI

enum NavigationItem: Hashable {
    case allImages
    case referencedImages
    case unreferencedImages
    case mappings
    case applyReplacements
    case imageTsBrowser
    case compressImages
}

enum ImageFilter: String, CaseIterable {
    case all = "All"
    case referenced = "Referenced"
    case unreferenced = "Unreferenced"
}

enum SortOrder: String, CaseIterable {
    case path = "Path"
    case name = "Name"
    case size = "Size"
}

@Observable
final class AppViewModel {
    // Navigation
    var selectedNavItem: NavigationItem? = .allImages

    // Project folder
    var projectFolderURL: URL?
    var projectImages: [ProjectImage] = []
    var codeReferences: [CodeReference] = []
    var skippedDirectories: [String] = []
    var scanDuration: TimeInterval = 0

    // Replacement folder
    var replacementFolderURL: URL?
    var replacementImages: [ReplacementImage] = []

    // Scanning state
    var isScanning = false
    var scanProgress: String = ""
    var errorMessage: String?

    // Search and filter
    var searchText = ""
    var sortOrder: SortOrder = .path

    // Mapping
    var mappings: [ImageMapping] = []
    var selectedProjectImage: ProjectImage?
    var selectedReplacementImage: ReplacementImage?
    
    // Crop intent
    var pendingCropMappings: [ImageMapping] = []
    var showCropProposalSheet = false

    // Multi-selection for watermark
    var selectedProjectImages: Set<UUID> = []
    var showWatermarkSheet = false

    // Watermark options
    var wmFontSizeAuto = true
    var wmFontSize: CGFloat = 40
    var wmOpacity: CGFloat = 0.5
    var wmRotation: CGFloat = -30
    var wmRepeated = true
    var wmColorWhite = true // true = white, false = black
    var wmBackup = true
    var isWatermarking = false
    var wmProgress: Double = 0
    var wmProgressLabel: String = ""
    var wmResult: WatermarkService.WatermarkResult?
    var showWmResultSheet = false

    // Replacement
    var isReplacing = false
    var replaceProgress: Double = 0
    var replaceProgressLabel: String = ""
    var createBackup = true
    var updateCodeRefs = true
    var lastResult: ImageReplacer.ReplacementResult?
    var showResultSheet = false

    // Image processing options
    var compressionLevel: CompressionLevel = .low
    var outputFormat: ImageFormat = .original
    
    var processingOptions: ProcessingOptions {
        ProcessingOptions(
            compressionLevel: compressionLevel,
            outputFormat: outputFormat
        )
    }

    // Services
    private let scanner = ProjectScanner()
    private let codeParser = CodeReferenceParser()
    private let replacer = ImageReplacer()
    private let watermarker = WatermarkService()
    private let imageTsParser = ImageTsParser()

    // Images.ts state
    var imageTsFileURL: URL?
    var imageTsEntries: [ImageTsEntry] = []
    var imageTsRawContent: String = ""
    var imageTsSearchText: String = ""
    var showImageTsSaveResult = false
    var imageTsSaveCount = 0

    // MARK: - Compression Tool State
    var compressImageURLs: [URL] = []
    var compressOverwrite = false
    var isCompressing = false
    var compressProgress: Double = 0
    var compressProgressLabel = ""
    var showCompressResultSheet = false
    var compressResult: (succeeded: Int, failed: Int)?
    var compressOptions = ProcessingOptions()

    var filteredImageTsEntries: [ImageTsEntry] {
        if imageTsSearchText.isEmpty { return imageTsEntries }
        let q = imageTsSearchText.lowercased()
        return imageTsEntries.filter {
            $0.keyPath.lowercased().contains(q) ||
            $0.originalFilename.lowercased().contains(q) ||
            $0.originalAlt.lowercased().contains(q)
        }
    }

    var imageTsChangedCount: Int {
        imageTsEntries.filter(\.hasChanges).count
    }

    func updateAllMappingsFormat() {
        for i in 0..<mappings.count {
            mappings[i].outputFormat = outputFormat
        }
    }

    // MARK: - Computed properties

    var filteredProjectImages: [ProjectImage] {
        var images = projectImages

        // Filter by navigation
        switch selectedNavItem {
        case .referencedImages:
            images = images.filter { $0.isReferenced }
        case .unreferencedImages:
            images = images.filter { !$0.isReferenced }
        default:
            break
        }

        // Filter by search (also searches labels/IDs)
        if !searchText.isEmpty {
            let q = searchText.lowercased()
            images = images.filter {
                $0.fileName.lowercased().contains(q) ||
                $0.relativePath.lowercased().contains(q) ||
                $0.shortID.lowercased().contains(q) ||
                $0.customLabel.lowercased().contains(q)
            }
        }

        // Sort
        switch sortOrder {
        case .path:
            images.sort { $0.relativePath.lowercased() < $1.relativePath.lowercased() }
        case .name:
            images.sort { $0.fileName.lowercased() < $1.fileName.lowercased() }
        case .size:
            images.sort { $0.fileSize > $1.fileSize }
        }

        return images
    }

    var filteredReplacementImages: [ReplacementImage] {
        var images = replacementImages
        if !searchText.isEmpty {
            let q = searchText.lowercased()
            images = images.filter {
                $0.fileName.lowercased().contains(q) ||
                $0.shortID.lowercased().contains(q) ||
                $0.customLabel.lowercased().contains(q)
            }
        }
        
        switch sortOrder {
        case .path: // Replacement images only have a single folder, sort by name
            images.sort { $0.fileName.lowercased() < $1.fileName.lowercased() }
        case .name:
            images.sort { $0.fileName.lowercased() < $1.fileName.lowercased() }
        case .size:
            images.sort { $0.fileSize > $1.fileSize }
        }
        
        return images
    }

    var mappingCount: Int { mappings.count }
    var extensionChanges: Int { mappings.filter(\.requiresCodeUpdate).count }

    // MARK: - Folder selection

    func selectProjectFolder() {
        let panel = NSOpenPanel()
        panel.title = "Select Project Folder"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false

        if panel.runModal() == .OK, let url = panel.url {
            projectFolderURL = url
            Task { await scanProject() }
        }
    }

    func selectReplacementFolder() {
        let panel = NSOpenPanel()
        panel.title = "Select Replacement Images Folder"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false

        if panel.runModal() == .OK, let url = panel.url {
            replacementFolderURL = url
            loadReplacementImages()
        }
    }

    // MARK: - Scanning

    func scanProject() async {
        guard let projectURL = projectFolderURL else { return }

        isScanning = true
        scanProgress = "Scanning files..."
        errorMessage = nil

        // Reset state
        projectImages = []
        codeReferences = []
        mappings = []

        do {
            let result = try await scanner.scan(projectURL: projectURL)
            projectImages = result.projectImages
            skippedDirectories = result.skippedDirectories
            scanDuration = result.scanDuration

            // Assign short IDs (P-01, P-02, ...)
            for (index, image) in projectImages.enumerated() {
                image.shortID = String(format: "P-%02d", index + 1)
            }

            scanProgress = "Parsing code references..."
            codeReferences = await codeParser.parseReferences(
                codeFiles: result.codeFileURLs,
                projectRoot: projectURL,
                knownImages: result.projectImages
            )

            scanProgress = "Done! Found \(projectImages.count) images, \(codeReferences.count) references"
        } catch {
            errorMessage = error.localizedDescription
        }

        isScanning = false
    }

    // MARK: - Replacement images

    private func loadReplacementImages() {
        guard let folderURL = replacementFolderURL else { return }
        let fm = FileManager.default

        guard let enumerator = fm.enumerator(
            at: folderURL,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else { return }

        var images: [ReplacementImage] = []
        for case let fileURL as URL in enumerator {
            let ext = fileURL.pathExtension.lowercased()
            if FileExtensions.isImage(ext) {
                images.append(ReplacementImage(url: fileURL))
            }
        }

        replacementImages = images.sorted { $0.fileName < $1.fileName }

        // Assign short IDs (R-01, R-02, ...)
        for (index, image) in replacementImages.enumerated() {
            image.shortID = String(format: "R-%02d", index + 1)
        }
    }

    // MARK: - Mapping

    func createMapping(project: ProjectImage, replacement: ReplacementImage) {
        // Remove existing mapping for either image
        mappings.removeAll { $0.projectImage == project || $0.replacementImage == replacement }

        // Mark previous replacement as unmapped
        replacement.isMapped = true

        var mapping = ImageMapping(projectImage: project, replacementImage: replacement)
        mapping.outputFormat = outputFormat
        
        if project.width > 0 && replacement.width > 0 && 
           (project.width != replacement.width || project.height != replacement.height) {
            pendingCropMappings.append(mapping)
            showCropProposalSheet = true
        } else {
            mappings.append(mapping)
        }

        // Clear selection
        selectedProjectImage = nil
        selectedReplacementImage = nil
    }

    func removeMapping(_ mapping: ImageMapping) {
        mapping.replacementImage.isMapped = false
        mappings.removeAll { $0.id == mapping.id }
        pendingCropMappings.removeAll { $0.id == mapping.id }
    }

    func clearAllMappings() {
        for mapping in mappings {
            mapping.replacementImage.isMapped = false
        }
        for mapping in pendingCropMappings {
            mapping.replacementImage.isMapped = false
        }
        mappings.removeAll()
        pendingCropMappings.removeAll()
    }

    func autoMatchByName() {
        let replacementByName = Dictionary(
            replacementImages.map { ((($0.fileName as NSString).deletingPathExtension).lowercased(), $0) },
            uniquingKeysWith: { first, _ in first }
        )

        var needsCrop = false
        for image in projectImages {
            let stem = (image.fileName as NSString).deletingPathExtension.lowercased()
            if let replacement = replacementByName[stem], !replacement.isMapped {
                // Inline equivalent of createMapping, so we don't present the sheet multiple times in loops.
                mappings.removeAll { $0.projectImage == image || $0.replacementImage == replacement }
                replacement.isMapped = true
                
                var mapping = ImageMapping(projectImage: image, replacementImage: replacement)
                mapping.outputFormat = outputFormat
                
                if image.width > 0 && replacement.width > 0 && 
                   (image.width != replacement.width || image.height != replacement.height) {
                    needsCrop = true
                    pendingCropMappings.append(mapping)
                } else {
                    mappings.append(mapping)
                }
            }
        }
        
        selectedProjectImage = nil
        selectedReplacementImage = nil

        if needsCrop {
            showCropProposalSheet = true
        }
    }

    func mapSelected() {
        guard let proj = selectedProjectImage, let repl = selectedReplacementImage else { return }
        createMapping(project: proj, replacement: repl)
    }

    // After crop sheet resolves:
    func applyCropDecisions(mode: CropMode) {
        // Since ImageMapping is a struct, we can modify it as we append
        for var mapping in pendingCropMappings {
            mapping.cropMode = mode
            mappings.append(mapping)
        }
        pendingCropMappings.removeAll()
        showCropProposalSheet = false
    }

    // MARK: - Apply replacements

    func applyReplacements() async {
        guard let projectRoot = projectFolderURL, !mappings.isEmpty else { return }

        isReplacing = true
        replaceProgress = 0
        replaceProgressLabel = "Starting..."

        do {
            let result = try await replacer.applyReplacements(
                mappings: mappings,
                options: processingOptions,
                createBackup: createBackup,
                updateCodeReferences: updateCodeRefs,
                projectRoot: projectRoot,
                progress: { [weak self] fraction, label in
                    Task { @MainActor in
                        self?.replaceProgress = fraction
                        self?.replaceProgressLabel = label
                    }
                }
            )

            lastResult = result
            showResultSheet = true

            // Clear mappings for succeeded items
            for mapping in result.succeeded {
                mapping.replacementImage.isMapped = false
            }
            mappings.removeAll { mapping in
                result.succeeded.contains { $0.id == mapping.id }
            }
        } catch {
            errorMessage = error.localizedDescription
        }

        isReplacing = false
    }

    // MARK: - Multi-selection

    func toggleImageSelection(_ image: ProjectImage) {
        if selectedProjectImages.contains(image.id) {
            selectedProjectImages.remove(image.id)
        } else {
            selectedProjectImages.insert(image.id)
        }
    }

    func selectAllProjectImages() {
        selectedProjectImages = Set(filteredProjectImages.map(\.id))
    }

    func deselectAllProjectImages() {
        selectedProjectImages.removeAll()
    }

    var selectedImagesForWatermark: [ProjectImage] {
        projectImages.filter { selectedProjectImages.contains($0.id) }
    }

    // MARK: - Watermark

    func applyWatermark() {
        let images = selectedImagesForWatermark
        guard !images.isEmpty else { return }

        isWatermarking = true
        wmProgress = 0
        wmProgressLabel = "Starting..."

        let options = WatermarkOptions(
            fontSize: wmFontSizeAuto ? 0 : wmFontSize,
            fontColor: wmColorWhite ? .white : .black,
            opacity: wmOpacity,
            rotation: wmRotation,
            repeated: wmRepeated
        )

        // Run on background thread since WatermarkService is synchronous
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            do {
                let result = try self.watermarker.applyWatermarks(
                    images: images,
                    options: options,
                    createBackup: self.wmBackup,
                    projectRoot: self.projectFolderURL,
                    progress: { fraction, label in
                        DispatchQueue.main.async {
                            self.wmProgress = fraction
                            self.wmProgressLabel = label
                        }
                    }
                )

                DispatchQueue.main.async {
                    self.wmResult = result
                    self.showWmResultSheet = true
                    self.isWatermarking = false
                    self.selectedProjectImages.removeAll()
                    // Clear thumbnail cache so watermarked images show updated
                    ThumbnailGenerator.shared.clearCache()
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = error.localizedDescription
                    self.isWatermarking = false
                }
            }
        }
    }

    // MARK: - Images.ts

    func loadImagesTsFile() {
        guard let projectRoot = projectFolderURL else {
            // Let user pick a .ts file manually
            pickImagesTsFile()
            return
        }

        // Auto-detect
        if let found = imageTsParser.findImagesTsFile(in: projectRoot) {
            imageTsFileURL = found
            parseImagesTsFile()
        } else {
            pickImagesTsFile()
        }
    }

    func pickImagesTsFile() {
        let panel = NSOpenPanel()
        panel.title = "Select image config file (.ts, .js, .md, .txt, etc.)"
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = false
        // Allow any text-based file
        panel.allowedContentTypes = [.text, .sourceCode, .plainText, .json, .yaml]
        panel.allowsOtherFileTypes = true

        if panel.runModal() == .OK, let url = panel.url {
            imageTsFileURL = url
            // Auto-set project folder if not set
            if projectFolderURL == nil {
                // Guess project root: go up until we find package.json or node_modules
                var dir = url.deletingLastPathComponent()
                for _ in 0..<5 {
                    let pkgJson = dir.appendingPathComponent("package.json")
                    if FileManager.default.fileExists(atPath: pkgJson.path) {
                        projectFolderURL = dir
                        break
                    }
                    dir = dir.deletingLastPathComponent()
                }
                if projectFolderURL == nil {
                    projectFolderURL = url.deletingLastPathComponent()
                }
            }
            parseImagesTsFile()
        }
    }

    private func parseImagesTsFile() {
        guard let fileURL = imageTsFileURL, let projectRoot = projectFolderURL else { return }
        do {
            let result = try imageTsParser.parse(fileURL: fileURL, projectRoot: projectRoot)
            imageTsEntries = result.entries
            imageTsRawContent = result.rawContent
        } catch {
            errorMessage = "Failed to parse images.ts: \(error.localizedDescription)"
        }
    }

    func assignReplacementToEntry(_ entry: ImageTsEntry, replacementURL: URL) {
        let fm = FileManager.default
        let newFilename = replacementURL.lastPathComponent

        // Replace image in the SAME folder where the original image lives
        if let originalImageURL = entry.imageURL {
            let originalDir = originalImageURL.deletingLastPathComponent()
            let destURL = originalDir.appendingPathComponent(newFilename)

            do {
                // Don't overwrite if same file
                if destURL != replacementURL {
                    if fm.fileExists(atPath: destURL.path) {
                        try fm.removeItem(at: destURL)
                    }
                    try fm.copyItem(at: replacementURL, to: destURL)
                }
                entry.newFilename = newFilename
                // Clear thumbnail cache so replaced image shows updated
                ThumbnailGenerator.shared.clearCache()
            } catch {
                errorMessage = "Failed to copy image: \(error.localizedDescription)"
            }
        } else {
            // No original image found — fall back to public/ folder
            let projectRoot = projectFolderURL ?? imageTsFileURL!.deletingLastPathComponent()
            let publicDir = projectRoot.appendingPathComponent("public")
            let destURL = publicDir.appendingPathComponent(newFilename)

            do {
                if !fm.fileExists(atPath: publicDir.path) {
                    try fm.createDirectory(at: publicDir, withIntermediateDirectories: true)
                }
                if destURL != replacementURL {
                    if fm.fileExists(atPath: destURL.path) {
                        try fm.removeItem(at: destURL)
                    }
                    try fm.copyItem(at: replacementURL, to: destURL)
                }
                entry.newFilename = newFilename
            } catch {
                errorMessage = "Failed to copy image: \(error.localizedDescription)"
            }
        }
    }

    func saveImagesTsChanges() {
        guard let fileURL = imageTsFileURL else { return }
        do {
            let count = try imageTsParser.applyChanges(
                entries: imageTsEntries,
                originalContent: imageTsRawContent,
                to: fileURL
            )
            imageTsSaveCount = count
            showImageTsSaveResult = true
            // Reload to reflect changes
            parseImagesTsFile()
        } catch {
            errorMessage = "Failed to save images.ts: \(error.localizedDescription)"
        }
    }

    func revertEntryChanges(_ entry: ImageTsEntry) {
        entry.newFilename = nil
        entry.newAlt = nil
    }

    func revertAllImageTsChanges() {
        for entry in imageTsEntries {
            entry.newFilename = nil
            entry.newAlt = nil
        }
    }
}
