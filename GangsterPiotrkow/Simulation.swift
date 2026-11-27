import Foundation

enum Rank: String, CaseIterable, Codable, Identifiable {
    case associate = "Współpracownik", specialist = "Specjalista"
    case manager = "Kierownik", deputy = "Zastępca", chief = "Szef"
    var id: String { rawValue }
    var salary: Int { 80 + 45 * (Self.allCases.firstIndex(of: self) ?? 0) }
}

struct Member: Codable, Identifiable {
    var id: Int
    var name: String
    var rank: Rank
    var skill: Int
    var loyalty: Int = 70
    var assignment: String = "Administracja"
}

struct Organization: Codable, Identifiable {
    var id: Int
    var name: String
    var cash: Int
    var reputation = 50
    var motto = ""
    var members: [Member]
    var influence: [Int: Int] = [:]
}

enum Business: String, Codable, CaseIterable {
    case cafe = "Kawiarnia", studio = "Studio", logistics = "Logistyka", retail = "Sklep"
    var income: Int {
        switch self {
        case .cafe: 860
        case .studio: 950
        case .logistics: 1_170
        case .retail: 1_020
        }
    }
}

struct Property: Codable, Identifiable {
    var id: Int
    var sector: Int
    var name: String
    var price: Int
    var owner: Int?
    var business: Business?
    var level = 1
    var condition = 100
    var upgradePrice: Int { level * 8_000 }
    var maintenance: Int { level * 160 }
}

struct Sector: Codable, Identifiable, Equatable {
    var id: Int
    var name: String
    var latitude: Double
    var longitude: Double
    var radius: Int
    var population: Int
    var wealth: Int
    var safety: Int
    var demand: Int

    static let piotrkow = [
        Sector(id: 0, name: "Stare Miasto", latitude: 51.4088, longitude: 19.6979, radius: 340, population: 1700, wealth: 65, safety: 77, demand: 112),
        Sector(id: 1, name: "Śródmieście", latitude: 51.4118, longitude: 19.6855, radius: 450, population: 2600, wealth: 58, safety: 69, demand: 105),
        Sector(id: 2, name: "Okolice Focus Mall", latitude: 51.4128, longitude: 19.6755, radius: 390, population: 2200, wealth: 71, safety: 81, demand: 115),
        Sector(id: 3, name: "Okolice dworca", latitude: 51.4092, longitude: 19.6819, radius: 330, population: 1900, wealth: 51, safety: 63, demand: 102),
        Sector(id: 4, name: "Bugaj", latitude: 51.4059, longitude: 19.7205, radius: 510, population: 1500, wealth: 56, safety: 75, demand: 89),
        Sector(id: 5, name: "Okolice Parku Belzackiego", latitude: 51.4029, longitude: 19.6572, radius: 530, population: 2100, wealth: 68, safety: 80, demand: 95),
        Sector(id: 6, name: "Okolice Parku Poniatowskiego", latitude: 51.4013, longitude: 19.6870, radius: 440, population: 1950, wealth: 62, safety: 78, demand: 98)
    ]
}

struct Relation: Codable, Identifiable {
    var id: Int
    var score = 0
    var pact = false
}

enum StartLevel: String, CaseIterable, Identifiable {
    case beginner = "Początkujący", local = "Lokalny", established = "Ugruntowany", powerful = "Potężny"
    var id: String { rawValue }
    var index: Int { Self.allCases.firstIndex(of: self) ?? 0 }
}

struct WorldOptions: Codable, Equatable {
    var rivalActivity = 2
    var difficulty = 2
    var growth = 2
    var events = 2
    var variability = 2
}

struct Ledger: Codable, Identifiable {
    var id: Int
    var income: Int
    var expenses: Int
    var balance: Int
    var report: [String]
}

struct World: Codable {
    var day = 1
    var actions = 5
    var seed: UInt64
    var options: WorldOptions
    var organizations: [Organization]
    var sectors = Sector.piotrkow
    var properties: [Property]
    var relations: [Relation]
    var history: [Ledger] = []
    var nextMemberID = 1000
    var headquarters: Int

