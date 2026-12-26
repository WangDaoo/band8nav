import SwiftUI

/// Sends character samples to the band one at a time, to find out which ones its font can draw.
/// Each notification is titled T1, T2… so a photo of the band shows which sample it is.
struct ProbeView: View {
    @EnvironmentObject private var nav: NavigationEngine
    @State private var lastSent: String?

    var body: some View {
        List {
            Section {
                Text(L("probe.body")).font(.callout)
            }
            ForEach(Array(ProbeSample.all.enumerated()), id: \.element.id) { index, sample in
                Section {
                    Text(verbatim: sample.body)
                        .font(.system(.footnote, design: .monospaced))
                    Button {
                        Task {
                            _ = await nav.notifier.requestAuthorization()
                            nav.notifier.post(title: "T\(index + 1)", body: sample.body)
                            lastSent = sample.id
                        }
                    } label: {
                        HStack {
                            Text(L("probe.send", "T\(index + 1)"))
                            Spacer()
                            if lastSent == sample.id {
                                Image(systemName: "checkmark").foregroundStyle(.orange)
                            }
                        }
                    }
                } header: {
                    Text(verbatim: "T\(index + 1) · " + L("probe.\(sample.id)"))
                }
            }
        }
        .navigationTitle(L("probe.title"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
