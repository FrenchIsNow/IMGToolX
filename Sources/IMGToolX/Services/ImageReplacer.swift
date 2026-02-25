import Foundation

final class ImageReplacer: Sendable {

    struct ReplacementResult {
        let succeeded: [ImageMapping]
        let failed: [(mapping: ImageMapping, error: String)]
        let backupDirectoryURL: URL?
        let codeFilesUpdated: Int
    }

    func applyReplacements(
        mappings: [ImageMapping],
        options: ProcessingOptions,
        createBackup: Bool,
        updateCodeReferences: Bool,
        projectRoot: URL,
        progress: @escaping @Sendable (Double, String) -> Void
    ) async throws -> ReplacementResult {
        let fm = FileManager.default
        var succeeded: [ImageMapping] = []
        var failed: [(ImageMapping, String)] = []
        var backupDir: URL?
        var codeFilesUpdated = 0
        let total = Double(mappings.count)

        // Create backup directory if needed
        if createBackup {
            let timestamp = ISO8601DateFormatter().string(from: Date())
                .replacingOccurrences(of: ":", with: "-")
            backupDir = projectRoot
                .appendingPathComponent(".image-swapper-backup")
                .appendingPathComponent(timestamp)
            try fm.createDirectory(at: backupDir!, withIntermediateDirectories: true)
        }

        let codeUpdater = CodeUpdater()

        for (index, mapping) in mappings.enumerated() {
            let fraction = Double(index + 1) / total
            progress(fraction, "Processing \(mapping.projectImage.fileName)...")

            do {
                let originalURL = mapping.projectImage.url

                // Backup original
                if let backupDir {
                    let relPath = mapping.projectImage.relativePath
                    let backupURL = backupDir.appendingPathComponent(relPath)
                    try fm.createDirectory(
                        at: backupURL.deletingLastPathComponent(),
                        withIntermediateDirectories: true
                    )
                    try fm.copyItem(at: originalURL, to: backupURL)
                }

                // Remove original
                try fm.removeItem(at: originalURL)

                // Determine destination
                let destinationURL: URL
                destinationURL = originalURL.deletingLastPathComponent()
                    .appendingPathComponent(mapping.newFileName)

                var mappingOptions = options
                mappingOptions.cropMode = mapping.cropMode
                if mapping.cropMode != .keepOriginal {
                    mappingOptions.resizeWidth = mapping.projectImage.width
                    mappingOptions.resizeHeight = mapping.projectImage.height
                }
                if mapping.cropMode == .manual {
                    mappingOptions.cropRect = mapping.manualCropRect
                }

                // Process and save replacement
                try ImageProcessor.processImage(
                    at: mapping.replacementImage.url,
                    to: destinationURL,
                    options: mappingOptions
                )

                // Update code references if extension changed
                if mapping.requiresCodeUpdate && updateCodeReferences {
                    let updated = try codeUpdater.updateReferences(
                        for: mapping,
                        codeReferences: mapping.projectImage.codeReferences,
                        projectRoot: projectRoot
                    )
                    codeFilesUpdated += updated
                }

                succeeded.append(mapping)
            } catch {
                failed.append((mapping, error.localizedDescription))
            }
        }

        return ReplacementResult(
            succeeded: succeeded,
            failed: failed,
            backupDirectoryURL: backupDir,
            codeFilesUpdated: codeFilesUpdated
        )
    }
}
