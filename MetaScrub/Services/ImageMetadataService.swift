import Foundation
import ImageIO

/// Reads and rewrites image metadata with ImageIO, without ever decoding pixels.
enum ImageMetadataService {
    /// Dictionaries that can be dropped wholesale once everything inside them is selected.
    /// {TIFF} and {Exif} are never removed wholesale because they carry rendering data.
    private static let wholeGroupRemovable: Set<String> = ["{GPS}", "{IPTC}", "{MakerApple}", "{ExifAux}"]

    // MARK: Reading

    static func report(for data: Data) throws -> PhotoReport {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetCount(source) > 0,
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any]
        else { throw ImageIOError.unreadable }

        var entries: [MetadataEntry] = []
        for (group, value) in props.sorted(by: { $0.key < $1.key }) {
            if let dict = value as? [String: Any] {
                for (key, inner) in dict.sorted(by: { $0.key < $1.key }) {
                    entries.append(MetadataEntry(group: group, key: key, value: describe(inner),
                                                 kind: classify(group: group, key: key)))
                }
            } else {
                entries.append(MetadataEntry(group: "{File}", key: group, value: describe(value), kind: .technical))
            }
        }

        let width = props[kCGImagePropertyPixelWidth as String] as? Int ?? 0
        let height = props[kCGImagePropertyPixelHeight as String] as? Int ?? 0
        let type = CGImageSourceGetType(source) as String?

        return PhotoReport(pixelWidth: width, pixelHeight: height, byteCount: data.count,
                           typeIdentifier: type, entries: entries,
                           coordinate: coordinate(from: props[kCGImagePropertyGPSDictionary as String] as? [String: Any]))
    }

    static func classify(group: String, key: String) -> MetadataKind {
        switch group {
        case "{GPS}": return .location
        case "{IPTC}": return .authorship
        case "{MakerApple}", "{ExifAux}": return .device
        case "{TIFF}":
            switch key {
            case "Make", "Model", "Software", "HostComputer": return .device
            case "DateTime": return .timestamps
            case "Artist", "Copyright", "ImageDescription": return .authorship
            default: return .technical
            }
        case "{Exif}":
            if key.contains("Serial") || ["LensModel", "LensMake", "LensSpecification", "CameraOwnerName"].contains(key) {
                return .device
            }
            if key.hasPrefix("DateTime") || key.hasPrefix("SubsecTime") || key.hasPrefix("OffsetTime") {
                return .timestamps
            }
            if key == "UserComment" { return .authorship }
            return .technical
        default:
            return .technical
        }
    }

    private static func coordinate(from gps: [String: Any]?) -> GeoCoordinate? {
        guard let gps,
              var lat = gps[kCGImagePropertyGPSLatitude as String] as? Double,
              var lon = gps[kCGImagePropertyGPSLongitude as String] as? Double
        else { return nil }
        if (gps[kCGImagePropertyGPSLatitudeRef as String] as? String) == "S" { lat = -lat }
        if (gps[kCGImagePropertyGPSLongitudeRef as String] as? String) == "W" { lon = -lon }
        return GeoCoordinate(latitude: lat, longitude: lon,
                             altitude: gps[kCGImagePropertyGPSAltitude as String] as? Double)
    }

    private static func describe(_ value: Any) -> String {
        switch value {
        case let data as Data: return "<\(data.count) bytes>"
        case let array as [Any]: return array.map(describe).joined(separator: ", ")
        case let dict as [String: Any]: return "{\(dict.count) values}"
        default: return "\(value)"
        }
    }

    // MARK: Scrubbing

    /// Re-encodes the container with the selected metadata nulled out. Pixel data is copied from the
    /// source image and orientation is preserved, so the picture still displays upright.
    static func scrub(data: Data, removing kinds: Set<MetadataKind>, report: PhotoReport) throws -> (data: Data, type: String) {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let type = CGImageSourceGetType(source)
        else { throw ImageIOError.unreadable }

        var options: [String: Any] = [:]
        let selected = report.entries.filter { kinds.contains($0.kind) }
        for (group, items) in Dictionary(grouping: selected, by: \.group) {
            let total = report.entries.filter { $0.group == group }.count
            if wholeGroupRemovable.contains(group), items.count == total {
                options[group] = kCFNull as Any
            } else {
                var nulls: [String: Any] = [:]
                for item in items { nulls[item.key] = kCFNull as Any }
                options[group] = nulls
            }
        }
        // XMP packets duplicate EXIF/IPTC fields, so drop them whenever anything is being scrubbed.
        options[kCGImageMetadataShouldExcludeGPS as String] = kinds.contains(.location)
        options[kCGImageMetadataShouldExcludeXMP as String] = !kinds.isEmpty

        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(output, type, 1, nil) else {
            throw ImageIOError.unsupportedDestination(type as String)
        }
        CGImageDestinationAddImageFromSource(destination, source, 0, options as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw ImageIOError.writeFailed }
        return (output as Data, type as String)
    }
}
