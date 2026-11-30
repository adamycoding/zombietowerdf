import Foundation

/// The values needed to rebuild a run at a wave boundary.
struct GameCheckpoint: Codable {
    struct Tower: Codable {
        let type: TowerType
        let x: CGFloat
        let y: CGFloat
        let levels: [Int]
        let priority: TowerManager.TargetPriority
    }

    var version = 1
    var updatedAt = Date()
    let mapID: String
    let wave: Int
    let victory: Bool
    let money: Int
    let health: Int
    let unlockedTowers: [TowerType]
    let towers: [Tower]

    var isValid: Bool {
        version == 1 && MapDefinition.all.contains { $0.saveID == mapID } &&
        (1...1_000_000).contains(wave) && (!victory || wave == ZombieManager.totalWaveCount) &&
        (0...100_000_000).contains(money) && (1...BaseHealth.startingHealth).contains(health) &&
        towers.count <= 256 && towers.allSatisfy { tower in
            tower.x.isFinite && tower.y.isFinite &&
            abs(tower.x) <= 10 && abs(tower.y) <= 10 &&
            tower.levels.count == TowerUpgrade.pathCount &&
            tower.levels.allSatisfy { (0...TowerUpgrade.maxLevel).contains($0) } &&
            tower.levels.filter { $0 > 0 }.count <= 2 &&
            tower.levels.filter { $0 > TowerUpgrade.secondaryCap }.count <= 1
        }
    }
}

/// A nil checkpoint records that this device's run ended.
struct SavedRun: Codable {
    var version = 1
    let checkpoint: GameCheckpoint?
}

struct LocalSaveStore {
    let owner: String
    var root = URL.applicationSupportDirectory.appendingPathComponent("ZombieTD-Saves", isDirectory: true)

    private func file(for map: MapDefinition) -> URL {
        root.appendingPathComponent(owner, isDirectory: true)
            .appendingPathComponent(map.saveID + ".json")
    }

    func read(_ map: MapDefinition) throws -> SavedRun? {
        do {
            let run = try JSONDecoder().decode(SavedRun.self, from: Data(contentsOf: file(for: map)))
            try validate(run, for: map)
            return run
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return nil
        }
    }

    func write(_ run: SavedRun, for map: MapDefinition) throws {
        try validate(run, for: map)
        let destination = file(for: map)
        try FileManager.default.createDirectory(at: destination.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        try JSONEncoder().encode(run).write(to: destination, options: .atomic)
    }

    private func validate(_ run: SavedRun, for map: MapDefinition) throws {
        guard run.version == 1 else { throw CocoaError(.fileReadCorruptFile) }
        if let checkpoint = run.checkpoint, !checkpoint.isValid || checkpoint.mapID != map.saveID {
            throw CocoaError(.fileReadCorruptFile)
        }
    }
}
