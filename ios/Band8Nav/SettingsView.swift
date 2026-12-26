import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var nav: NavigationEngine
    @Environment(\.dismiss) private var dismiss
    @AppStorage(SettingsKey.thresholds) private var thresholdsRaw = AppSettings.defaultThresholds
    @AppStorage(SettingsKey.newStep) private var alertNewStep = true
    @AppStorage(SettingsKey.arrows) private var arrows = true
    @AppStorage(SettingsKey.eta) private var eta = false
    @AppStorage(SettingsKey.sound) private var sound = false
    @State private var testSent = false

    private var thresholds: Set<Int> {
        Set(thresholdsRaw.split(separator: ",").compactMap { Int($0) })
    }

    private func toggle(_ value: Int) {
        var set = thresholds
        if set.contains(value) { set.remove(value) } else { set.insert(value) }
        thresholdsRaw = set.sorted(by: >).map(String.init).joined(separator: ",")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(L("setup.body")).font(.callout)
                    Button {
                        Task {
                            _ = await nav.notifier.requestAuthorization()
                            nav.notifier.post(NavInfo(maneuver: .right, meters: 200, text: L("test.street"),
                                                      remainingMeters: 4600, eta: Date().addingTimeInterval(780),
                                                      stepKey: "test"))
                            testSent = true
                        }
                    } label: {
                        Label(L("setup.test"), systemImage: "applewatch.radiowaves.left.and.right")
                    }
                    if testSent {
                        Text(L("setup.testSent")).font(.footnote).foregroundStyle(.secondary)
                    }
                    NavigationLink(L("probe.title")) { ProbeView() }
                } header: {
                    Text(L("setup.title"))
                }

                Section {
                    ForEach(AppSettings.thresholdChoices, id: \.self) { value in
                        Button {
                            toggle(value)
                        } label: {
                            HStack {
                                Text(Fmt.distance(Double(value))).foregroundStyle(.primary)
                                Spacer()
                                if thresholds.contains(value) {
                                    Image(systemName: "checkmark").foregroundStyle(.orange)
                                }
                            }
                        }
                    }
                    Toggle(L("settings.newStep"), isOn: $alertNewStep)
                } header: {
                    Text(L("settings.thresholds"))
                } footer: {
                    Text(L("settings.thresholdsFooter"))
                }

                Section(L("settings.content")) {
                    Toggle(L("settings.arrows"), isOn: $arrows)
                    Toggle(L("settings.eta"), isOn: $eta)
                    Toggle(L("settings.sound"), isOn: $sound)
                }

                Section(L("about.title")) {
                    Text(L("about.body")).font(.footnote)
                    Link("github.com/WangDaoo/band8nav", destination: URL(string: "https://github.com/WangDaoo/band8nav")!)
                    Link("© OpenStreetMap contributors", destination: URL(string: "https://www.openstreetmap.org/copyright")!)
                }
            }
            .navigationTitle(L("settings.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("action.done")) { dismiss() }
                }
            }
        }
    }
}
