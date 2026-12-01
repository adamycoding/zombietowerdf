//
//  MainMenuScene.swift
//  Game
//
//  MH2D-22: the main menu (Play, Settings, How to Play, Credits) and the
//  map-select screen (MH2D-26). All drawn in code, like the rest of the game.
//

import SpriteKit
import UIKit
#if DEBUG
import FirebaseCrashlytics
#endif

final class MainMenuScene: SKScene {

    /// Called with the map the player picked.
    var onPlayRequested: ((MapDefinition) -> Void)?

    /// MH2D-32: called when the player taps Sign Out in Settings.
    var onSignOutRequested: (() -> Void)?

    private enum Page { case main, maps, upgrades, settings, howToPlay, credits }
    private var page: Page = .main
    private let content = SKNode()

    override func didMove(to view: SKView) {
        scaleMode = .resizeFill
        anchorPoint = .zero
        backgroundColor = SKColor(red: 0.39, green: 0.49, blue: 0.25, alpha: 1)
        if content.parent == nil { addChild(content) }
        build()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        guard content.parent != nil else { return }
        build()
    }

    // MARK: Layout

    private func build() {
        content.removeAllChildren()
        guard size.width > 0, size.height > 0 else { return }
        switch page {
        case .main: buildMain()
        case .maps: buildMaps()
        case .upgrades: buildUpgrades()
        case .settings: buildSettings()
        case .howToPlay:
            buildInfo(title: "How to Play", lines: [
                "Zombies walk the road toward your base.",
                "Drag a tower from the side panel onto the grass to build it.",
                "Tap a tower to upgrade it (3 tiers), change its Target, or sell it for 70% back.",
                "You earn money for kills and a bonus after every wave.",
                "If 150 zombies reach the base, it's over. Survive 40 waves to win.",
                "Maps with more roads split each wave between the roads. Use 1.5x to speed things up."
            ])
        case .credits:
            buildInfo(title: "Credits", lines: [
                "Zombie Tower Defense",
                "Made by Jon Russo and Adam",
                "Built with SpriteKit"
            ])
        }
    }

    private func title(_ text: String, y: CGFloat, fontSize: CGFloat = 40) {
        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.text = text
        label.fontSize = fontSize
        label.fontColor = .white
        label.position = CGPoint(x: size.width / 2, y: y)
        label.verticalAlignmentMode = .center
        content.addChild(label)
    }

    private func button(_ text: String, name: String, center: CGPoint,
                        size buttonSize: CGSize, color: UIColor) {
        let node = SKShapeNode(rectOf: buttonSize, cornerRadius: 10)
        node.name = "btn:" + name
        node.position = center
        node.fillColor = color
        node.strokeColor = .white
        node.lineWidth = 2
        let label = SKLabelNode(fontNamed: "AvenirNext-Bold")
        label.text = text
        label.fontSize = 20
        label.fontColor = .white
        label.verticalAlignmentMode = .center
        node.addChild(label)
        content.addChild(node)
    }

    private func buildMain() {
        title("ZOMBIE TOWER DEFENSE", y: size.height * 0.80, fontSize: min(40, size.width / 16))
        let names = [("Play", "play", UIColor.systemGreen),
                     ("Upgrades", "upgrades", UIColor.systemOrange),
                     ("Settings", "settings", UIColor.systemGray),
                     ("How to Play", "how", UIColor.systemBlue),
                     ("Credits", "credits", UIColor.systemPurple)]
        let firstY = size.height * 0.62
        let spacing = min(60, (firstY - 34) / CGFloat(names.count - 1))
        for (i, item) in names.enumerated() {
            button(item.0, name: item.1,
                   center: CGPoint(x: size.width / 2, y: firstY - CGFloat(i) * spacing),
                   size: CGSize(width: 240, height: min(46, spacing - 6)), color: item.2)
        }
    }

    // MARK: Global upgrades (MH2D-19)

