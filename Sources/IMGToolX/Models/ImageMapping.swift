import Foundation
import CoreGraphics

enum CropMode: String, CaseIterable, Identifiable {
    case keepOriginal = "Keep Original"
    case centerCrop = "Center Crop (Same Size)"
    case manual = "Manual Crop"
    
    var id: String { self.rawValue }
}

struct ImageMapping: Identifiable {
    let id = UUID()
    let projectImage: ProjectImage
    let replacementImage: ReplacementImage

    var outputFormat: ImageFormat = .original
    var cropMode: CropMode = .keepOriginal
    var manualCropRect: CGRect?

    var finalExtension: String {
        if outputFormat == .original {
            return replacementImage.fileExtension
        }
        return outputFormat.fileExtension
    }

    var requiresCodeUpdate: Bool {
        projectImage.fileExtension != finalExtension
    }

    var newFileName: String {
        let stem = (projectImage.fileName as NSString).deletingPathExtension
        return "\(stem).\(finalExtension)"
    }
}
