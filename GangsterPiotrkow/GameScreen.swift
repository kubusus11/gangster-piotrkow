import Charts
import SwiftUI

struct GameScreen: View {
    @State var world: World
    let exit: () -> Void
    @State private var message: String?
    @State private var showSlots = false
    @State private var showReport = false
    private let store = SaveStore()

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(world.player.name).font(.headline).lineLimit(1)
                    Text("Dzień \(world.day) • Akcje \(world.actions)/5")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Text(pln(world.player.cash)).font(.subheadline.monospacedDigit()).foregroundStyle(gold)
                Menu {
                    Button("Zapisz grę", systemImage: "square.and.arrow.down") { showSlots = true }
                    if !world.history.isEmpty {
                        Button("Raport dnia", systemImage: "list.clipboard") { showReport = true }
                    }
                    Button("Menu główne", systemImage: "house", action: exit)
                } label: { Image(systemName: "ellipsis.circle").font(.title2) }
                .accessibilityLabel("Menu gry")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(charcoal)

            TabView {
                CityScreen(world: $world, transact: transact)
                    .tabItem { Label("Mapa", systemImage: "map") }
                NavigationStack { StaffScreen(world: world, transact: transact) }
                    .tabItem { Label("Gang", systemImage: "person.3") }
                NavigationStack { FinanceScreen(world: $world, transact: transact) }
                    .tabItem { Label("Finanse", systemImage: "banknote") }
                NavigationStack { diplomacy }
                    .tabItem { Label("Relacje", systemImage: "person.2") }
                NavigationStack { statistics }
                    .tabItem { Label("Statystyki", systemImage: "chart.bar") }
            }

