import Foundation

final class CodeReferenceParser: Sendable {

    func parseReferences(
        codeFiles: [URL],
        projectRoot: URL,
        knownImages: [ProjectImage]
    ) async -> [CodeReference] {
        // Build lookup by filename and relative path for fast matching
        let imageByRelPath = Dictionary(
            knownImages.map { ($0.relativePath, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let imageByName = Dictionary(
            knownImages.map { ($0.fileName, $0) },
            uniquingKeysWith: { first, _ in first }
        )

        var allReferences: [CodeReference] = []

        for fileURL in codeFiles {
            guard let content = try? String(contentsOf: fileURL, encoding: .utf8) else { continue }
            let relFilePath = fileURL.path.replacingOccurrences(of: projectRoot.path + "/", with: "")
            let lines = content.components(separatedBy: "\n")

            for (lineIndex, line) in lines.enumerated() {
                for (pattern, refType) in RegexPatterns.allPatterns() {
                    guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else { continue }
                    let range = NSRange(line.startIndex..., in: line)
                    let matches = regex.matches(in: line, options: [], range: range)

                    for match in matches {
                        guard match.numberOfRanges >= 2,
                              let captureRange = Range(match.range(at: 1), in: line) else { continue }

                        let matchedPath = String(line[captureRange])

                        // Skip external URLs
                        if matchedPath.hasPrefix("http://") || matchedPath.hasPrefix("https://") ||
                           matchedPath.hasPrefix("data:") {
                            continue
                        }

                        // Resolve the path to find the matching image
                        let resolvedImage = resolveImage(
                            matchedPath: matchedPath,
                            codeFileURL: fileURL,
                            projectRoot: projectRoot,
                            imageByRelPath: imageByRelPath,
                            imageByName: imageByName
                        )

                        let ref = CodeReference(
                            fileURL: fileURL,
                            relativeFilePath: relFilePath,
                            lineNumber: lineIndex + 1,
                            matchedPath: matchedPath,
                            referenceType: refType
                        )

                        allReferences.append(ref)

                        // Link the reference to the image if found
                        if let image = resolvedImage {
                            image.codeReferences.append(ref)
                        }
                    }
                }
            }
        }

        return allReferences
    }

    private func resolveImage(
        matchedPath: String,
        codeFileURL: URL,
        projectRoot: URL,
        imageByRelPath: [String: ProjectImage],
        imageByName: [String: ProjectImage]
    ) -> ProjectImage? {
        let cleanPath = matchedPath
            .replacingOccurrences(of: "~", with: "")
            .trimmingCharacters(in: .whitespaces)

        // Try absolute path (from project root or public folder)
        if cleanPath.hasPrefix("/") {
            let withoutSlash = String(cleanPath.dropFirst())
            // Try direct from root
            if let img = imageByRelPath[withoutSlash] { return img }
            // Try from public/ (Next.js convention)
            if let img = imageByRelPath["public/\(withoutSlash)"] { return img }
        }

        // Try relative path from the code file's directory
        let codeDir = codeFileURL.deletingLastPathComponent()
        let resolved = codeDir.appendingPathComponent(cleanPath).standardized
        let relResolved = resolved.path.replacingOccurrences(of: projectRoot.path + "/", with: "")
        if let img = imageByRelPath[relResolved] { return img }

        // Try matching by filename only (last resort)
        let filename = (cleanPath as NSString).lastPathComponent
        if let img = imageByName[filename] { return img }

        return nil
    }
}
