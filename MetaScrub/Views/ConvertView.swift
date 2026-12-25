import SwiftUI

struct ConvertView: View {
    @EnvironmentObject private var session: PhotoSession
    @StateObject private var viewModel = ConvertViewModel()

    var body: some View {
        NavigationStack {
            List {
                Section { PhotoHeader() }

                if let report = session.report, let data = session.data {
                    Section("Output") {
                        Picker("Format", selection: $viewModel.format) {
                            ForEach(viewModel.formats) { Text($0.title).tag($0) }
                        }
                        .pickerStyle(.segmented)

                        VStack(alignment: .leading) {
                            let edge = viewModel.targetEdge(for: report)
                            Text("Longest edge: \(edge) px").font(.subheadline)
                            Slider(value: $viewModel.scale, in: 0.1...1, step: 0.05)
                        }
                        if viewModel.format.isLossy {
                            VStack(alignment: .leading) {
                                Text("Quality: \(Int(viewModel.quality * 100))%").font(.subheadline)
                                Slider(value: $viewModel.quality, in: 0.1...1, step: 0.05)
                            }
                        }
                    }
                    .onChange(of: viewModel.format) { _ in viewModel.reset() }

                    Section {
                        Button {
                            Task { await viewModel.convert(data: data, report: report) }
                        } label: {
                            HStack {
                                if viewModel.isWorking { ProgressView() }
                                Text("Convert").frame(maxWidth: .infinity)
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(viewModel.isWorking)
                        if let message = viewModel.errorMessage {
                            Text(message).font(.footnote).foregroundColor(.red)
                        }
                    } footer: {
                        Text("Resizing happens inside ImageIO, straight from the encoded file. Converted copies carry no metadata.")
                    }

                    if let outcome = viewModel.outcome {
                        Section("Result") {
                            LabeledContent("Dimensions", value: "\(outcome.width) × \(outcome.height)")
                            LabeledContent("Size", value: "\(byteString(report.byteCount)) → \(byteString(outcome.byteCount))")
                            ProgressView(value: min(1, Double(outcome.byteCount) / Double(max(1, report.byteCount))))
                                .accessibilityLabel("Size relative to original")
                            ShareLink(item: outcome.fileURL) {
                                Label("Share \(outcome.format.title)", systemImage: "square.and.arrow.up")
                            }
                        }
                    }
                } else if !session.isLoading {
                    Section {
                        EmptyPrompt(symbol: "arrow.triangle.2.circlepath", text: "Choose a photo to shrink it and re-encode it as JPEG, HEIC or PNG.")
                    }
                }
            }
            .navigationTitle("Convert")
            .onChange(of: session.loadID) { _ in viewModel.reset() }
        }
    }
}
