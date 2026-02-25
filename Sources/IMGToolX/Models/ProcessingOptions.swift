import Foundation

enum ImageFormat: String, CaseIterable, Identifiable {
    case original = "Original"
    case png = "PNG"
    case jpeg = "JPEG"
    case webp = "WebP"
    
    var id: String { self.rawValue }
    
    var fileExtension: String {
        switch self {
        case .original: return ""
        case .png: return "png"
        case .jpeg: return "jpg"
        case .webp: return "webp"
        }
    }
}

enum CompressionLevel: Double, CaseIterable, Identifiable {
    case low = 0.92
    case medium = 0.75
    case high = 0.50
    case extreme = 0.25
    
    var id: Double { self.rawValue }
    
    var label: String {
        switch self {
        case .low: return "Low (Best Quality)"
        case .medium: return "Medium"
        case .high: return "High"
        case .extreme: return "Extreme (Smallest Size)"
        }
    }
}

struct ProcessingOptions: Sendable {
    var compressionLevel: CompressionLevel = .low
    var outputFormat: ImageFormat = .original
    var resizeWidth: Int? = nil
    var resizeHeight: Int? = nil
    var cropMode: CropMode = .keepOriginal
    var cropRect: CGRect? = nil
}
