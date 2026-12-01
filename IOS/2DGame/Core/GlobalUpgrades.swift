//
//  GlobalUpgrades.swift
//  Core
//
//  MH2D-19: permanent upgrades the player buys between runs with scrap.
//  Scrap is earned at the end of each run. Purchases are saved on the device
//  (one slot per account, plus one for the guest) and apply to every run.
//

import Foundation

enum GlobalUpgradeKind: Int, CaseIterable {
    case fireRate, range, startingCash, waveBonus

    var title: String {
        switch self {
        case .fireRate: return "Rapid Fire"
        case .range: return "Long Range"
        case .startingCash: return "Starting Cash"
        case .waveBonus: return "Wave Bonus"
        }
    }

    /// What the upgrade does at `level` (0 = not bought).
    func effectText(level: Int) -> String {
        switch self {
        case .fireRate: return "All towers fire \(level * 4)% faster"
        case .range: return "All towers reach \(level * 3)% further"
        case .startingCash: return "Start each run with +$\(level * 25)"
        case .waveBonus: return "+$\(level * 5) every time a wave is cleared"
        }
    }
}

final class GlobalUpgrades {

    static let shared = GlobalUpgrades()

    static let maxLevel = 5
    /// Scrap price of level 1...5 (same for every upgrade).
    static let costs = [30, 60, 120, 240, 480]

    /// Scrap earned by a run: 5 per wave survived, +100 for winning.
    static func scrapForRun(waves: Int, victory: Bool) -> Int {
        max(0, waves) * 5 + (victory ? 100 : 0)
    }

    private struct State: Codable {
        var scrap = 0
        var levels = [Int](repeating: 0, count: GlobalUpgradeKind.allCases.count)

        var isValid: Bool {
            (0...1_000_000).contains(scrap) &&
            levels.count == GlobalUpgradeKind.allCases.count &&
            levels.allSatisfy { (0...GlobalUpgrades.maxLevel).contains($0) }
        }
    }

    private var state = State()

    private init() { reload() }

    private var key: String {
        "globalUpgrades." + (AuthManager.shared.currentUserID.map { "account-" + $0 } ?? "guest")
    }

    /// Loads the current player's saved upgrades. Call when the player changes
    /// (sign in, sign out, guest) and when the main menu opens.
    func reload() {
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode(State.self, from: data), saved.isValid {
            state = saved
        } else {
            state = State()   // nothing saved, or the saved data was invalid
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    // MARK: Scrap and purchases

    var scrap: Int { state.scrap }

    func level(of kind: GlobalUpgradeKind) -> Int { state.levels[kind.rawValue] }

    /// Price of the next level, or nil when maxed.
    func nextCost(of kind: GlobalUpgradeKind) -> Int? {
        let level = self.level(of: kind)
        return level < GlobalUpgrades.maxLevel ? GlobalUpgrades.costs[level] : nil
    }

    func canBuy(_ kind: GlobalUpgradeKind) -> Bool {
        nextCost(of: kind).map { state.scrap >= $0 } ?? false
    }

    @discardableResult
    func buy(_ kind: GlobalUpgradeKind) -> Bool {
        guard let cost = nextCost(of: kind), state.scrap >= cost else { return false }
        state.scrap -= cost
        state.levels[kind.rawValue] += 1
        save()
        return true
    }

    func addScrap(_ amount: Int) {
        guard amount > 0 else { return }
        state.scrap = min(1_000_000, state.scrap + amount)
        save()
    }

    // MARK: Effects (read by the game)

    /// Multiplies every tower's time between shots (lower = faster).
    var fireIntervalMultiplier: Double { 1 - 0.04 * Double(level(of: .fireRate)) }
    /// Multiplies every tower's range.
    var rangeMultiplier: Double { 1 + 0.03 * Double(level(of: .range)) }
    var startingCashBonus: Int { 25 * level(of: .startingCash) }
    var waveBonus: Int { 5 * level(of: .waveBonus) }
}
