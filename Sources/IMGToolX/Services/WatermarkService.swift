import AppKit
import Foundation
import CoreGraphics
import CoreText

struct WatermarkOptions {
    var fontSize: CGFloat = 0 // 0 = auto (proportional to image)
    var fontColor: NSColor = .white
    var opacity: CGFloat = 0.5
    var rotation: CGFloat = -30 // degrees
    var repeated: Bool = true // repeat the text across the entire image
}

final class WatermarkService: Sendable {

    struct WatermarkResult {
        let succeeded: [ProjectImage]
        let failed: [(image: ProjectImage, error: String)]
        let backupDirectoryURL: URL?
    }

    func applyWatermarks(
        images: [ProjectImage],
        options: WatermarkOptions,
        createBackup: Bool,
        projectRoot: URL?,
        progress: @escaping @Sendable (Double, String) -> Void
    ) throws -> WatermarkResult {
        let fm = FileManager.default
        var succeeded: [ProjectImage] = []
        var failed: [(ProjectImage, String)] = []
        var backupDir: URL?
        let total = Double(images.count)

        // Create backup if needed
        if createBackup, let projectRoot {
            let timestamp = ISO8601DateFormatter().string(from: Date())
                .replacingOccurrences(of: ":", with: "-")
            backupDir = projectRoot
                .appendingPathComponent(".image-swapper-backup")
                .appendingPathComponent("watermark-\(timestamp)")
            try fm.createDirectory(at: backupDir!, withIntermediateDirectories: true)
        }

        for (index, image) in images.enumerated() {
            let fraction = Double(index + 1) / total
            progress(fraction, "Watermarking \(image.fileName)...")

            do {
                // Skip SVGs — can't rasterize easily
                if image.fileExtension == "svg" {
                    failed.append((image, "SVG files not supported for watermark"))
                    continue
                }

                // Backup original
                if let backupDir {
                    let backupURL = backupDir.appendingPathComponent(image.relativePath)
                    try fm.createDirectory(
                        at: backupURL.deletingLastPathComponent(),
                        withIntermediateDirectories: true
                    )
                    try fm.copyItem(at: image.url, to: backupURL)
                }

                // Load image
                guard let nsImage = NSImage(contentsOf: image.url),
                      let cgImage = nsImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
                    failed.append((image, "Cannot load image"))
                    continue
                }

                let width = cgImage.width
                let height = cgImage.height

                // Determine text to write
                let text = image.displayLabel

                // Calculate font size — auto = ~8% of the smallest dimension
                let autoFontSize = max(CGFloat(min(width, height)) * 0.08, 14)
                let fontSize = options.fontSize > 0 ? options.fontSize : autoFontSize

                // Create bitmap context (same size as original)
                guard let colorSpace = cgImage.colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB),
                      let context = CGContext(
                        data: nil,
                        width: width,
                        height: height,
                        bitsPerComponent: 8,
                        bytesPerRow: 0,
                        space: colorSpace,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                      ) else {
                    failed.append((image, "Cannot create graphics context"))
                    continue
                }

                // Draw original image
                context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))

                // Set up text attributes
                let font = CTFontCreateWithName("Helvetica-Bold" as CFString, fontSize, nil)
                let color = options.fontColor.withAlphaComponent(options.opacity)

                let attributes: [NSAttributedString.Key: Any] = [
                    .font: font,
                    .foregroundColor: color
                ]
                let attrString = NSAttributedString(string: text, attributes: attributes)
                let line = CTLineCreateWithAttributedString(attrString)
                let textBounds = CTLineGetBoundsWithOptions(line, .useOpticalBounds)

                if options.repeated {
                    // Tile the watermark across the whole image
                    let rotationRad = options.rotation * .pi / 180.0
                    let spacingX = textBounds.width + fontSize * 2
                    let spacingY = textBounds.height + fontSize * 4

                    // Extend range to cover rotated canvas
                    let diagonal = sqrt(CGFloat(width * width + height * height))

                    context.saveGState()
                    context.translateBy(x: CGFloat(width) / 2, y: CGFloat(height) / 2)
                    context.rotate(by: rotationRad)

                    var y = -diagonal / 2
                    while y < diagonal / 2 {
                        var x = -diagonal / 2
                        while x < diagonal / 2 {
                            context.saveGState()
                            context.translateBy(x: x, y: y)
                            context.textPosition = CGPoint(x: 0, y: 0)
                            CTLineDraw(line, context)
                            context.restoreGState()
                            x += spacingX
                        }
                        y += spacingY
                    }
                    context.restoreGState()
                } else {
                    // Single watermark centered
                    let rotationRad = options.rotation * .pi / 180.0
                    context.saveGState()
                    context.translateBy(x: CGFloat(width) / 2, y: CGFloat(height) / 2)
                    context.rotate(by: rotationRad)
                    context.textPosition = CGPoint(
                        x: -textBounds.width / 2,
                        y: -textBounds.height / 2
                    )
                    CTLineDraw(line, context)
                    context.restoreGState()
                }

                // Export back to the original format
                guard let outputImage = context.makeImage() else {
                    failed.append((image, "Cannot generate output image"))
                    continue
                }

                try saveImage(outputImage, to: image.url, format: image.fileExtension)
                succeeded.append(image)

            } catch {
                failed.append((image, error.localizedDescription))
            }
        }

        return WatermarkResult(
            succeeded: succeeded,
            failed: failed,
            backupDirectoryURL: backupDir
        )
    }

    private func saveImage(_ cgImage: CGImage, to url: URL, format: String) throws {
        let utType: CFString
        switch format {
        case "png", "ico":
            utType = "public.png" as CFString
        case "jpg", "jpeg":
            utType = "public.jpeg" as CFString
        case "webp":
            utType = "public.webp" as CFString
        case "gif":
            utType = "com.compuserve.gif" as CFString
        default:
            utType = "public.png" as CFString
        }

        guard let destination = CGImageDestinationCreateWithURL(url as CFURL, utType, 1, nil) else {
            throw WatermarkError.cannotSave(url.path)
        }

        let properties: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: 0.92
        ]
        CGImageDestinationAddImage(destination, cgImage, properties as CFDictionary)

        if !CGImageDestinationFinalize(destination) {
            throw WatermarkError.cannotSave(url.path)
        }
    }

    enum WatermarkError: LocalizedError {
        case cannotSave(String)

        var errorDescription: String? {
            switch self {
            case .cannotSave(let path):
                return "Cannot save image: \(path)"
            }
        }
    }
}
