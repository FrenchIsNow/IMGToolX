import Foundation

/// Represents one image entry parsed from an images.ts file
@Observable
final class ImageTsEntry: Identifiable {
    let id = UUID()
    /// Dot-separated key path in the IMAGES object (e.g. "heroMain", "gallery.talkSession", "homeBlogThumbnails[0]")
    let keyPath: String
    /// The raw filename string inside publicImage("...") or literal src
    let originalFilename: String
    /// The alt text
    let originalAlt: String
    /// Resolved URL to the actual image file on disk (in public/)
    let imageURL: URL?
    /// Line number in the .ts file where `src:` appears
    let srcLineNumber: Int
    /// Line number where `alt:` appears
    let altLineNumber: Int

    /// New filename chosen by user (nil = not changed)
    var newFilename: String?
    /// New alt text (nil = not changed)
    var newAlt: String?

    var hasChanges: Bool {
        newFilename != nil || newAlt != nil
    }

    /// The display name shown in the UI
    var displayKey: String {
        keyPath
    }

    /// Current effective filename
    var effectiveFilename: String {
        newFilename ?? originalFilename
    }

    /// Current effective alt
    var effectiveAlt: String {
        newAlt ?? originalAlt
    }

    init(keyPath: String, originalFilename: String, originalAlt: String, imageURL: URL?, srcLineNumber: Int, altLineNumber: Int) {
        self.keyPath = keyPath
        self.originalFilename = originalFilename
        self.originalAlt = originalAlt
        self.imageURL = imageURL
        self.srcLineNumber = srcLineNumber
        self.altLineNumber = altLineNumber
    }
}
