import Foundation
import UniformTypeIdentifiers
import ImageIO

@Observable
final class ProjectImage: Identifiable, Hashable {
    let id = UUID()
    let url: URL
    let relativePath: String
    let fileName: String
    let fileExtension: String
    let fileSize: Int64
    let width: Int
    let height: Int
    let utType: UTType?
    var codeReferences: [CodeReference] = []

    /// Auto-generated short ID (e.g. "P-01") — set after scanning
    var shortID: String = ""
    /// User-editable custom label for quick identification
    var customLabel: String = ""
    /// Display label: shows customLabel if set, otherwise shortID
    var displayLabel: String {
        customLabel.isEmpty ? shortID : customLabel
    }

    var isReferenced: Bool { !codeReferences.isEmpty }
    var referenceCount: Int { codeReferences.count }

    init(url: URL, projectRoot: URL) {
        self.url = url
        self.relativePath = url.path.replacingOccurrences(of: projectRoot.path + "/", with: "")
        self.fileName = url.lastPathComponent
        self.fileExtension = url.pathExtension.lowercased()
        self.utType = UTType(filenameExtension: url.pathExtension)

        let attrs = try? FileManager.default.attributesOfItem(atPath: url.path)
        self.fileSize = (attrs?[.size] as? Int64) ?? 0
        
        if let imageSource = CGImageSourceCreateWithURL(url as CFURL, nil),
           let imageProperties = CGImageSourceCopyPropertiesAtIndex(imageSource, 0, nil) as? [CFString: Any] {
            self.width = imageProperties[kCGImagePropertyPixelWidth] as? Int ?? 0
            self.height = imageProperties[kCGImagePropertyPixelHeight] as? Int ?? 0
        } else {
            self.width = 0
            self.height = 0
        }
    }

    static func == (lhs: ProjectImage, rhs: ProjectImage) -> Bool {
        lhs.url == rhs.url
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(url)
    }
}
