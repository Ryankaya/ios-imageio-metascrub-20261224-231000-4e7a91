import Foundation
import UniformTypeIdentifiers

struct ScrubOutcome {
    let fileURL: URL
    let before: PhotoReport
    let after: PhotoReport
}

@MainActor
final class ScrubViewModel: ObservableObject {
    @Published var selection: Set<MetadataKind> = Set(MetadataKind.scrubbable)
    @Published private(set) var outcome: ScrubOutcome?
    @Published private(set) var isWorking = false
    @Published var errorMessage: String?

    func binding(for kind: MetadataKind) -> Bool { selection.contains(kind) }

    func set(_ kind: MetadataKind, enabled: Bool) {
        if enabled { selection.insert(kind) } else { selection.remove(kind) }
        outcome = nil
    }

    func reset() {
        outcome = nil
        errorMessage = nil
    }

    func scrub(data: Data, report: PhotoReport) async {
        guard !selection.isEmpty else { return }
        isWorking = true
        errorMessage = nil
        let kinds = selection
        do {
            outcome = try await Task.detached(priority: .userInitiated) { () -> ScrubOutcome in
                let result = try ImageMetadataService.scrub(data: data, removing: kinds, report: report)
                let after = try ImageMetadataService.report(for: result.data)
                let ext = UTType(result.type)?.preferredFilenameExtension ?? "img"
                let url = FileManager.default.temporaryDirectory
                    .appendingPathComponent("Scrubbed-\(Int(Date().timeIntervalSince1970)).\(ext)")
                try result.data.write(to: url, options: .atomic)
                return ScrubOutcome(fileURL: url, before: report, after: after)
            }.value
        } catch {
            errorMessage = error.localizedDescription
        }
        isWorking = false
    }
}