            Button {
                world.nextDay()
                persist(.auto)
                showReport = true
            } label: {
                Label("Zakończ dzień", systemImage: "arrow.right")
                    .font(.subheadline.bold()).frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
            .background(charcoal)
        }
        .confirmationDialog("Zapisz grę w slocie", isPresented: $showSlots, titleVisibility: .visible) {
            ForEach(SaveStore.Slot.allCases.filter { $0 != .auto }) { slot in
                Button(store.exists(slot) ? "Nadpisz \(slot.rawValue)" : slot.rawValue) { persist(slot) }
            }
        }
        .sheet(isPresented: $showReport) {
            if let entry = world.history.last {
                NavigationStack { ReportScreen(entry: entry) }
            }
        }
        .alert("Informacja", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK", role: .cancel) { message = nil }
        } message: { Text(message ?? "") }
    }

    private func transact(_ action: (inout World) -> String?) {
        if let error = action(&world) {
            message = error
        } else {
            persist(.auto)
        }
    }

    private func persist(_ slot: SaveStore.Slot) {
        do { try store.save(world, in: slot) }
        catch { message = error.localizedDescription }
    }

    private var diplomacy: some View {
        List(world.relations) { relation in
            Section {
                LabeledContent("Relacje", value: relation.score.formatted(.number.sign(strategy: .always())))
                if relation.pact { Label("Sojusz", systemImage: "checkmark.shield") }
                Button("Rozmowy • 1 000 zł") { transact { $0.diplomacy(relation.id, pact: false) } }
                    .disabled(relation.score >= 100)
                if !relation.pact && relation.score >= 25 {
                    Button("Zawrzyj sojusz") { transact { $0.diplomacy(relation.id, pact: true) } }
                }
            } header: { Text(world.organizations[relation.id].name) }
        }
        .navigationTitle("Relacje")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var statistics: some View {
        List {
            Section("Skarbiec • ostatnie 90 dni") {
                if world.history.isEmpty {
                    Text("Zakończ dzień, aby zobaczyć dane.").foregroundStyle(.secondary)
                } else {
                    Chart(world.history) { entry in
                        LineMark(x: .value("Dzień", entry.id), y: .value("Skarbiec", entry.balance))
                        PointMark(x: .value("Dzień", entry.id), y: .value("Skarbiec", entry.balance))
                            .symbolSize(12)
                    }
                    .chartYScale(domain: .automatic(includesZero: false))
                    .foregroundStyle(gold)
                    .frame(height: 150)
                    .accessibilityLabel("Historia skarbca")
                }
            }
            Section("Ranking majątku") {
                ForEach(world.organizations.sorted { $0.cash != $1.cash ? $0.cash > $1.cash : $0.id < $1.id }) { organization in
                    LabeledContent(organization.name, value: pln(organization.cash))
                    .foregroundStyle(organization.id == 0 ? gold : .primary)
                }
            }
            Section("Raporty dzienne") {
                ForEach(world.history.reversed()) { entry in
                    NavigationLink("Dzień \(entry.id)") { ReportScreen(entry: entry) }
                }
            }
        }
        .navigationTitle("Statystyki")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct CityScreen: View {
    @Binding var world: World
    let transact: ((inout World) -> String?) -> Void
    @AppStorage("streetMap") private var streetMap = true
    @State private var layer = CityLayer.territory
    @State private var path: [Int] = []

    var body: some View {
        NavigationStack(path: $path) {
            mapContent
                .navigationTitle("Piotrków Trybunalski")
                .navigationBarTitleDisplayMode(.inline)
                .navigationDestination(for: Int.self) { id in
                    if let sector = world.sectors.first(where: { $0.id == id }) {
                        sectorDetails(sector)
                    }
                }
        }
    }

    private var mapContent: some View {
        VStack(spacing: 0) {
            HStack {
                Picker("Warstwa", selection: $layer) {
                    ForEach(CityLayer.allCases) { Text($0.rawValue).tag($0) }
                }
                Spacer()
                Button {
                    streetMap.toggle()
                } label: {
                    Label(streetMap ? "Mapa offline" : "Mapa ulic", systemImage: streetMap ? "square.grid.2x2" : "globe.europe.africa")
                        .font(.subheadline)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            if streetMap {
                StreetMap(world: world, layer: layer, onSelect: select)
                    .frame(minHeight: 165)
                Link("© OpenStreetMap · OpenFreeMap", destination: URL(string: "https://www.openstreetmap.org/copyright")!)
                    .font(.caption2)
                    .padding(4)
            } else {
                StrategicMap(world: world, layer: layer, onSelect: select)
                    .frame(minHeight: 165)
            }
            List(world.sectors) { sector in
                Button {
                    select(sector.id)
                } label: {
                    HStack {
                        Circle().fill(layer.color(sector, world: world)).frame(width: 8, height: 8)
                        VStack(alignment: .leading) {
                            Text(sector.name).foregroundStyle(.primary)
                            if layer != .streets {
                                Text(layer.detail(sector, world: world)).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .listStyle(.plain)
            .frame(minHeight: 110, maxHeight: 220)
        }
    }

    private func select(_ id: Int) { path.append(id) }

    private func sectorDetails(_ sector: Sector) -> some View {
        List {
            Section("Sektor") {
                LabeledContent("Mieszkańcy (symulacja)", value: sector.population.formatted())
                LabeledContent("Zamożność", value: "\(sector.wealth)%")
                LabeledContent("Popyt", value: "\(sector.demand)")
                LabeledContent("Bezpieczeństwo", value: "\(sector.safety)%")
                LabeledContent("Promień sektora", value: "\(sector.radius) m")
                LabeledContent("Twoje wpływy", value: "\(world.player.influence[sector.id, default: 0])%")
                Button("Kampania lokalna • 2 500 zł") { transact { $0.promote(in: sector.id) } }
                NavigationLink("Edytuj sektor") { SectorEditor(draft: sector, transact: transact) }
            }
            Section("Fikcyjne nieruchomości") {
                ForEach(world.properties.filter { $0.sector == sector.id }) { property in
                    NavigationLink {
                        PropertyScreen(id: property.id, world: $world, transact: transact)
                    } label: {
                        LabeledContent(property.name, value: property.business?.rawValue ?? (property.owner == nil ? "Na sprzedaż" : "Własny lokal"))
                    }
                }
            }
        }
        .navigationTitle(sector.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct SectorEditor: View {
    @State var draft: Sector
    let transact: ((inout World) -> String?) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            TextField("Nazwa", text: $draft.name)
            TextField("Szerokość geograficzna", value: $draft.latitude, format: .number.precision(.fractionLength(4)))
                .keyboardType(.decimalPad)
            TextField("Długość geograficzna", value: $draft.longitude, format: .number.precision(.fractionLength(4)))
                .keyboardType(.decimalPad)
            Stepper("Promień: \(draft.radius) m", value: $draft.radius, in: 100...900, step: 10)
            Stepper("Mieszkańcy: \(draft.population)", value: $draft.population, in: 0...100_000, step: 50)
            Stepper("Zamożność: \(draft.wealth)", value: $draft.wealth, in: 0...100)
            Stepper("Bezpieczeństwo: \(draft.safety)", value: $draft.safety, in: 0...100)
            Stepper("Popyt: \(draft.demand)", value: $draft.demand, in: 50...150)
            Button("Zapisz sektor") {
                var succeeded = false
                transact { world in
                    let result = world.editSector(draft)
                    succeeded = result == nil
                    return result
                }
                if succeeded { dismiss() }
            }
        }
        .navigationTitle("Edytor sektora")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct PropertyScreen: View {
    let id: Int
    @Binding var world: World
    let transact: ((inout World) -> String?) -> Void
    @State private var business = Business.cafe

    var body: some View {
        if let property = world.properties.first(where: { $0.id == id }) {
            Form {
                LabeledContent("Wartość", value: pln(property.price))
                LabeledContent("Stan", value: "\(property.condition)%")
                LabeledContent("Utrzymanie dziennie", value: pln(property.maintenance))
                if let owner = property.owner {
                    LabeledContent("Właściciel", value: world.organizations[owner].name)
                }
                if let business = property.business {
                    LabeledContent("Firma", value: business.rawValue)
                    LabeledContent("Poziom", value: "\(property.level)/5")
                }
                if property.owner == nil {
                    Button("Kup • \(pln(property.price))") { transact { $0.buy(id) } }
                } else if property.owner == 0 {
                    if property.business == nil {
                        Picker("Rodzaj firmy", selection: $business) {
                            ForEach(Business.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                        }
                        Button("Otwórz firmę • 6 000 zł") { transact { $0.open(id, business: business) } }
                    } else if property.level < 5 {
                        Button("Rozbuduj • \(pln(property.upgradePrice))") { transact { $0.upgrade(id) } }
                    }
                    if property.condition < 100 {
                        Button("Remont • 3 000 zł") { transact { $0.renovate(id) } }
                    }
                }
            }
            .navigationTitle(property.name)
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct StaffScreen: View {
    let world: World
    let transact: ((inout World) -> String?) -> Void
    @State private var recruit = ""

    var body: some View {
        List {
            Section(world.player.name) {
                if !world.player.motto.isEmpty { Text(world.player.motto).italic() }
                LabeledContent("Reputacja", value: "\(world.player.reputation)%")
                LabeledContent("Siedziba", value: world.sectors.first(where: { $0.id == world.headquarters })?.name ?? "")
                LabeledContent("Założono", value: "Dzień 1")
            }
            Section("Hierarchia") {
                ForEach(world.player.members.sorted { $0.rank.salary > $1.rank.salary }) { member in
                    NavigationLink {
                        MemberScreen(member: member, transact: transact)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(member.name)
                            Text("\(member.rank.rawValue) • \(member.assignment)")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            Section("Rekrutacja") {
                TextField("Imię i nazwisko", text: $recruit)
                Button("Zatrudnij • 2 000 zł") {
                    transact { world in
                        let result = world.recruit(String(recruit.prefix(48)))
                        if result == nil { recruit = "" }
                        return result
                    }
                }
            }
        }
        .navigationTitle("Organizacja")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct MemberScreen: View {
    let member: Member
    let transact: ((inout World) -> String?) -> Void
    @State private var rank: Rank
    @State private var assignment: String
    @Environment(\.dismiss) private var dismiss

    init(member: Member, transact: @escaping ((inout World) -> String?) -> Void) {
        self.member = member
        self.transact = transact
        _rank = State(initialValue: member.rank)
        _assignment = State(initialValue: member.assignment)
    }

    var body: some View {
        Form {
            LabeledContent("Umiejętności", value: "\(member.skill)%")
            LabeledContent("Lojalność", value: "\(member.loyalty)%")
            if member.id != 0 {
                Picker("Stanowisko", selection: $rank) {
                    ForEach(Rank.allCases.filter { $0 != .chief }) { Text($0.rawValue).tag($0) }
                }
                Picker("Zadanie", selection: $assignment) {
                    ForEach(["Administracja", "Operacje"], id: \.self) { Text($0).tag($0) }
                }
                LabeledContent("Stawka dzienna", value: pln(rank.salary))
                Button("Zastosuj") {
                    var succeeded = false
                    transact { world in
                        let result = world.assign(member.id, rank: rank, assignment: assignment)
                        succeeded = result == nil
                        return result
                    }
                    if succeeded { dismiss() }
                }
                .disabled(rank == member.rank && assignment == member.assignment)
            }
        }
        .navigationTitle(member.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct FinanceScreen: View {
    @Binding var world: World
    let transact: ((inout World) -> String?) -> Void

    var body: some View {
        List {
            Section("Finanse organizacji") {
                LabeledContent("Skarbiec", value: pln(world.player.cash))
                if let entry = world.history.last {
                    LabeledContent("Ostatni przychód", value: pln(entry.income))
                    LabeledContent("Ostatnie wydatki", value: pln(entry.expenses))
                    LabeledContent("Wynik operacyjny netto", value: pln(entry.income - entry.expenses))
                }
            }
            Section("Nieruchomości") {
                ForEach(world.holdings) { property in
                    NavigationLink {
                        PropertyScreen(id: property.id, world: $world, transact: transact)
                    } label: {
                        LabeledContent(property.name, value: property.business?.rawValue ?? "Wolny lokal")
                    }
                }
            }
        }
        .navigationTitle("Finanse")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ReportScreen: View {
    let entry: Ledger

    var body: some View {
        List {
            LabeledContent("Przychód", value: pln(entry.income))
            LabeledContent("Wydatki", value: pln(entry.expenses))
            LabeledContent("Skarbiec", value: pln(entry.balance))
            Section("Dziennik") {
                ForEach(Array(entry.report.enumerated()), id: \.offset) { item in Text(item.element) }
            }
        }
        .navigationTitle("Raport • dzień \(entry.id)")
        .navigationBarTitleDisplayMode(.inline)
    }
}
