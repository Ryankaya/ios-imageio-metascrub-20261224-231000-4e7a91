import Foundation
import UniformTypeIdentifiers

enum ExportFormat: String, CaseIterable, Identifiable {
    case jpeg, heic, png

    var id: String { rawValue }

    var title: String { rawValue.uppercased() }

    var utType: UTType {
        switch self {
        case .jpeg: return .jpeg
        case .heic: return .heic
        case .png: return .png
        }
    }

    var isLossy: Bool { self != .png }
}

enum ImageIOError: LocalizedError {
    case unreadable
    case unsupportedDestination(String)
    case writeFailed

    var errorDescription: String? {
        switch self {
        case .unreadable: return "This file couldn't be read as an image."
        case .unsupportedDestination(let t): return "This device can't write \(t) images."
        case .writeFailed: return "The image couldn't be written."
        }
    }
}
