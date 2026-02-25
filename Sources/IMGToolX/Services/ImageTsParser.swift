import Foundation

/// Parses an images.ts file to extract all image entries with their key paths, filenames, and alt texts.
/// Supports nested objects, arrays, publicImage() calls, and literal string src values.
final class ImageTsParser: Sendable {

    struct ParseResult {
        let entries: [ImageTsEntry]
        let fileURL: URL
        let rawContent: String
    }

    /// Auto-detect image config files in a project (ts, tsx, js, jsx, md, txt)
    func findImagesTsFile(in projectRoot: URL) -> URL? {
        let basenames = ["images", "Images", "IMAGES"]
        let extensions = ["ts", "tsx", "js", "jsx", "md", "txt"]
        let directories = [
            "", "src/", "lib/", "src/lib/",
            "src/config/", "config/",
            "src/constants/", "constants/",
            "src/data/", "data/",
        ]
        var candidates: [String] = []
        for dir in directories {
            for base in basenames {
                for ext in extensions {
                    candidates.append("\(dir)\(base).\(ext)")
                }
            }
        }
        for candidate in candidates {
            let url = projectRoot.appendingPathComponent(candidate)
            if FileManager.default.fileExists(atPath: url.path) {
                return url
            }
        }
        return nil
    }

    // Pre-compiled regex patterns
    private static let keyObjectPattern = try! NSRegularExpression(pattern: #"^(\w+)\s*:\s*\{"#)
    private static let keyArrayPattern = try! NSRegularExpression(pattern: #"^(\w+)\s*:\s*\["#)
    private static let srcPublicImagePattern = try! NSRegularExpression(pattern: #"src\s*:\s*publicImage\(\s*"([^"]+)"\s*\)"#)
    private static let srcPublicImageMultilinePattern = try! NSRegularExpression(pattern: #"src\s*:\s*publicImage\(\s*$"#)
    private static let quotedStringPattern = try! NSRegularExpression(pattern: #"^"([^"]+)""#)
    private static let srcLiteralPattern = try! NSRegularExpression(pattern: #"src\s*:\s*"([^"]+)""#)
    private static let altPattern = try! NSRegularExpression(pattern: #"alt\s*:\s*"([^"]*)""#)

    /// Parse an images.ts file
    func parse(fileURL: URL, projectRoot: URL) throws -> ParseResult {
        let content = try String(contentsOf: fileURL, encoding: .utf8)
        let lines = content.components(separatedBy: "\n")
        var entries: [ImageTsEntry] = []

        // Resolve public folder (Next.js convention)
        let publicDir = projectRoot.appendingPathComponent("public")

        // We track the key path via brace/bracket nesting
        var keyStack: [String] = []
        var arrayIndexStack: [Int] = [] // track array indices
        var inArrayStack: [Bool] = []   // whether current nesting level is array

        // Pending src/alt for current entry
        var pendingSrc: String?
        var pendingSrcLine: Int = 0
        var pendingAlt: String?
        var pendingAltLine: Int = 0

        for (lineIdx, line) in lines.enumerated() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            let lineNum = lineIdx + 1
            let nsRange = NSRange(trimmed.startIndex..., in: trimmed)

            // Detect key: { or key: [
            if let match = Self.keyObjectPattern.firstMatch(in: trimmed, range: nsRange) {
                let key = String(trimmed[Range(match.range(at: 1), in: trimmed)!])
                keyStack.append(key)
                inArrayStack.append(false)
                arrayIndexStack.append(0)
                continue
            }
            if let match = Self.keyArrayPattern.firstMatch(in: trimmed, range: nsRange) {
                let key = String(trimmed[Range(match.range(at: 1), in: trimmed)!])
                keyStack.append(key)
                inArrayStack.append(true)
                arrayIndexStack.append(0)
                continue
            }

            // Detect anonymous { inside an array (array element)
            if trimmed == "{" || trimmed == "{," {
                if let isArr = inArrayStack.last, isArr {
                    // Push array index context
                    let idx = arrayIndexStack.last ?? 0
                    keyStack.append("[\(idx)]")
                    inArrayStack.append(false)
                    arrayIndexStack.append(0)
                }
                continue
            }

            // Detect closing } or ],
            if trimmed.hasPrefix("}") || trimmed.hasPrefix("],") || trimmed == "]" || trimmed == "}," {
                // If we have pending src+alt, flush entry
                if let src = pendingSrc {
                    let fullKeyPath = keyStack.joined(separator: ".")
                        .replacingOccurrences(of: ".\\[", with: "[", options: .regularExpression)
                    let imageURL = resolveImageURL(filename: src, publicDir: publicDir)
                    let entry = ImageTsEntry(
                        keyPath: fullKeyPath,
                        originalFilename: src,
                        originalAlt: pendingAlt ?? "",
                        imageURL: imageURL,
                        srcLineNumber: pendingSrcLine,
                        altLineNumber: pendingAltLine > 0 ? pendingAltLine : pendingSrcLine
                    )
                    entries.append(entry)
                    pendingSrc = nil
                    pendingAlt = nil
                    pendingSrcLine = 0
                    pendingAltLine = 0
                }

                if trimmed.hasPrefix("]") {
                    // Closing array
                    if !keyStack.isEmpty { keyStack.removeLast() }
                    if !inArrayStack.isEmpty { inArrayStack.removeLast() }
                    if !arrayIndexStack.isEmpty { arrayIndexStack.removeLast() }
                } else if trimmed.hasPrefix("}") {
                    // Closing object
                    if !keyStack.isEmpty { keyStack.removeLast() }
                    if !inArrayStack.isEmpty { inArrayStack.removeLast() }
                    if !arrayIndexStack.isEmpty { arrayIndexStack.removeLast() }
                    // Increment parent array index if we're inside an array
                    if let isArr = inArrayStack.last, isArr {
                        if var idx = arrayIndexStack.last {
                            idx += 1
                            arrayIndexStack[arrayIndexStack.count - 1] = idx
                        }
                    }
                }
                continue
            }

            // Detect src: publicImage("filename")
            if let match = Self.srcPublicImagePattern.firstMatch(in: trimmed, range: nsRange) {
                pendingSrc = String(trimmed[Range(match.range(at: 1), in: trimmed)!])
                pendingSrcLine = lineNum
                continue
            }
            // Detect src: publicImage(\n "filename" on next line — multiline
            if Self.srcPublicImageMultilinePattern.firstMatch(in: trimmed, range: nsRange) != nil {
                // Look ahead for the filename on next line(s)
                for ahead in (lineIdx + 1)..<min(lineIdx + 4, lines.count) {
                    let nextTrimmed = lines[ahead].trimmingCharacters(in: .whitespaces)
                    let nextRange = NSRange(nextTrimmed.startIndex..., in: nextTrimmed)
                    if let fnMatch = Self.quotedStringPattern.firstMatch(in: nextTrimmed, range: nextRange) {
                        pendingSrc = String(nextTrimmed[Range(fnMatch.range(at: 1), in: nextTrimmed)!])
                        pendingSrcLine = lineNum
                        break
                    }
                }
                continue
            }
            // Detect src: "/path/file.ext" (literal)
            if let match = Self.srcLiteralPattern.firstMatch(in: trimmed, range: nsRange) {
                pendingSrc = String(trimmed[Range(match.range(at: 1), in: trimmed)!])
                pendingSrcLine = lineNum
                continue
            }

            // Detect alt: "text"
            if let match = Self.altPattern.firstMatch(in: trimmed, range: nsRange) {
                pendingAlt = String(trimmed[Range(match.range(at: 1), in: trimmed)!])
                pendingAltLine = lineNum
                continue
            }
        }

        return ParseResult(entries: entries, fileURL: fileURL, rawContent: content)
    }

    /// Update the images.ts file content with new filenames/alts
    func applyChanges(entries: [ImageTsEntry], originalContent: String, to fileURL: URL) throws -> Int {
        var lines = originalContent.components(separatedBy: "\n")
        var changesCount = 0

        // Process entries in reverse line order to avoid offset issues
        let changedEntries = entries.filter(\.hasChanges).sorted { $0.srcLineNumber > $1.srcLineNumber }

        for entry in changedEntries {
            // Replace filename in src line
            if let newFilename = entry.newFilename {
                let srcIdx = entry.srcLineNumber - 1
                if srcIdx >= 0 && srcIdx < lines.count {
                    let oldLine = lines[srcIdx]
                    let updatedLine = oldLine.replacingOccurrences(of: entry.originalFilename, with: newFilename)
                    if updatedLine != oldLine {
                        lines[srcIdx] = updatedLine
                        changesCount += 1
                    }
                }
            }

            // Replace alt text
            if let newAlt = entry.newAlt {
                let altIdx = entry.altLineNumber - 1
                if altIdx >= 0 && altIdx < lines.count {
                    let oldLine = lines[altIdx]
                    let updatedLine = oldLine.replacingOccurrences(of: entry.originalAlt, with: newAlt)
                    if updatedLine != oldLine {
                        lines[altIdx] = updatedLine
                        changesCount += 1
                    }
                }
            }
        }

        if changesCount > 0 {
            let newContent = lines.joined(separator: "\n")
            try newContent.write(to: fileURL, atomically: true, encoding: .utf8)
        }

        return changesCount
    }

    private func resolveImageURL(filename: String, publicDir: URL) -> URL? {
        // If filename starts with /, it's relative to public dir
        let cleanName: String
        if filename.hasPrefix("/") {
            cleanName = String(filename.dropFirst())
        } else {
            cleanName = filename
        }

        // Try direct in public/
        let directURL = publicDir.appendingPathComponent(cleanName)
        if FileManager.default.fileExists(atPath: directURL.path) {
            return directURL
        }

        // Try URL-decoded version
        if let decoded = cleanName.removingPercentEncoding {
            let decodedURL = publicDir.appendingPathComponent(decoded)
            if FileManager.default.fileExists(atPath: decodedURL.path) {
                return decodedURL
            }
        }

        return nil
    }
}
