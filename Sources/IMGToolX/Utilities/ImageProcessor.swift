import AppKit
import CoreGraphics
import UniformTypeIdentifiers

final class ImageProcessor: Sendable {
    
    enum ProcessorError: LocalizedError {
        case cannotLoadImage(URL)
        case cannotCreateDestination(URL)
        case processingFailed(String)
        
        var errorDescription: String? {
            switch self {
            case .cannotLoadImage(let url): return "Could not load image at \(url.lastPathComponent)"
            case .cannotCreateDestination(let url): return "Could not create destination for \(url.lastPathComponent)"
            case .processingFailed(let msg): return "Processing failed: \(msg)"
            }
        }
    }
    
    static func processImage(
        at sourceURL: URL,
        to destinationURL: URL,
        options: ProcessingOptions
    ) throws {
        guard let nsImage = NSImage(contentsOf: sourceURL),
              let cgImage = nsImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            throw ProcessorError.cannotLoadImage(sourceURL)
        }
        
        var finalImage = cgImage
        
        // Handle cropping and resizing
        if options.cropMode == .centerCrop, let width = options.resizeWidth, let height = options.resizeHeight {
            finalImage = try centerCrop(finalImage, targetWidth: width, targetHeight: height)
        } else if options.cropMode == .manual, let cropRect = options.cropRect {
            finalImage = try crop(finalImage, to: cropRect)
            if let width = options.resizeWidth, let height = options.resizeHeight {
                finalImage = try resize(finalImage, width: width, height: height)
            }
        } else if let width = options.resizeWidth, let height = options.resizeHeight {
            // keepOriginal or fallback: just resize (squash)
            finalImage = try resize(finalImage, width: width, height: height)
        }
        
        // Determine output format
        let extensionToUse = options.outputFormat == .original 
            ? sourceURL.pathExtension.lowercased() 
            : options.outputFormat.fileExtension
            
        let utType: UTType
        switch extensionToUse {
        case "png": utType = .png
        case "jpg", "jpeg": utType = .jpeg
        case "webp": utType = .webP
        case "gif": utType = .gif
        case "ico": utType = .ico
        default: utType = .png
        }
        
        guard let destination = CGImageDestinationCreateWithURL(destinationURL as CFURL, utType.identifier as CFString, 1, nil) else {
            throw ProcessorError.cannotCreateDestination(destinationURL)
        }
        
        let properties: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: options.compressionLevel.rawValue as CFNumber
        ]
        
        CGImageDestinationAddImage(destination, finalImage, properties as CFDictionary)
        
        if !CGImageDestinationFinalize(destination) {
            throw ProcessorError.processingFailed("Finalization failed for \(destinationURL.lastPathComponent)")
        }
    }
    
    private static func resize(_ image: CGImage, width: Int, height: Int) throws -> CGImage {
        guard let colorSpace = image.colorSpace,
              let context = CGContext(
                data: nil,
                width: width,
                height: height,
                bitsPerComponent: image.bitsPerComponent,
                bytesPerRow: 0,
                space: colorSpace,
                bitmapInfo: image.bitmapInfo.rawValue
              ) else {
            throw ProcessorError.processingFailed("Could not create context for resizing")
        }
        
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height)))
        
        guard let resizedImage = context.makeImage() else {
            throw ProcessorError.processingFailed("Could not create resized image")
        }
        
        return resizedImage
    }
    
    private static func centerCrop(_ image: CGImage, targetWidth: Int, targetHeight: Int) throws -> CGImage {
        let imageWidth = CGFloat(image.width)
        let imageHeight = CGFloat(image.height)
        let targetRatio = CGFloat(targetWidth) / CGFloat(targetHeight)
        let imageRatio = imageWidth / imageHeight
        
        var cropRect: CGRect
        
        if imageRatio > targetRatio {
            // Image is wider than target. Crop horizontally.
            let newWidth = imageHeight * targetRatio
            let xOffset = (imageWidth - newWidth) / 2.0
            cropRect = CGRect(x: xOffset, y: 0, width: newWidth, height: imageHeight)
        } else {
            // Image is taller than target. Crop vertically.
            let newHeight = imageWidth / targetRatio
            let yOffset = (imageHeight - newHeight) / 2.0
            cropRect = CGRect(x: 0, y: yOffset, width: imageWidth, height: newHeight)
        }
        
        let croppedImage = try crop(image, to: cropRect)
        return try resize(croppedImage, width: targetWidth, height: targetHeight)
    }

    private static func crop(_ image: CGImage, to rect: CGRect) throws -> CGImage {
        let roundedRect = CGRect(x: round(rect.origin.x), y: round(rect.origin.y), width: round(rect.size.width), height: round(rect.size.height))
        guard let cropped = image.cropping(to: roundedRect) else {
            throw ProcessorError.processingFailed("Could not crop image")
        }
        return cropped
    }
}
