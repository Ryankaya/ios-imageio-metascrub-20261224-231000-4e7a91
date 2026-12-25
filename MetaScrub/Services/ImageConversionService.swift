import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Downsampling and transcoding through ImageIO. Thumbnails are produced straight from the encoded
/// data, so a 48 MP original is never fully decoded into memory.
enum ImageConversionService {
    static func availableFormats() -> [ExportFormat] {
        let supported = (CGImageDestinationCopyTypeIdentifiers() as? [String]) ?? []
        return ExportFormat.allCases.filter { supported.contains($0.utType.identifier) }
    }

    static func thumbnail(from data: Data, maxPixelSize: Int) throws -> CGImage {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { throw ImageIOError.unreadable }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: max(1, maxPixelSize)
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            throw ImageIOError.unreadable
        }
        return image
    }

    /// Resizes to `maxPixelSize` on the longest edge and encodes in `format`. Metadata is not carried over.
    static func convert(data: Data, format: ExportFormat, maxPixelSize: Int, quality: Double) throws -> (data: Data, width: Int, height: Int) {
        let image = try thumbnail(from: data, maxPixelSize: maxPixelSize)
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(output, format.utType.identifier as CFString, 1, nil) else {
            throw ImageIOError.unsupportedDestination(format.title)
        }
        var options: [CFString: Any] = [:]
        if format.isLossy {
            options[kCGImageDestinationLossyCompressionQuality] = min(1, max(0.05, quality))
        }
        CGImageDestinationAddImage(destination, image, options as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw ImageIOError.writeFailed }
        return (output as Data, image.width, image.height)
    }
}
