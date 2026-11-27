import Foundation

@main
enum SimulationSmoke {
    static func main() throws {
        let initial = World.create(name: "Test", founder: "Jan Test", motto: "",
                                   rivals: 20, level: .powerful, headquarters: 0,
                                   options: WorldOptions(), seed: 42)
        precondition(initial.organizations.count == 21)
        precondition(initial.holdings.count == 4)
        precondition(initial.properties.filter { $0.owner != nil }.count == 24)

        var world = initial
        let available = world.properties.first { $0.owner == nil }!
        precondition(world.buy(available.id) == nil)
        precondition(world.open(available.id, business: .studio) == nil)
        precondition(world.upgrade(available.id) == nil)
        precondition(world.recruit("Alicja Test") == nil)
        let member = world.player.members.last!
        precondition(world.assign(member.id, rank: .manager, assignment: "Operacje") == nil)
        precondition(world.actions == 0)
        let cashAfterActions = world.player.cash
        precondition(world.recruit("Dodatkowa postać") != nil)
        precondition(world.player.cash == cashAfterActions)
        var same = world
        for _ in 0..<30 {
            world.nextDay()
            same.nextDay()
        }
        precondition(world.day == 31 && world.actions == 5)
        precondition(world.history.count == 30)
        precondition(world.history.allSatisfy { $0.income > 0 && $0.expenses > 0 })
        precondition(world.history.flatMap(\.report).contains { $0.contains("działalność") || $0.contains("rozbudowuje") })
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let result = try encoder.encode(world)
        let matchingResult = try encoder.encode(same)
        precondition(result == matchingResult)

        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = SaveStore(directory: directory)
        try store.save(world, in: .first)
        let loaded = try store.load(.first)
        let restoredResult = try encoder.encode(loaded)
        precondition(result == restoredResult)
        precondition(!store.exists(.second))
        print("Simulation, NPC decisions and save round trip passed.")
    }
}
