import Foundation
import SwiftUI
import UniformTypeIdentifiers
import ImageIO

@Observable
final class ReplacementImage: Identifiable, Hashable {
    let id = UUID()
    let url: URL
    let fileName: String
    let fileExtension: String
    let fileSize: Int64
    let width: Int
    let height: Int
    var isMapped: Bool = false

    /// Auto-generated short ID (e.g. "R-01") — set after loading
    var shortID: String = ""
    /// User-editable custom label for quick identification
    var customLabel: String = ""
    /// Display label: shows customLabel if set, otherwise shortID
    var displayLabel: String {
        customLabel.isEmpty ? shortID : customLabel
    }

    init(url: URL) {
        self.url = url
        self.fileName = url.lastPathComponent
        self.fileExtension = url.pathExtension.lowercased()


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

    static func == (lhs: ReplacementImage, rhs: ReplacementImage) -> Bool {
        lhs.url == rhs.url
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(url)
    }
}

// Transferable for drag-and-drop
extension ReplacementImage: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        ProxyRepresentation(exporting: \.url)
    }
}
