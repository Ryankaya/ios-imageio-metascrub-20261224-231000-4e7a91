import Foundation

struct ConversionOutcome {
    let fileURL: URL
    let format: ExportFormat
    let width: Int
    let height: Int
    let byteCount: Int
}

@MainActor
final class ConvertViewModel: ObservableObject {
    let formats = ImageConversionService.availableFormats()

    @Published var format: ExportFormat = .jpeg
    /// Fraction of the original longest edge, 0.1...1.
    @Published var scale: Double = 0.5
    @Published var quality: Double = 0.8
    @Published private(set) var outcome: ConversionOutcome?
    @Published private(set) var isWorking = false
    @Published var errorMessage: String?

    func reset() {
        outcome = nil
        errorMessage = nil
    }

    func targetEdge(for report: PhotoReport) -> Int {
        max(1, Int(Double(report.longestEdge) * scale))
    }

    func convert(data: Data, report: PhotoReport) async {
        isWorking = true
        errorMessage = nil
        let (format, edge, quality) = (format, targetEdge(for: report), quality)
        do {
            outcome = try await Task.detached(priority: .userInitiated) { () -> ConversionOutcome in
                let result = try ImageConversionService.convert(data: data, format: format, maxPixelSize: edge, quality: quality)
                let ext = format.utType.preferredFilenameExtension ?? format.rawValue
                let url = FileManager.default.temporaryDirectory
                    .appendingPathComponent("Converted-\(Int(Date().timeIntervalSince1970)).\(ext)")
                try result.data.write(to: url, options: .atomic)
                return ConversionOutcome(fileURL: url, format: format, width: result.width,
                                         height: result.height, byteCount: result.data.count)
            }.value
        } catch {
            errorMessage = error.localizedDescription
        }
        isWorking = false
    }
}
