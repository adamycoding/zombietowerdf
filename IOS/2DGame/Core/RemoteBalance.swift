//
//  RemoteBalance.swift
//  Core
//
//  MH2D-110: tower and zombie numbers that can be changed from the Firebase
//  console without shipping an app update.
//
//  How it works
//  - The game always has built-in defaults (the numbers in the code).
//  - One Remote Config parameter, "balance_json", can override some of them:
//
//      {
//        "towers":  { "gunner": { "cost": 120, "damage": 2, "range": 80, "fireInterval": 0.3 } },
//        "zombies": { "normal": { "health": 4, "speed": 1.1 } }
//      }
//
//    Tower names: soldier, gunner, sniper, grenadier, flamethrower, tesla, trapper, ice.
//    Zombie names: normal, runner, brute, megaBoss.
//    Anything left out keeps its default.
//  - Each value is checked against a sensible range. A value that is out of
//    range, not a number, or not a whole number where one is needed is
//    ignored on its own (the default is used for just that value). If the
//    whole JSON is broken, every default is used.
//  - The last fetched values are saved by Firebase, so they apply at launch
//    even offline. A fresh fetch applies as soon as it arrives.
//

import Foundation
import FirebaseRemoteConfig

final class RemoteBalance {

    static let shared = RemoteBalance()

    static let parameterKey = "balance_json"

    /// Allowed range for each value. Anything outside is rejected.
    private static let towerLimits: [String: ClosedRange<Double>] = [
        "cost": 1...5000,
        "damage": 0...1000,
        "range": 10...4000,
        "fireInterval": 0.05...30,
    ]
    private static let zombieLimits: [String: ClosedRange<Double>] = [
        "health": 1...100_000,
        "speed": 0.05...5,
    ]
    /// Values that must be whole numbers.
    private static let wholeNumbers: Set<String> = ["cost", "damage", "health"]

    private var towers: [String: [String: Double]] = [:]
    private var zombies: [String: [String: Double]] = [:]

    /// A short note on what the last load did (handy when testing).
    private(set) var status = "defaults"

    private init() {}

    // MARK: Loading

    /// Call once after FirebaseApp.configure(). Applies any saved values right
    /// away (so it works offline), then asks Firebase for fresh ones.
    func start() {
        let config = RemoteConfig.remoteConfig()
        let settings = RemoteConfigSettings()
        #if DEBUG
        settings.minimumFetchInterval = 0       // see console changes on the next launch while testing
        #else
        settings.minimumFetchInterval = 3600
        #endif
        config.configSettings = settings
        config.setDefaults([RemoteBalance.parameterKey: "" as NSString])

        // Values fetched on an earlier launch (or empty on the very first one).
        config.activate { [weak self] _, _ in
            self?.apply(json: config.configValue(forKey: RemoteBalance.parameterKey).stringValue)
        }

        config.fetchAndActivate { [weak self] result, error in
            if let error {
                print("RemoteBalance: fetch failed, keeping current values (\(error.localizedDescription))")
                return
            }
            guard result != .error else { return }
            self?.apply(json: config.configValue(forKey: RemoteBalance.parameterKey).stringValue)
        }
    }

    /// Reads the JSON and keeps only the values that pass the checks.
    /// Always runs on the main thread. Public so it can be tested with a string.
    func apply(json: String) {
        if !Thread.isMainThread {
            DispatchQueue.main.async { [weak self] in self?.apply(json: json) }
            return
        }
        let trimmed = json.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            towers = [:]; zombies = [:]
            status = "defaults (no remote values)"
            return
        }
        guard let data = trimmed.data(using: .utf8),
              let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            towers = [:]; zombies = [:]
            status = "defaults (remote JSON was not valid)"
            print("RemoteBalance: invalid JSON, using defaults")
            return
        }

        var rejected = 0
        func clean(_ section: Any?, limits: [String: ClosedRange<Double>]) -> [String: [String: Double]] {
            var result: [String: [String: Double]] = [:]
            guard let named = section as? [String: Any] else { return result }
            for (name, entry) in named {
                guard let values = entry as? [String: Any] else { rejected += 1; continue }
                for (key, raw) in values {
                    guard let limit = limits[key] else { rejected += 1; continue }   // unknown field
                    guard let number = (raw as? NSNumber).map({ $0.doubleValue }), number.isFinite,
                          limit.contains(number),
                          !RemoteBalance.wholeNumbers.contains(key) || number == number.rounded() else {
                        rejected += 1
                        print("RemoteBalance: ignoring \(name).\(key) = \(raw)")
                        continue
                    }
                    result[name, default: [:]][key] = number
                }
            }
            return result
        }

        towers = clean(root["towers"], limits: RemoteBalance.towerLimits)
        zombies = clean(root["zombies"], limits: RemoteBalance.zombieLimits)
        let used = towers.values.reduce(0) { $0 + $1.count } + zombies.values.reduce(0) { $0 + $1.count }
        status = "remote: \(used) value(s) applied, \(rejected) rejected"
        print("RemoteBalance: \(status)")
    }

    // MARK: Reading (used by the game; each falls back to the default it is given)

    func towerValue(_ type: TowerType, _ key: String) -> Double? {
        towers[String(describing: type)]?[key]
    }

    func zombieValue(_ type: ZombieType, _ key: String) -> Double? {
        zombies[String(describing: type)]?[key]
    }

    /// A tower's built-in numbers with any valid remote ones laid over them.
    func applying(to spec: ProjectileSpec, for type: TowerType) -> ProjectileSpec {
        var result = spec
        if let damage = towerValue(type, "damage") { result.damage = Int(damage) }
        if let range = towerValue(type, "range") { result.range = CGFloat(range) }
        if let interval = towerValue(type, "fireInterval") { result.fireInterval = interval }
        return result
    }
}
