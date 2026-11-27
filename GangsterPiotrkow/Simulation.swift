import Foundation

struct Organization: Codable, Identifiable {
    var id: Int
    var name: String
    var cash: Int
    var members: Int
    var businesses: Int
    var reputation: Int = 50
}
struct World: Codable {
    var day = 1
    var actions = 5
    var seed: UInt64 = 42
    var organizations: [Organization]
    var report: [String] = []
    mutating func random(_ upper: Int) -> Int {
        seed = seed &* 6364136223846793005 &+ 1
        return Int((seed >> 32) % UInt64(upper))
    }
    static func create(name: String, rivals: Int) -> World {
        World(organizations: [Organization(id: 0, name: name, cash: 100000, members: 5, businesses: 1)] + (1...max(4,min(20,rivals))).map {
            Organization(id: $0, name: "Organizacja \($0)", cash: 80000 + $0 * 2000, members: 4, businesses: 1)
        })
    }
    mutating func invest() {
        guard actions > 0, organizations[0].cash >= 25000 else { return }
        organizations[0].cash -= 25000
        organizations[0].businesses += 1
        actions -= 1
    }
    mutating func nextDay() {
        report = []
        for i in organizations.indices {
            let demand = 800 + random(600)
            let profit = organizations[i].businesses * demand - organizations[i].members * 100
            organizations[i].cash += profit
            if i != 0 && organizations[i].cash > 60000 {
                organizations[i].cash -= 25000
                organizations[i].businesses += 1
            }
            report.append("\(organizations[i].name): wynik \(profit) zł")
        }
        day += 1
        actions = 5
    }
}
