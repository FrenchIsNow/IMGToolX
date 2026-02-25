import Foundation

final class CodeUpdater: Sendable {

    /// Updates all code references for a mapping where the extension changed.
    /// Returns the number of code files modified.
    func updateReferences(
        for mapping: ImageMapping,
        codeReferences: [CodeReference],
        projectRoot: URL
    ) throws -> Int {
        let oldFileName = mapping.projectImage.fileName
        let newFileName = mapping.newFileName

        guard oldFileName != newFileName else { return 0 }

        // Group references by file
        let refsByFile = Dictionary(grouping: codeReferences) { $0.fileURL }
        var filesModified = 0

        for (fileURL, _) in refsByFile {
            guard var content = try? String(contentsOf: fileURL, encoding: .utf8) else { continue }

            let oldContent = content

            // Replace all occurrences of the old filename with the new one
            // This handles src="/images/hero.png" -> src="/images/hero.webp"
            content = content.replacingOccurrences(of: oldFileName, with: newFileName)

            // Also handle path without extension changes
            // e.g., if the path uses a different separator or relative format
            let oldStem = (oldFileName as NSString).deletingPathExtension
            let oldExt = mapping.projectImage.fileExtension
            let newExt = mapping.replacementImage.fileExtension

            // Replace patterns like "hero.png" that might have directory prefixes
            content = content.replacingOccurrences(
                of: "\(oldStem).\(oldExt)",
                with: "\(oldStem).\(newExt)"
            )

            if content != oldContent {
                try content.write(to: fileURL, atomically: true, encoding: .utf8)
                filesModified += 1
            }
        }

        return filesModified
    }
}
