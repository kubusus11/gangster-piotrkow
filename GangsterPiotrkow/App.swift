import SwiftUI

let gold = Color(red: 0.89, green: 0.71, blue: 0.38)
let charcoal = Color(red: 0.08, green: 0.08, blue: 0.10)

func pln(_ amount: Int) -> String {
    amount.formatted(.number.locale(Locale(identifier: "pl_PL"))) + " zł"
}

@main
struct GangsterPiotrkowApp: App {
    var body: some Scene {
        WindowGroup {
            MainMenu()
                .preferredColorScheme(.dark)
                .environment(\.locale, Locale(identifier: "pl_PL"))
                .tint(gold)
        }
    }
}

struct MainMenu: View {
    @State private var world: World?
    @State private var presentation: Screen?
    @State private var error: String?
    @AppStorage("streetMap") private var streetMap = true
    private let store = SaveStore()

    enum Screen: String, Identifiable {
        case newGame, load, settings
        var id: String { rawValue }
    }

    var body: some View {
        Group {
            if let initialWorld = world {
                GameScreen(world: initialWorld) { world = nil }
            } else {
                VStack(alignment: .leading, spacing: 22) {
                    Spacer()
                    Image(systemName: "building.2.crop.circle.fill")
                        .font(.system(size: 70, weight: .light)).foregroundStyle(gold)
                        .accessibilityHidden(true)
                    Text("GANGSTER\nPIOTRKÓW")
                        .font(.system(size: 48, weight: .black, design: .serif))
                        .minimumScaleFactor(0.5)
                        .accessibilityAddTraits(.isHeader)
                    Text("Strategia i zarządzanie w fikcyjnym świecie Piotrkowa Trybunalskiego.")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button { presentation = .newGame } label: {
                        Label("Nowa gra", systemImage: "plus").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    Button { presentation = .load } label: {
                        Label("Wczytaj grę", systemImage: "folder").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    Button { presentation = .settings } label: {
                        Label("Ustawienia", systemImage: "gearshape").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                .padding(28)
                .padding(.bottom, 20)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .background(charcoal.ignoresSafeArea())
            }
        }
        .sheet(item: $presentation) { page in
            NavigationStack {
                switch page {
                case .newGame:
                    NewGame { newWorld in
                        world = newWorld
                        do { try store.save(newWorld, in: .auto) }
                        catch { self.error = error.localizedDescription }
                        presentation = nil
                    }
                case .load:
                    List(SaveStore.Slot.allCases) { slot in
                        Button(slot.rawValue) {
                            do { world = try store.load(slot); presentation = nil }
                            catch { self.error = error.localizedDescription; presentation = nil }
                        }
                        .disabled(!store.exists(slot))
                    }
                    .navigationTitle("Wczytaj grę")
                case .settings:
                    Form {
                        Toggle("Mapa ulic online", isOn: $streetMap)
                        Text("Mapa strategiczna i symulacja działają offline.")
                            .foregroundStyle(.secondary)
                    }
                    .navigationTitle("Ustawienia")
                }
            }
        }
        .alert("Zapis gry", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK", role: .cancel) { error = nil }
        } message: { Text(error ?? "") }
    }
}

struct NewGame: View {
    @State private var name = ""
    @State private var founder = ""
    @State private var motto = ""
    @State private var rivals = 8
    @State private var headquarters = 0
    @State private var level = StartLevel.beginner
    @State private var options = WorldOptions()
    var start: (World) -> Void

    var body: some View {
        Form {
            Section("Organizacja") {
                TextField("Nazwa organizacji", text: $name)
                TextField("Motto (opcjonalnie)", text: $motto)
                TextField("Imię i nazwisko założyciela", text: $founder)
                Picker("Siedziba", selection: $headquarters) {
                    ForEach(Sector.piotrkow) { Text($0.name).tag($0.id) }
                }
                Picker("Poziom początkowy", selection: $level) {
                    ForEach(StartLevel.allCases) { Text($0.rawValue).tag($0) }
                }
            }
            Section("Świat") {
                Stepper("Organizacje NPC: \(rivals)", value: $rivals, in: 4...20)
                Stepper("Trudność: \(options.difficulty)", value: $options.difficulty, in: 1...4)
                Stepper("Aktywność NPC: \(options.rivalActivity)", value: $options.rivalActivity, in: 1...4)
                Stepper("Rozwój gospodarki: \(options.growth)", value: $options.growth, in: 1...4)
                Stepper("Wydarzenia: \(options.events)", value: $options.events, in: 1...4)
                Stepper("Losowość: \(options.variability)", value: $options.variability, in: 1...4)
            }
            Section {
                Button("Rozpocznij grę") {
                    start(World.create(name: cleanedName, founder: cleanedFounder, motto: String(motto.prefix(100)),
                                       rivals: rivals, level: level, headquarters: headquarters, options: options,
                                       seed: .random(in: UInt64.min...UInt64.max)))
                }
                .disabled(cleanedName.isEmpty || cleanedFounder.isEmpty)
            }
        }
        .navigationTitle("Nowa gra")
    }

    private var cleanedName: String { String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(48)) }
    private var cleanedFounder: String { String(founder.trimmingCharacters(in: .whitespacesAndNewlines).prefix(48)) }
}
