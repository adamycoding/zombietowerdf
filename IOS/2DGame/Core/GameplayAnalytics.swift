import FirebaseAnalytics
import Foundation

/// MH2D-119: keeps gameplay telemetry in one place and respects the player's choice.
enum GameplayAnalytics {
    private static let enabledKey = "gameplayAnalyticsEnabled"

    enum Event: String {
        case runStart = "run_start"
        case waveReached = "wave_reached"
        case runEnd = "run_end"
        case towerPlaced = "tower_placed"
        case towerSold = "tower_sold"
        case towerUpgraded = "tower_upgraded"
    }

    static var isEnabled: Bool {
        UserDefaults.standard.bool(forKey: enabledKey)
    }

    /// Call after FirebaseApp.configure(). New installations default to off.
    static func configure() {
        applyConsent(isEnabled)
    }

    /// MH2D-122: persist the setting and disable SDK collection immediately.
    static func setEnabled(_ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: enabledKey)
        applyConsent(enabled)
        if !enabled {
            Analytics.resetAnalyticsData()
        }
    }

    private static func applyConsent(_ enabled: Bool) {
        if !enabled { Analytics.setAnalyticsCollectionEnabled(false) }
        Analytics.setConsent([
            .analyticsStorage: enabled ? .granted : .denied,
            .adStorage: .denied,
            .adUserData: .denied,
            .adPersonalization: .denied
        ])
        if enabled { Analytics.setAnalyticsCollectionEnabled(true) }
    }

    /// Only gameplay values are passed to Analytics. Account details are never added.
    static func log(_ event: Event, map: MapDefinition, wave: Int, money: Int,
                    tower: TowerType? = nil, outcome: String? = nil) {
        guard isEnabled else { return }

        var parameters: [String: Any] = [
            "map_id": map.saveID,
            "wave_number": wave,
            "money": money
        ]
        if let tower { parameters["tower_type"] = tower.rawValue }
        if let outcome { parameters["outcome"] = outcome }

        Analytics.logEvent(event.rawValue, parameters: parameters)
        #if DEBUG
        print("[GameplayAnalytics] \(event.rawValue) \(parameters)")
        #endif
    }
}
