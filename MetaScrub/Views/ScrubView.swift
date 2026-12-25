import SwiftUI

struct ScrubView: View {
    @EnvironmentObject private var session: PhotoSession
    @StateObject private var viewModel = ScrubViewModel()

    var body: some View {
        NavigationStack {
            List {
                Section { PhotoHeader() }

                if let report = session.report, let data = session.data {
                    Section {
                        ForEach(MetadataKind.scrubbable) { kind in
                            let count = report.entries(of: kind).count
                            Toggle(isOn: Binding(get: { viewModel.binding(for: kind) },
                                                 set: { viewModel.set(kind, enabled: $0) })) {
                                Label {
                                    VStack(alignment: .leading) {
                                        Text(kind.title)
                                        Text(count == 0 ? "None found" : "\(count) fields")
                                            .font(.caption).foregroundColor(.secondary)
                                    }
                                } icon: { Image(systemName: kind.symbol) }
                            }
                            .disabled(count == 0)
                        }
                    } header: {
                        Text("Remove")
                    } footer: {
                        Text("Pixels and orientation are untouched. Embedded XMP packets are dropped too, since they duplicate EXIF and IPTC fields.")
                    }

                    Section {
                        Button {
                            Task { await viewModel.scrub(data: data, report: report) }
                        } label: {
                            HStack {
                                if viewModel.isWorking { ProgressView() }
                                Text("Scrub photo").frame(maxWidth: .infinity)
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(viewModel.isWorking || viewModel.selection.isEmpty || report.presentKinds.isEmpty)
                        if let message = viewModel.errorMessage {
                            Text(message).font(.footnote).foregroundColor(.red)
                        }
                    }

                    if let outcome = viewModel.outcome {
                        Section("Result") {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text("Before").font(.caption).foregroundColor(.secondary)
                                    RiskBadge(risk: outcome.before.risk)
                                }
                                Spacer()
                                Image(systemName: "arrow.right").foregroundColor(.secondary)
                                Spacer()
                                VStack(alignment: .trailing) {
                                    Text("After (re-read from file)").font(.caption).foregroundColor(.secondary)
                                    RiskBadge(risk: outcome.after.risk)
                                }
                            }
                            LabeledContent("Fields removed",
                                           value: "\(outcome.before.entries.count - outcome.after.entries.count)")
                            LabeledContent("Size", value: "\(byteString(outcome.before.byteCount)) → \(byteString(outcome.after.byteCount))")
                            if outcome.after.coordinate == nil && outcome.before.coordinate != nil {
                                Label("GPS location removed", systemImage: "checkmark.shield.fill").foregroundColor(.green)
                            }
                            ShareLink(item: outcome.fileURL) {
                                Label("Share scrubbed photo", systemImage: "square.and.arrow.up")
                            }
                        }
                    }
                } else if !session.isLoading {
                    Section {
                        EmptyPrompt(symbol: "eraser.line.dashed", text: "Choose a photo, then pick what to strip before you share it.")
                    }
                }
            }
            .navigationTitle("Scrub")
            .onChange(of: session.loadID) { _ in viewModel.reset() }
        }
    }
}
