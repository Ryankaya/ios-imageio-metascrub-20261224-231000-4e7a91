import SwiftUI
import PhotosUI

extension PrivacyRisk {
    var color: Color {
        switch self {
        case .none: return .green
        case .low: return .teal
        case .medium: return .orange
        case .high: return .red
        }
    }
}

func byteString(_ count: Int) -> String {
    ByteCountFormatter.string(fromByteCount: Int64(count), countStyle: .file)
}

struct RiskBadge: View {
    let risk: PrivacyRisk

    var body: some View {
        Text(risk.label)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(risk.color.opacity(0.18), in: Capsule())
            .foregroundColor(risk.color)
    }
}

/// Photo preview plus the picker button. Every tab starts with this.
struct PhotoHeader: View {
    @EnvironmentObject private var session: PhotoSession

    var body: some View {
        VStack(spacing: 12) {
            if let image = session.preview {
                Image(uiImage: image)
                    .resizable().scaledToFit()
                    .frame(maxHeight: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .accessibilityLabel("Selected photo preview")
            }
            PhotosPicker(selection: $session.pickerItem, matching: .images, photoLibrary: .shared()) {
                Label(session.preview == nil ? "Choose a photo" : "Choose another photo",
                      systemImage: "photo.on.rectangle.angled")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            if session.isLoading { ProgressView("Reading metadata…") }
            if let message = session.errorMessage {
                Text(message).font(.footnote).foregroundColor(.red)
            }
        }
        .frame(maxWidth: .infinity)
        .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
    }
}

struct EmptyPrompt: View {
    let symbol: String
    let text: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: symbol).font(.largeTitle).foregroundColor(.secondary)
            Text(text).font(.subheadline).foregroundColor(.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }
}