    private func label(_ text: String, font: String, size fontSize: CGFloat, at point: CGPoint,
                       align: SKLabelHorizontalAlignmentMode, color: UIColor = .white) {
        let node = SKLabelNode(fontNamed: font)
        node.text = text
        node.fontSize = fontSize
        node.fontColor = color
        node.horizontalAlignmentMode = align
        node.verticalAlignmentMode = .center
        node.position = point
        content.addChild(node)
    }

    private func buildUpgrades() {
        let upgrades = GlobalUpgrades.shared
        title("Global Upgrades", y: size.height - 34, fontSize: 28)
        button("Back", name: "back", center: CGPoint(x: 60, y: size.height - 34),
               size: CGSize(width: 90, height: 36), color: .systemGray)
        label("Scrap: \(upgrades.scrap)", font: "AvenirNext-Heavy", size: 20,
              at: CGPoint(x: size.width - 24, y: size.height - 34), align: .right, color: .systemYellow)
        label("Earn 5 scrap per wave survived, +100 for a win. Upgrades last forever.",
              font: "AvenirNext-Medium", size: 13,
              at: CGPoint(x: size.width / 2, y: size.height - 66), align: .center)

        let kinds = GlobalUpgradeKind.allCases
        let top = size.height - 110
        let spacing = min(66, (top - 30) / CGFloat(kinds.count - 1))
        for (i, kind) in kinds.enumerated() {
            let y = top - CGFloat(i) * spacing
            let level = upgrades.level(of: kind)
            label("\(kind.title)   Lv \(level)/\(GlobalUpgrades.maxLevel)", font: "AvenirNext-Bold", size: 18,
                  at: CGPoint(x: size.width * 0.07, y: y + 10), align: .left)
            label(kind.effectText(level: level), font: "AvenirNext-Medium", size: 13,
                  at: CGPoint(x: size.width * 0.07, y: y - 12), align: .left, color: UIColor(white: 0.92, alpha: 1))
            if let cost = upgrades.nextCost(of: kind) {
                button("Buy - \(cost)", name: "buy\(kind.rawValue)",
                       center: CGPoint(x: size.width * 0.82, y: y),
                       size: CGSize(width: 150, height: 40),
                       color: upgrades.canBuy(kind) ? .systemGreen : .systemGray)
            } else {
                button("MAX", name: "maxed",
                       center: CGPoint(x: size.width * 0.82, y: y),
                       size: CGSize(width: 150, height: 40), color: .systemYellow)
            }
        }
    }

    private func buildMaps() {
        title("Choose a Map", y: size.height - 34, fontSize: 28)
        button("Back", name: "back", center: CGPoint(x: 60, y: size.height - 34),
               size: CGSize(width: 90, height: 36), color: .systemGray)

        let maps = MapDefinition.all
        let columns = 3
        let rows = (maps.count + columns - 1) / columns
        let gap: CGFloat = 12
        let topY = size.height - 70
        let availableHeight = topY - 14
        let cardH = min(160, (availableHeight - gap * CGFloat(rows - 1)) / CGFloat(rows))
        let cardW = min(230, (size.width - 40 - gap * CGFloat(columns - 1)) / CGFloat(columns))
        let totalW = cardW * CGFloat(columns) + gap * CGFloat(columns - 1)
        let startX = (size.width - totalW) / 2 + cardW / 2

        for (i, map) in maps.enumerated() {
            let col = i % columns, row = i / columns
            let center = CGPoint(x: startX + CGFloat(col) * (cardW + gap),
                                 y: topY - cardH / 2 - CGFloat(row) * (cardH + gap))
            content.addChild(mapCard(map, index: i, size: CGSize(width: cardW, height: cardH), at: center))
        }
    }

    private func difficultyColor(_ d: MapDefinition.Difficulty) -> UIColor {
        switch d {
        case .beginner: return .systemGreen
        case .intermediate: return .systemYellow
        case .hard: return .systemRed
        }
    }

