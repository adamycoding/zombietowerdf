//
//  GameViewController.swift
//  ZombieTD
//
//  Replaces the template's default GameViewController.swift.
//
//  Two changes from the template:
//   1. Builds GameScene() directly in code instead of loading it from
//      GameScene.sks — matches how GameScene.swift's own scaffolding
//      (worldNode, Layer enum) is written to work, and keeps the whole
//      map/grid definition in code rather than split across a visual
//      editor file and Swift.
//   2. Adds NotificationCenter observers for background/foreground so
//      MH2D-37 (app lifecycle handling) actually fires — the UIKit
//      equivalent of SwiftUI's scenePhase, since this project uses
//      Storyboards/UIKit rather than SwiftUI.
//

import UIKit
import SpriteKit
import GameplayKit

class GameViewController: UIViewController {

    private var gameScene: GameScene?
    private let cloudSaves = CloudSaveStore()
    private var didShowSaveError = false

    private var saveStore: LocalSaveStore {
        LocalSaveStore(owner: AuthManager.shared.currentUserID.map { "account-" + $0 } ?? "guest")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        guard let skView = self.view as? SKView else { return }

        skView.ignoresSiblingOrder = true
        skView.showsFPS = false
        skView.showsNodeCount = false
        SoundManager.shared.startMusic()
        showMainMenu(in: skView)

        // MH2D-37: wire lifecycle notifications to the scene's pause/resume.
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appDidEnterBackground),
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillEnterForeground),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        presentLoginIfNeeded()
    }

    /// MH2D-32: require sign-in. Firebase restores a saved session on launch,
    /// so a returning player goes straight to the menu.
    private func presentLoginIfNeeded() {
        guard !AuthManager.shared.isSignedIn, presentedViewController == nil else { return }
        let login = LoginViewController()
        login.modalPresentationStyle = .fullScreen
        login.onAuthenticated = { [weak self] in
            self?.dismiss(animated: true)
            if let skView = self?.view as? SKView { self?.showMainMenu(in: skView) }
        }
        present(login, animated: true)
    }

    /// MH2D-22: the main menu. Play leads to map select, then into a game.
    private func showMainMenu(in skView: SKView) {
        gameScene = nil
        GlobalUpgrades.shared.reload() // MH2D-19: the player may have changed
        uploadLocalSaves()
        let menu = MainMenuScene(size: skView.bounds.size)
        menu.scaleMode = .resizeFill
        menu.onPlayRequested = { [weak self, weak skView] map in
            guard let skView else { return }
            self?.chooseRun(in: skView, map: map)
        }
        menu.onSignOutRequested = { [weak self] in
            AuthManager.shared.signOut()
            self?.presentLoginIfNeeded()
        }
        skView.presentScene(menu)
    }

    private func chooseRun(in skView: SKView, map: MapDefinition) {
        let checkpoint: GameCheckpoint?
        let message: String?
        do {
            checkpoint = try saveStore.read(map)?.checkpoint
            message = checkpoint.map { "This device is saved at wave \($0.wave)." }
        } catch {
            checkpoint = nil
            message = "This device’s save couldn’t be read. Starting or importing a run replaces it."
        }

        let uid = AuthManager.shared.currentUserID
        if checkpoint == nil, message == nil, uid == nil {
            startNewGame(in: skView, map: map)
            return
        }
        let alert = UIAlertController(title: map.name, message: message, preferredStyle: .alert)
        if let checkpoint {
            alert.addAction(UIAlertAction(title: "Continue on This Device", style: .default) { [weak self, weak skView] _ in
                guard let skView else { return }
                self?.startNewGame(in: skView, map: map, checkpoint: checkpoint)
            })
        }
        if let uid {
            alert.addAction(UIAlertAction(title: "Cloud Saves", style: .default) { [weak self, weak skView] _ in
                guard let skView else { return }
                self?.showCloudSaves(in: skView, map: map, uid: uid)
            })
        }
        let replacesSave = message != nil
        alert.addAction(UIAlertAction(title: replacesSave ? "Replace With New Run" : "New Run",
                                      style: replacesSave ? .destructive : .default) { [weak self, weak skView] _ in
            guard let skView else { return }
            self?.startNewGame(in: skView, map: map)
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }

    private func showCloudSaves(in skView: SKView, map: MapDefinition, uid: String) {
        let loading = UIAlertController(title: "Loading Cloud Saves", message: nil, preferredStyle: .alert)
        loading.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(loading, animated: true) { [weak self, weak skView, weak loading] in
            Task {
                guard let self, let skView, let loading else { return }
                let result: Result<[GameCheckpoint], Error>
                do {
                    result = .success(try await self.cloudSaves.checkpoints(uid: uid, map: map))
                } catch {
                    result = .failure(error)
                }
                guard self.presentedViewController === loading, !loading.isBeingDismissed,
                      AuthManager.shared.currentUserID == uid else { return }

                let choices = UIAlertController(title: "Cloud Saves", message: nil, preferredStyle: .alert)
                switch result {
                case .success(let checkpoints):
                    choices.message = checkpoints.isEmpty
                        ? "No saves from other devices for this map."
                        : "The selected run replaces this device’s save for \(map.name)."
                    for checkpoint in checkpoints {
                        let date = checkpoint.updatedAt.formatted(date: .abbreviated, time: .shortened)
                        let label = "Wave \(checkpoint.wave) · \(date)"
                        choices.addAction(UIAlertAction(title: label, style: .default) { [weak self, weak skView] _ in
                            guard let skView, AuthManager.shared.currentUserID == uid else { return }
                            self?.startNewGame(in: skView, map: map, checkpoint: checkpoint, imported: true)
                        })
                    }
                case .failure:
                    choices.message = "Cloud saves couldn’t be loaded. You can still continue a save on this device."
                }
                choices.addAction(UIAlertAction(title: "Back", style: .cancel) { [weak self, weak skView] _ in
                    guard let skView else { return }
                    self?.chooseRun(in: skView, map: map)
                })
                loading.dismiss(animated: true) { [weak self] in self?.present(choices, animated: true) }
            }
        }
    }

    /// MH2D-82: builds a brand-new scene (money, waves, base health, towers
    /// all start fresh) on the chosen map. Called when a map is picked and
    /// when the player taps Retry (same map again).
    private func startNewGame(in skView: SKView, map: MapDefinition, checkpoint: GameCheckpoint? = nil, imported: Bool = false) {
        let store = saveStore
        didShowSaveError = false
        let uid = AuthManager.shared.currentUserID
        if imported, var checkpoint {
            checkpoint.updatedAt = Date()
            let run = SavedRun(checkpoint: checkpoint)
            do {
                try store.write(run, for: map)
                if let uid { cloudSaves.upload(run, uid: uid, map: map) }
            } catch {
                showSaveError()
                return
            }
        }
        let scene = GameScene(size: skView.bounds.size)
        scene.scaleMode = .resizeFill
        scene.map = map
        scene.checkpointToRestore = checkpoint
        scene.onSaveRequested = { [weak self] run in
            do {
                try store.write(run, for: map)
                if let uid { self?.cloudSaves.upload(run, uid: uid, map: map) }
            } catch {
                self?.showSaveError()
            }
        }
        scene.onRetryRequested = { [weak self, weak skView] in
            guard let skView else { return }
            self?.startNewGame(in: skView, map: map)
        }
        scene.onMainMenuRequested = { [weak self, weak skView] in
            guard let skView else { return }
            self?.showMainMenu(in: skView)
        }
        gameScene = scene
        skView.presentScene(scene)
    }

    private func showSaveError() {
        guard !didShowSaveError else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self, !self.didShowSaveError, self.presentedViewController == nil else { return }
            self.didShowSaveError = true
            let alert = UIAlertController(title: "Couldn’t Save Run",
                message: "Changes since the last successful save may be lost if you quit.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            self.present(alert, animated: true)
        }
    }

    @objc private func appDidEnterBackground() {
        gameScene?.handleAppDidEnterBackground()
    }

    private func uploadLocalSaves() {
        guard let uid = AuthManager.shared.currentUserID else { return }
        let store = saveStore
        for map in MapDefinition.all {
            if let run = try? store.read(map) {
                cloudSaves.upload(run, uid: uid, map: map)
            }
        }
    }

    @objc private func appWillEnterForeground() {
        uploadLocalSaves()
        gameScene?.handleAppWillEnterForeground()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return .landscape
    }

    override var prefersStatusBarHidden: Bool {
        return true
    }
}
