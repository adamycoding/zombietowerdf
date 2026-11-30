# Zombie Tower Defense saves

## MH2D-109 · Local Save and Load

Select **Play**, choose a map, and select **Continue on This Device** when a checkpoint exists. Each map has its own save for the signed-in account or for the guest profile. **Replace With New Run**, **Restart**, and **Retry** start fresh on the same map. Defeat ends the current run on this device.

The checkpoint records the next wave, base health, cash, the unlocked tower list, placed towers, upgrade levels, and targeting priorities. At the victory screen it also records the win so the player can choose whether to start endless mode after reopening. The current game starts with every tower unlocked and has no global upgrade inventory.

Checkpoints are saved before a wave, when a wave finishes, and after changes between waves. Reopening during an unfinished wave restores its starting checkpoint. Kills, cash earned, lives lost, and tower changes made during that unfinished wave are replayed from that point.

In Swift, `GameCheckpoint` is a value-type `struct`. Its `Codable` conformance lets `JSONEncoder` and `JSONDecoder` translate the same fields to and from bytes. `LocalSaveStore` writes the JSON atomically so a replacement takes the place of the previous file as one operation. `GameScene` uses a closure to pass complete snapshots to the controller after related game changes, such as placing a tower and paying for it. Tower positions are stored as fractions of the map bounds so they scale when restored on another device.

## MH2D-33 · Cloud Save and Cross-device Sync

1. In the Firebase project already configured for the app, create the default Cloud Firestore database if needed. Add the owner-only match from `firestore.rules` inside your existing database rules, or use the supplied full file for a new database. Publish the rules to the intended Firebase project. No custom index is required.
2. Build the project in Xcode using the existing Firebase configuration and sign in on device A. Play through at least one wave.
3. Sign in with the same Firebase account on device B. Select the same map, choose **Cloud Saves**, then select the checkpoint by wave and date. Importing copies the selected checkpoint to this device and replaces its local run for that map.
4. Test offline by starting a wave on A, completing it offline, and relaunching A while still offline. Continue locally and check the wave, cash, health, and towers. Reconnect A, then reopen **Cloud Saves** on B and check that the latest checkpoint is available.
5. With a different account, check that A’s saves are absent. Check guest play offline independently. Test a defeat and confirm the defeated device’s cloud slot clears after reconnecting.

`CloudSaveStore` uses the authenticated Firebase UID to choose the account path. It first receives a saved snapshot after the local file write succeeds. Firestore queues offline writes and sends them on reconnect. On launch and foreground, the app can submit the local snapshot again if needed. The cloud picker uses `async/await` to let the UI stay responsive during the server read.

Each device publishes its own latest checkpoint per map. Two devices can advance independently. Select which run to continue when they diverge. The source device’s cloud checkpoint remains available until that device saves a newer run or ends the run. Guest checkpoints stay on the device.

The Firebase client configuration supplied with the project is preserved. Use the existing project settings for bundle ID, signing, and authentication.
