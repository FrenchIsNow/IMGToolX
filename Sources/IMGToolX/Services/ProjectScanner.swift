import Foundation

struct ScanResult {
    let projectImages: [ProjectImage]
    let codeFileURLs: [URL]
    let skippedDirectories: [String]
    let scanDuration: TimeInterval
    let totalFilesScanned: Int
}

final class ProjectScanner: Sendable {

    func scan(projectURL: URL) async throws -> ScanResult {
        // Perform file enumeration synchronously to avoid Swift 6 async iterator warning
        let (imageURLs, codeURLs, skipped, totalFiles, duration) = try scanSynchronously(projectURL: projectURL)

        let images = imageURLs.map { ProjectImage(url: $0, projectRoot: projectURL) }

        return ScanResult(
            projectImages: images.sorted { $0.relativePath < $1.relativePath },
            codeFileURLs: codeURLs,
            skippedDirectories: Array(Set(skipped)).sorted(),
            scanDuration: duration,
            totalFilesScanned: totalFiles
        )
    }

    private func scanSynchronously(projectURL: URL) throws -> (imageURLs: [URL], codeURLs: [URL], skipped: [String], totalFiles: Int, duration: TimeInterval) {
        let start = Date()
        var imageURLs: [URL] = []
        var codeURLs: [URL] = []
        var skipped: [String] = []
        var totalFiles = 0

        let fm = FileManager.default
        let keys: [URLResourceKey] = [.isDirectoryKey, .nameKey, .isRegularFileKey]

        guard let enumerator = fm.enumerator(
            at: projectURL,
            includingPropertiesForKeys: keys,
            options: [.skipsHiddenFiles]
        ) else {
            throw ScanError.cannotAccessFolder(projectURL.path)
        }

        for case let fileURL as URL in enumerator {
            guard let values = try? fileURL.resourceValues(forKeys: Set(keys)) else { continue }

            if values.isDirectory == true {
                let dirName = fileURL.lastPathComponent
                if FileExtensions.isExcludedDirectory(dirName) {
                    enumerator.skipDescendants()
                    skipped.append(dirName)
                    continue
                }
                continue
            }

            guard values.isRegularFile == true else { continue }
            totalFiles += 1

            let ext = fileURL.pathExtension.lowercased()
            if FileExtensions.isImage(ext) {
                imageURLs.append(fileURL)
            } else if FileExtensions.isCode(ext) {
                codeURLs.append(fileURL)
            }
        }

        let duration = Date().timeIntervalSince(start)
        return (imageURLs, codeURLs, skipped, totalFiles, duration)
    }

    enum ScanError: LocalizedError {
        case cannotAccessFolder(String)

        var errorDescription: String? {
            switch self {
            case .cannotAccessFolder(let path):
                return "Cannot access folder: \(path)"
            }
        }
    }
}
