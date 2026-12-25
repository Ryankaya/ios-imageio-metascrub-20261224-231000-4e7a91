import SwiftUI

struct InspectView: View {
    @EnvironmentObject private var session: PhotoSession

    var body: some View {
        NavigationStack {
            List {
                Section { PhotoHeader() }

                if let report = session.report {
                    Section("Privacy exposure") {
                        HStack {
                            Text("Overall")
                            Spacer()
                            RiskBadge(risk: report.risk)
                        }
                        LabeledContent("Format", value: report.typeIdentifier ?? "Unknown")
                        LabeledContent("Dimensions", value: "\(report.pixelWidth) × \(report.pixelHeight)")
                        LabeledContent("File size", value: byteString(report.byteCount))
                        if let coordinate = report.coordinate {
                            VStack(alignment: .leading, spacing: 4) {
                                Label(coordinate.formatted, systemImage: "mappin.and.ellipse")
                                if let url = coordinate.mapsURL {
                                    Link("Open in Maps", destination: url).font(.footnote)
                                }
                            }
                            .foregroundColor(.red)
                        }
                    }

                    ForEach(MetadataKind.allCases) { kind in
                        let items = report.entries(of: kind)
                        if !items.isEmpty {
                            Section {
                                DisclosureGroup {
                                    ForEach(items) { entry in
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(entry.key).font(.caption).foregroundColor(.secondary)
                                            Text(entry.value).font(.callout).textSelection(.enabled)
                                        }
                                    }
                                } label: {
                                    Label("\(kind.title) · \(items.count)", systemImage: kind.symbol)
                                        .foregroundColor(kind.risk == .none ? .primary : kind.risk.color)
                                }
                            } footer: {
                                Text(kind.detail)
                            }
                        }
                    }
                } else if !session.isLoading {
                    Section {
                        EmptyPrompt(symbol: "magnifyingglass",
                                    text: "Pick a photo to see everything it quietly reveals about where, when and how it was taken.")
                    }
                }
            }
            .navigationTitle("Inspect")
        }
    }
}