    var player: Organization { organizations[0] }
    var holdings: [Property] { properties.filter { $0.owner == 0 } }

    static func create(name: String, founder: String, motto: String, rivals: Int, level: StartLevel,
                       headquarters: Int, options: WorldOptions, seed: UInt64) -> World {
        let names = ["Atrium", "Konstelacja", "Merkury", "Północ", "Orion", "Horyzont", "Przesmyk",
                     "Bursztyn", "Kompas", "Filar", "Kamerton", "Latarnia", "Rewir", "Rytm",
                     "Szafir", "Tandem", "Wektor", "Witraż", "Zodiak", "Zwrotnik"]
        let rivalCount = min(20, max(4, rivals))
        let people = (1...(2 + level.index * 2)).map {
            Member(id: $0, name: "Współpracownik \($0)", rank: .associate, skill: 40 + $0 * 3)
        }
        let player = Organization(id: 0, name: name, cash: 55_000 + level.index * 55_000,
                                  motto: motto,
                                  members: [Member(id: 0, name: founder, rank: .chief, skill: 65)] + people,
                                  influence: [headquarters: 12])
        let opponents = (1...rivalCount).map { id in
            Organization(id: id, name: names[id - 1], cash: 31_000 + options.difficulty * 9_000 + id * 650,
                         members: [Member(id: id * 20, name: "Zarząd", rank: .manager, skill: 50)],
                         influence: [(id - 1) % Sector.piotrkow.count: 8])
        }
        let buildings = ["Lokal narożny", "Pracownia", "Pasaż", "Magazyn", "Pawilon", "Oficyna", "Galeria"]
        var properties = Sector.piotrkow.flatMap { sector in
            buildings.enumerated().map { offset, building in
                Property(id: sector.id * buildings.count + offset, sector: sector.id, name: building,
                         price: 18_000 + sector.wealth * 140 + offset * 2_400)
            }
        }
        for offset in 0...level.index {
            let index = headquarters * buildings.count + offset
            properties[index].owner = 0
            properties[index].business = Business.allCases[offset]
        }
        for id in 1...rivalCount {
            let sector = (id - 1) % Sector.piotrkow.count
            let offset = buildings.count - 1 - (id - 1) / Sector.piotrkow.count
            let index = sector * buildings.count + offset
            properties[index].owner = id
            properties[index].business = Business.allCases[id % Business.allCases.count]
        }
        return World(seed: seed, options: options, organizations: [player] + opponents,
                     properties: properties, relations: (1...rivalCount).map { Relation(id: $0) },
                     headquarters: headquarters)
    }

    mutating func random(_ upper: Int) -> Int {
        seed = seed &* 6364136223846793005 &+ 1
        return Int((seed >> 32) % UInt64(upper))
    }

    mutating func buy(_ id: Int) -> String? {
        guard let index = properties.firstIndex(where: { $0.id == id && $0.owner == nil }) else {
            return "Ta nieruchomość ma już właściciela."
        }
        guard spend(properties[index].price) else { return fundsMessage }
        properties[index].owner = 0
        return nil
    }

    mutating func open(_ id: Int, business: Business) -> String? {
        guard let index = properties.firstIndex(where: { $0.id == id && $0.owner == 0 && $0.business == nil }) else {
            return "Działalność można otworzyć w pustym własnym lokalu."
        }
        guard spend(6_000) else { return fundsMessage }
        properties[index].business = business
        return nil
    }

    mutating func upgrade(_ id: Int) -> String? {
        guard let index = properties.firstIndex(where: { $0.id == id && $0.owner == 0 && $0.business != nil }),
              properties[index].level < 5 else { return "Rozbudowa jest niedostępna." }
        guard spend(properties[index].upgradePrice) else { return fundsMessage }
        properties[index].level += 1
        return nil
    }

    mutating func renovate(_ id: Int) -> String? {
        guard let index = properties.firstIndex(where: { $0.id == id && $0.owner == 0 && $0.condition < 100 }) else {
            return "Lokal jest w pełni sprawny."
        }
        guard spend(3_000) else { return fundsMessage }
        properties[index].condition = 100
        return nil
    }

