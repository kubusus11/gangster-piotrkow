import Foundation

struct SaveStore {
    enum Slot: String, CaseIterable, Identifiable {
        case auto = "Autozapis", first = "Slot 1", second = "Slot 2", third = "Slot 3"
        var id: String { rawValue }
    }

    var directory: URL? = nil

    private struct Snapshot: Codable {
        let version: Int
        let date: Date
        let world: World
    }

    enum SaveError: LocalizedError {
        case version, invalid
        var errorDescription: String? {
            switch self {
            case .version: "Ten zapis pochodzi z innej wersji gry."
            case .invalid: "Zapis zawiera nieprawidłowe dane."
            }
        }
    }

    func save(_ world: World, in slot: Slot) throws {
        let snapshot = Snapshot(version: 1, date: .now, world: world)
        let url = try location(slot)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(snapshot).write(to: url, options: .atomic)
    }

    func load(_ slot: Slot) throws -> World {
        let decoder = JSONDecoder()
        let data = try Data(contentsOf: location(slot))
        struct Header: Decodable { let version: Int }
        guard try decoder.decode(Header.self, from: data).version == 1 else { throw SaveError.version }
        let world = try decoder.decode(Snapshot.self, from: data).world
        let ids = Set(world.organizations.map(\.id))
        let sectors = Set(world.sectors.map(\.id))
        guard (5...21).contains(ids.count),
              world.organizations.map(\.id) == Array(0..<ids.count),
              !world.player.members.isEmpty, sectors == Set(Sector.piotrkow.map(\.id)),
              sectors.count == world.sectors.count, sectors.contains(world.headquarters),
              world.properties.count == Set(world.properties.map(\.id)).count,
              world.properties.allSatisfy({ sectors.contains($0.sector) &&
                  ($0.owner.map { ids.contains($0) } ?? ($0.business == nil)) &&
                  (1...5).contains($0.level) && $0.price > 0 && (0...100).contains($0.condition) }),
              world.relations.map(\.id) == Array(1..<ids.count),
              (0...5).contains(world.actions), world.day > 0,
              [world.options.variability, world.options.events, world.options.growth,
               world.options.difficulty, world.options.rivalActivity].allSatisfy({ (1...4).contains($0) })
        else { throw SaveError.invalid }
        return world
    }

    func exists(_ slot: Slot) -> Bool {
        guard let url = try? location(slot) else { return false }
        return FileManager.default.fileExists(atPath: url.path)
    }

    private func location(_ slot: Slot) throws -> URL {
        let base = try directory ?? FileManager.default
            .url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: false)
            .appendingPathComponent("GangsterPiotrkow", isDirectory: true)
        return base.appendingPathComponent(slot.rawValue).appendingPathExtension("json")
    }
}
