import CoreLocation
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var nav: NavigationEngine
    @StateObject private var search = SearchModel()
    @State private var showSettings = false
    @State private var follow = false
    @FocusState private var searchFocused: Bool

    var body: some View {
        ZStack(alignment: .top) {
            MapView(route: nav.route, routeVersion: nav.routeVersion, destination: nav.destination,
                    follow: $follow) { coordinate in
                searchFocused = false
                search.clear()
                nav.setDestination(coordinate, name: L("map.pickedPoint"))
            }
            .ignoresSafeArea()

            VStack(spacing: 8) {
                if nav.phase != .navigating { searchBar }
                if !search.results.isEmpty { resultList }
                Spacer()
                bottomPanel
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 8)
        }
        .sheet(isPresented: $showSettings) { SettingsView().environmentObject(nav) }
        .onAppear { nav.requestLocation() }
        .onChange(of: nav.phase) { phase in follow = phase == .navigating }
    }

    // MARK: - Search

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField(L("search.placeholder"), text: $search.query)
                .focused($searchFocused)
                .submitLabel(.search)
                .onSubmit { Task { await search.search(near: nav.location) } }
            if search.isSearching {
                ProgressView()
            } else if !search.query.isEmpty {
                Button { search.clear() } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }
            }
            Button { showSettings = true } label: {
                Image(systemName: "gearshape.fill")
            }
            .accessibilityLabel(L("settings.title"))
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
    }

    private var resultList: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(search.results) { place in
                    Button {
                        searchFocused = false
                        search.clear()
                        nav.setDestination(place.coordinate, name: place.name)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(place.name).font(.body).foregroundStyle(.primary)
                            if !place.address.isEmpty {
                                Text(place.address).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 10)
                        .padding(.horizontal, 12)
                    }
                    Divider()
                }
            }
        }
        .frame(maxHeight: 320)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - Bottom panel

    @ViewBuilder
    private var bottomPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = nav.errorMessage {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote).foregroundStyle(.red)
            }
            switch nav.phase {
            case .idle:
                idlePanel
            case .preview:
                previewPanel
            case .navigating:
                navigatingPanel
            case .arrived:
                arrivedPanel
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
    }

    @ViewBuilder
    private var idlePanel: some View {
        if nav.authorization == .denied || nav.authorization == .restricted {
            Text(L("location.denied")).font(.callout)
            Button(L("location.openSettings")) {
                if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
            }
        } else if nav.isLoading {
            ProgressView(L("route.loading"))
        } else {
            Text(L("hint.pick")).font(.callout).foregroundStyle(.secondary)
        }
    }

    private var vehiclePicker: some View {
        Picker(L("vehicle.title"), selection: Binding(
            get: { nav.vehicle },
            set: { nav.vehicle = $0; Task { await nav.planRoute() } }
        )) {
            ForEach(Vehicle.allCases) { v in
                Label(v.label, systemImage: v.symbol).tag(v)
            }
        }
        .pickerStyle(.segmented)
    }

    private var previewPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(nav.destinationName).font(.headline).lineLimit(1)
            vehiclePicker
            HStack {
                if nav.isLoading {
                    ProgressView()
                } else if let route = nav.route {
                    Text("\(Fmt.duration(route.duration)) · \(Fmt.distance(route.length))")
                        .font(.title3.weight(.semibold))
                }
                Spacer()
                Button(L("action.cancel"), role: .cancel) { nav.clear() }
                Button {
                    nav.start()
                } label: {
                    Label(L("action.start"), systemImage: "location.north.line.fill")
                }
                .buttonStyle(.borderedProminent)
                .disabled(nav.route == nil || nav.isLoading)
            }
        }
    }

    private var navigatingPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let info = nav.current {
                HStack(alignment: .center, spacing: 14) {
                    Text(info.maneuver.arrow.isEmpty ? "↑" : info.maneuver.arrow)
                        .font(.system(size: 46, weight: .bold))
                        .frame(minWidth: 56)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(info.meters.map(Fmt.distance) ?? "").font(.title.weight(.bold))
                        Text(info.maneuver.label).font(.subheadline.weight(.semibold)).foregroundStyle(.orange)
                        Text(info.text).font(.callout).lineLimit(2)
                    }
                }
            } else {
                ProgressView(L("nav.waitingGps"))
            }
            Text(L("nav.remaining", Fmt.distance(nav.remainingMeters), Fmt.duration(nav.remainingSeconds),
                   Fmt.clock(Date().addingTimeInterval(nav.remainingSeconds))))
                .font(.footnote).foregroundStyle(.secondary)
            HStack {
                Button {
                    nav.toggleSimulation()
                } label: {
                    Label(nav.isSimulating ? L("action.simStop") : L("action.sim"),
                          systemImage: nav.isSimulating ? "pause.fill" : "play.fill")
                }
                .buttonStyle(.bordered)
                Button { follow = true } label: { Image(systemName: "location.fill") }
                    .buttonStyle(.bordered)
                Spacer()
                Button(role: .destructive) { nav.stop() } label: {
                    Label(L("action.stop"), systemImage: "xmark")
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
            }
        }
    }

    private var arrivedPanel: some View {
        HStack {
            Label(L("m.finish"), systemImage: "flag.checkered").font(.headline)
            Spacer()
            Button(L("action.done")) { nav.clear() }.buttonStyle(.borderedProminent)
        }
    }
}