    mutating func recruit(_ name: String) -> String? {
        let cleaned = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return "Wpisz nazwę postaci." }
        guard spend(2_000) else { return fundsMessage }
        let skill = 35 + random(31)
        organizations[0].members.append(Member(id: nextMemberID, name: cleaned, rank: .associate, skill: skill))
        nextMemberID += 1
        return nil
    }

    mutating func assign(_ id: Int, rank: Rank, assignment: String) -> String? {
        guard id != 0, rank != .chief, let index = organizations[0].members.firstIndex(where: { $0.id == id }) else {
            return "Stanowisko założyciela jest stałe."
        }
        if rank == .deputy && organizations[0].members.contains(where: { $0.id != id && $0.rank == .deputy }) {
            return "Najpierw zwolnij stanowisko zastępcy."
        }
        guard spend(0) else { return fundsMessage }
        organizations[0].members[index].rank = rank
        organizations[0].members[index].assignment = assignment
        return nil
    }

    mutating func diplomacy(_ id: Int, pact: Bool) -> String? {
        guard let index = relations.firstIndex(where: { $0.id == id }) else { return "Brak organizacji." }
        if pact && (relations[index].score < 25 || relations[index].pact) {
            return "Sojusz wymaga relacji na poziomie co najmniej +25."
        }
        guard spend(pact ? 0 : 1_000) else { return fundsMessage }
        relations[index].score = min(100, relations[index].score + 12)
        if pact { relations[index].pact = true }
        return nil
    }

    mutating func promote(in sectorID: Int) -> String? {
        guard sectors.contains(where: { $0.id == sectorID }) else { return "Brak sektora." }
        guard spend(2_500) else { return fundsMessage }
        changeInfluence(organization: 0, sector: sectorID, amount: 8)
        organizations[0].reputation = min(100, player.reputation + 1)
        return nil
    }

    mutating func editSector(_ sector: Sector) -> String? {
        guard let index = sectors.firstIndex(where: { $0.id == sector.id }),
              !sector.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              (51.36...51.46).contains(sector.latitude), (19.60...19.78).contains(sector.longitude),
              (100...900).contains(sector.radius), (0...100_000).contains(sector.population),
              (0...100).contains(sector.wealth), (0...100).contains(sector.safety),
              (50...150).contains(sector.demand) else { return "Sprawdź nazwę, położenie i parametry sektora." }
        sectors[index] = sector
        return nil
    }

    private mutating func spend(_ amount: Int) -> Bool {
        guard actions > 0, amount == 0 || player.cash >= amount else { return false }
        organizations[0].cash -= amount
        actions -= 1
        return true
    }

    private var fundsMessage: String {
        actions == 0 ? "Brak punktów akcji. Zakończ dzień." : "Brak środków."
    }

    mutating func nextDay() {
        var report: [String] = []
        let variability = options.variability
        for index in sectors.indices {
            let variation = random(variability * 2 + 1) - variability
            sectors[index].demand = min(150, max(50, sectors[index].demand + options.growth - 2 + variation))
        }
        if random(12) < options.events {
            let index = random(sectors.count)
            let positive = random(2) == 0
            sectors[index].demand = min(150, max(50, sectors[index].demand + (positive ? 12 : -12)))
            report.append(positive ? "Wydarzenie miejskie podbija popyt: \(sectors[index].name)."
                                  : "Utrudnienia drogowe obniżają popyt: \(sectors[index].name).")
        }

        let market = Dictionary(uniqueKeysWithValues: sectors.map { ($0.id, $0) })
        var income = Array(repeating: 0, count: organizations.count)
        var expenses = income
        for organization in organizations {
            expenses[organization.id] = organization.members.reduce(0) { $0 + $1.rank.salary }
        }
        for index in properties.indices {
            let property = properties[index]
            guard let owner = property.owner, let sector = market[property.sector] else { continue }
            expenses[owner] += property.maintenance
            guard let business = property.business else { continue }
            let staff = organizations[owner].members.filter { $0.assignment == "Operacje" }
            let bonus = min(35, staff.reduce(0) { $0 + $1.skill / 12 })
            let sales = business.income * property.level * sector.demand / 100
            income[owner] += sales * (70 + property.condition / 3 + bonus) / 100
            properties[index].condition = max(30, property.condition - 1)
        }

        for id in organizations.indices {
            let result = income[id] - expenses[id]
            organizations[id].cash += result
            if id == 0 {
                updateStaff(profit: result)
            } else {
                runRival(id, market: market, report: &report)
            }
        }

        for index in relations.indices {
            let id = relations[index].id
            let shared = sectors.filter {
                player.influence[$0.id, default: 0] >= 8 && organizations[id].influence[$0.id, default: 0] >= 8
            }.count
            let drift = relations[index].pact ? 2 : random(5) - 2 - min(3, shared)
            let score = min(100, max(-100, relations[index].score + drift))
            relations[index].score = score
            if score < -20 && drift < 0 && shared > 0 && random(7) == 0,
               let contested = sectors.first(where: {
                   player.influence[$0.id, default: 0] >= 8 && organizations[id].influence[$0.id, default: 0] >= 8
               }) {
                changeInfluence(organization: 0, sector: contested.id, amount: -2)
                report.append("\(organizations[id].name) odbiera część wpływów w sektorze \(contested.name).")
            }
        }

        report.insert("Wynik operacyjny organizacji: \(income[0] - expenses[0]) zł.", at: 0)
        history.append(Ledger(id: day, income: income[0], expenses: expenses[0], balance: player.cash, report: report))
        if history.count > 90 { history.removeFirst() }
        day += 1
        actions = 5
    }

    private mutating func updateStaff(profit: Int) {
        for index in organizations[0].members.indices where index > 0 {
            let current = organizations[0].members[index].loyalty
            let shift = profit >= 0 ? 1 : -3
            organizations[0].members[index].loyalty = min(100, max(0, current + shift))
            if day.isMultiple(of: 7), current >= 40 {
                organizations[0].members[index].skill = min(100, organizations[0].members[index].skill + 1)
            }
        }
    }

    private mutating func runRival(_ id: Int, market: [Int: Sector], report: inout [String]) {
        let owned = properties.indices.filter { properties[$0].owner == id }
        let name = organizations[id].name
        let cash = organizations[id].cash
        if options.rivalActivity > random(5) {
            if cash >= 12_000, let worn = owned.first(where: { properties[$0].condition <= 65 }) {
                organizations[id].cash -= 3_000
                properties[worn].condition = 100
                report.append("\(name) remontuje lokal.")
            } else if let target = properties.indices.filter({
                properties[$0].owner == nil && properties[$0].price + 18_000 <= cash
            }).max(by: { attractiveness(properties[$0], market) < attractiveness(properties[$1], market) }) {
                let sector = properties[target].sector
                organizations[id].cash -= properties[target].price + 6_000
                properties[target].owner = id
                properties[target].business = Business.allCases[(id + day / 7) % Business.allCases.count]
                changeInfluence(organization: id, sector: sector, amount: 6)
                report.append("\(name) otwiera działalność w sektorze \(market[sector]?.name ?? "").")
            } else if let target = owned.first(where: {
                properties[$0].level < 5 && properties[$0].upgradePrice + 12_000 <= cash
            }) {
                organizations[id].cash -= properties[target].upgradePrice
                properties[target].level += 1
                changeInfluence(organization: id, sector: properties[target].sector, amount: 3)
                report.append("\(name) rozbudowuje firmę.")
            } else if cash >= 6_000, let target = owned.first {
                let sector = properties[target].sector
                if organizations[id].influence[sector, default: 0] < 100 {
                    organizations[id].cash -= 1_200
                    changeInfluence(organization: id, sector: sector, amount: 2)
                }
            }
        }
    }

    private func attractiveness(_ property: Property, _ market: [Int: Sector]) -> Int {
        let sector = market[property.sector]
        return (sector?.demand ?? 100) * 100 + (sector?.wealth ?? 50) * 50 - property.price / 20
    }

    private mutating func changeInfluence(organization: Int, sector: Int, amount: Int) {
        let current = organizations[organization].influence[sector, default: 0]
        organizations[organization].influence[sector] = min(100, max(0, current + amount))
    }
}