    private func mapCard(_ map: MapDefinition, index: Int, size: CGSize, at center: CGPoint) -> SKNode {
        let card = SKShapeNode(rectOf: size, cornerRadius: 10)
        card.name = "btn:map\(index)"
        card.position = center
        card.fillColor = SKColor(red: 0.16, green: 0.22, blue: 0.12, alpha: 0.92)
        card.strokeColor = difficultyColor(map.difficulty)
        card.lineWidth = 3

        // Little picture of the roads.
        let previewSize = CGSize(width: size.width - 20, height: size.height * 0.52)
        let previewTop = size.height / 2 - 8
        let bg = SKShapeNode(rectOf: previewSize, cornerRadius: 6)
        bg.fillColor = SKColor(red: 0.39, green: 0.49, blue: 0.25, alpha: 1)
        bg.strokeColor = .clear
        bg.position = CGPoint(x: 0, y: previewTop - previewSize.height / 2)
        card.addChild(bg)

        // The real map, drawn with the game's own map code (fitted inside the preview box).
        bg.fillColor = map.theme.ground
        if let texture = MapPreview.texture(for: map) {
            let scale = min(previewSize.width / MapPreview.size.width, previewSize.height / MapPreview.size.height)
            let picture = SKSpriteNode(texture: texture, size: CGSize(width: MapPreview.size.width * scale,
                                                                       height: MapPreview.size.height * scale))
            bg.addChild(picture)
        }

        let name = SKLabelNode(fontNamed: "AvenirNext-Bold")
        name.text = map.name
        name.fontSize = 16
        name.fontColor = .white
        name.verticalAlignmentMode = .center
        name.position = CGPoint(x: 0, y: -size.height / 2 + 44)
        card.addChild(name)

        let info = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        info.text = "\(map.difficulty.rawValue) · \(map.laneCount) road\(map.laneCount == 1 ? "" : "s")"
        info.fontSize = 12
        info.fontColor = difficultyColor(map.difficulty)
        info.verticalAlignmentMode = .center
        info.position = CGPoint(x: 0, y: -size.height / 2 + 26)
        card.addChild(info)

        let blurb = SKLabelNode(fontNamed: "AvenirNext-Regular")
        blurb.text = map.blurb
        blurb.fontSize = 9
        blurb.fontColor = SKColor(white: 0.85, alpha: 1)
        blurb.verticalAlignmentMode = .center
        blurb.position = CGPoint(x: 0, y: -size.height / 2 + 10)
        // Shrink long text to fit the card.
        let maxWidth = size.width - 12
        if blurb.frame.width > maxWidth { blurb.fontSize *= maxWidth / blurb.frame.width }
        card.addChild(blurb)
        return card
    }

    private func buildSettings() {
        title("Settings", y: size.height - 40, fontSize: 30)
        button("Back", name: "back", center: CGPoint(x: 60, y: size.height - 40),
               size: CGSize(width: 90, height: 36), color: .systemGray)
        let sound = SoundManager.shared
        let analytics = GameplayAnalytics.isEnabled
        let accountText: String
        if AuthManager.shared.isGuest {
            accountText = "Playing as Guest - Sign in"
        } else {
            accountText = "Sign out (\(AuthManager.shared.currentEmail ?? "Signed in"))"
        }

        let options: [(String, String, UIColor)] = [
            ("Sound effects: \(sound.soundOn ? "ON" : "OFF")", "sound", sound.soundOn ? .systemGreen : .systemGray),
            ("Zombie death sound: \(sound.deathSoundOn ? "ON" : "OFF")", "death", sound.deathSoundOn ? .systemGreen : .systemGray),
            ("Music: \(sound.musicOn ? "ON" : "OFF")", "music", sound.musicOn ? .systemGreen : .systemGray),
            ("Show hitboxes: \(DebugOverlay.showHitboxes ? "ON" : "OFF")", "hitboxes", DebugOverlay.showHitboxes ? .systemGreen : .systemGray),
            ("Gameplay analytics: \(analytics ? "ON" : "OFF")", "analytics", analytics ? .systemGreen : .systemGray),
            (accountText, "signout", .systemRed)
        ]
        #if DEBUG
        let visibleOptions = options + [("Test crash (debug)", "testCrash", UIColor.systemOrange)]
        #else
        let visibleOptions = options
        #endif
        let spacing = min(54, (size.height - 85) / CGFloat(visibleOptions.count))
        let buttonSize = CGSize(width: min(340, size.width - 40), height: min(48, spacing - 6))
        for (index, option) in visibleOptions.enumerated() {
            button(option.0, name: option.1,
                   center: CGPoint(x: size.width / 2, y: size.height - 75 - spacing * (CGFloat(index) + 0.5)),
                   size: buttonSize, color: option.2)
        }
    }

