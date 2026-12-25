import Foundation

enum PrivacyRisk: Int, Comparable {
    case none, low, medium, high

    static func < (lhs: PrivacyRisk, rhs: PrivacyRisk) -> Bool { lhs.rawValue < rhs.rawValue }

    var label: String {
        switch self {
        case .none: return "Clean"
        case .low: return "Low"
        case .medium: return "Moderate"
        case .high: return "High"
        }
    }
}

/// What a piece of metadata reveals about you. Drives both the inspector and the scrubber.
enum MetadataKind: String, CaseIterable, Identifiable, Hashable {
    case location, device, timestamps, authorship, technical

    var id: String { rawValue }

    static var scrubbable: [MetadataKind] { allCases.filter { $0 != .technical } }

    var title: String {
        switch self {
        case .location: return "Location"
        case .device: return "Device & software"
        case .timestamps: return "Date & time"
        case .authorship: return "Authorship"
        case .technical: return "Technical"
        }
    }

    var detail: String {
        switch self {
        case .location: return "GPS coordinates, altitude, heading and speed."
        case .device: return "Make, model, lens, serial numbers, OS and app versions."
        case .timestamps: return "When the photo was captured, digitized and edited."
        case .authorship: return "Artist, copyright, captions, IPTC and comments."
        case .technical: return "Dimensions, exposure, colour profile. Always kept."
        }
    }

    var symbol: String {
        switch self {
        case .location: return "location.fill"
        case .device: return "camera.fill"
        case .timestamps: return "clock.fill"
        case .authorship: return "person.text.rectangle.fill"
        case .technical: return "slider.horizontal.3"
        }
    }

    var risk: PrivacyRisk {
        switch self {
        case .location: return .high
        case .device, .timestamps, .authorship: return .medium
        case .technical: return .none
        }
    }
}

struct MetadataEntry: Identifiable, Hashable {
    let group: String
    let key: String
    let value: String
    let kind: MetadataKind

    var id: String { group + "." + key }
}

struct GeoCoordinate: Equatable {
    let latitude: Double
    let longitude: Double
    let altitude: Double?

    var formatted: String {
        String(format: "%.5f°, %.5f°", latitude, longitude)
    }

    var mapsURL: URL? {
        URL(string: "https://maps.apple.com/?ll=\(latitude),\(longitude)&q=Photo%20location")
    }
}

struct PhotoReport: Equatable {
    let pixelWidth: Int
    let pixelHeight: Int
    let byteCount: Int
    let typeIdentifier: String?
    let entries: [MetadataEntry]
    let coordinate: GeoCoordinate?

    func entries(of kind: MetadataKind) -> [MetadataEntry] {
        entries.filter { $0.kind == kind }
    }

    var presentKinds: [MetadataKind] {
        MetadataKind.scrubbable.filter { !entries(of: $0).isEmpty }
    }

    var risk: PrivacyRisk {
        presentKinds.map(\.risk).max() ?? .none
    }

    var longestEdge: Int { max(pixelWidth, pixelHeight) }
}
