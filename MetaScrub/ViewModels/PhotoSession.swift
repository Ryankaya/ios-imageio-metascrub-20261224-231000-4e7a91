import SwiftUI
import PhotosUI

/// Owns the photo currently loaded from the picker. Shared by every tab.
@MainActor
final class PhotoSession: ObservableObject {
    @Published var pickerItem: PhotosPickerItem? {
        didSet { load() }
    }
    @Published private(set) var data: Data?
    @Published private(set) var report: PhotoReport?
    @Published private(set) var preview: UIImage?
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?
    /// Changes whenever a new photo is loaded so tab view models can discard stale results.
    @Published private(set) var loadID = UUID()

    private var loadTask: Task<Void, Never>?

    private func load() {
        loadTask?.cancel()
        guard let item = pickerItem else {
            data = nil; report = nil; preview = nil; loadID = UUID()
            return
        }
        isLoading = true
        errorMessage = nil
        loadTask = Task { [weak self] in
            do {
                guard let data = try await item.loadTransferable(type: Data.self) else {
                    throw ImageIOError.unreadable
                }
                let (report, thumb) = try await Task.detached(priority: .userInitiated) {
                    (try ImageMetadataService.report(for: data),
                     try ImageConversionService.thumbnail(from: data, maxPixelSize: 1400))
                }.value
                try Task.checkCancellation()
                self?.data = data
                self?.report = report
                self?.preview = UIImage(cgImage: thumb)
                self?.loadID = UUID()
            } catch is CancellationError {
                return
            } catch {
                self?.errorMessage = error.localizedDescription
            }
            self?.isLoading = false
        }
    }
}