    #if DEBUG
    // MH2D-125: deliberately crash only after a developer confirms the test.
    private func confirmTestCrash() {
        guard let controller = view?.window?.rootViewController,
              controller.presentedViewController == nil else { return }
        let alert = UIAlertController(title: "Test Crash",
            message: "This will close the app. Reopen it to upload the crash report.",
            preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Trigger Test Crash", style: .destructive) { [weak self] _ in
            self?.triggerTestCrash()
        })
        controller.present(alert, animated: true)
    }

    private func triggerTestCrash() {
        Crashlytics.crashlytics().log("MH2D-125: Deliberate Crashlytics test")
        fatalError("MH2D-125: Deliberate Crashlytics test")
    }
    #endif

    private func buildInfo(title text: String, lines: [String]) {
        title(text, y: size.height - 40, fontSize: 30)
        button("Back", name: "back", center: CGPoint(x: 60, y: size.height - 40),
               size: CGSize(width: 90, height: 36), color: .systemGray)
        let lineHeight: CGFloat = 30
        var y = size.height * 0.68
        for line in lines {
            let label = SKLabelNode(fontNamed: "AvenirNext-Medium")
            label.text = line
            label.fontSize = 16
            label.fontColor = .white
            label.position = CGPoint(x: size.width / 2, y: y)
            let maxWidth = size.width - 40
            if label.frame.width > maxWidth { label.fontSize *= maxWidth / label.frame.width }
            content.addChild(label)
            y -= lineHeight
        }
    }

    // MARK: Touch

    private func buttonName(at point: CGPoint) -> String? {
        for node in nodes(at: point) {
            var current: SKNode? = node
            while let n = current {
                if let name = n.name, name.hasPrefix("btn:") { return String(name.dropFirst(4)) }
                current = n.parent
            }
        }
        return nil
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, let name = buttonName(at: touch.location(in: self)) else { return }
        SoundManager.shared.play(.tap)
        switch name {
        case "play": page = .maps
        case "upgrades": page = .upgrades
        case "settings": page = .settings
        case "how": page = .howToPlay
        case "credits": page = .credits
        case "back": page = (page == .maps || page == .upgrades || page == .settings || page == .howToPlay || page == .credits) ? .main : page
        case "sound": SoundManager.shared.soundOn.toggle()
        case "death": SoundManager.shared.deathSoundOn.toggle()
        case "music": SoundManager.shared.musicOn.toggle()
        case "hitboxes": DebugOverlay.showHitboxes.toggle()
        case "analytics": GameplayAnalytics.setEnabled(!GameplayAnalytics.isEnabled)
        #if DEBUG
        case "testCrash":
            confirmTestCrash()
            return
        #endif
        case "signout":
            page = .main
            onSignOutRequested?()
        default:
            if name.hasPrefix("buy"), let raw = Int(name.dropFirst(3)), let kind = GlobalUpgradeKind(rawValue: raw) {
                if GlobalUpgrades.shared.buy(kind) { SoundManager.shared.play(.upgrade) }
                break
            }
            if name.hasPrefix("map"), let index = Int(name.dropFirst(3)), MapDefinition.all.indices.contains(index) {
                onPlayRequested?(MapDefinition.all[index])
                return
            }
        }
        build()
    }
}
