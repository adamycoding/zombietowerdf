# Sprint 5 Jira Report — Adam

- **Project** — 2D Zombie Tower Defense for iOS
- **Repository** — [adamycoding/zombietowerdf](https://github.com/adamycoding/zombietowerdf)
- **Official Jira sprint dates** — [Start date] to [End date]
- **GitHub activity covered** — November 3–December 1, 2026
- **GitHub username** — `adamycoding`
- **Technology** — Swift, SpriteKit, Xcode, and Firebase

## Summary

I worked on round difficulty, enemy variety, and the Mega Boss. I also added local saves, cross-device syncing, gameplay analytics, and crash reporting. The seven stories covered in this report are marked **Done** in Jira, and their implementations were merged into `main`.

## My Jira Tasks

| Issue | Task | Assignee | Jira status | Merge evidence |
|---|---|---|---|---|
| [MH2D-14](https://russojonathyn.atlassian.net/browse/MH2D-14) | Round-based difficulty curve | Adam | Done | [PR #18](https://github.com/adamycoding/zombietowerdf/pull/18), Nov. 3 |
| [MH2D-20](https://russojonathyn.atlassian.net/browse/MH2D-20) | Enemy type variety | Adam | Done | [PR #18](https://github.com/adamycoding/zombietowerdf/pull/18), Nov. 3 |
| [MH2D-21](https://russojonathyn.atlassian.net/browse/MH2D-21) | MOAB-style Mega Boss | Adam | Done | [PR #20](https://github.com/adamycoding/zombietowerdf/pull/20), Nov. 12 |
| [MH2D-109](https://russojonathyn.atlassian.net/browse/MH2D-109) | Local Save and Load | Adam | Done | [PR #23](https://github.com/adamycoding/zombietowerdf/pull/23), Dec. 1 |
| [MH2D-33](https://russojonathyn.atlassian.net/browse/MH2D-33) | Cloud Save / Cross-device Progress Sync | Adam | Done | [PR #23](https://github.com/adamycoding/zombietowerdf/pull/23), Dec. 1 |
| [MH2D-111](https://russojonathyn.atlassian.net/browse/MH2D-111) | Gameplay Analytics | Adam | Done | [PR #23](https://github.com/adamycoding/zombietowerdf/pull/23), Dec. 1 |
| [MH2D-112](https://russojonathyn.atlassian.net/browse/MH2D-112) | Crash Reporting | Adam | Done | [PR #23](https://github.com/adamycoding/zombietowerdf/pull/23), Dec. 1 |

## Contributions

### Round-Based Difficulty Curve

I increased enemy counts and reduced the time between spawns as players progressed, so later waves put more pressure on their defenses.

### Enemy Type Variety

I added runner and brute zombies with different stats and behavior. Runners move faster, while brutes take more damage to defeat. Later waves mix these enemies with regular zombies.

### Mega Boss

I added a Mega Boss encounter every 10 waves. Each later boss encounter gets stronger as players advance.

### Local Save and Load

I added checkpoints that restore wave progress, money, base health, placed towers, and upgrades. If a player leaves during an active wave, they can replay that wave from its starting checkpoint.

### Cloud Save / Cross-device Progress Sync

I connected checkpoints to Cloud Firestore using the player’s Firebase account. Players can sign in on another device and load a saved checkpoint. Progress made offline syncs after reconnecting. [Save and sync commit](https://github.com/adamycoding/zombietowerdf/commit/b3e10f7)

### Gameplay Analytics

I recorded run starts, waves reached, wins and losses, and tower purchases, sales, and upgrades. Events include the current wave and money, and tower events include the tower type. I added a persistent Settings toggle so players can turn analytics on or off. [Analytics implementation commit](https://github.com/adamycoding/zombietowerdf/commit/5aa8abf)

### Crash Reporting

I integrated Firebase Crashlytics and configured Xcode to upload dSYM files during builds so crash reports can show readable function names. I also added a debug-only option to trigger a test crash. [Crash reporting implementation commit](https://github.com/adamycoding/zombietowerdf/commit/5aa8abf)

## Testing

- **Gameplay** — I manually checked round progression and enemy behavior in Xcode.
- **Save and sync** — I verified local restore after relaunch, cloud loading on a second iPhone simulator with the same account, and synchronization after reconnecting.
- **Analytics** — I verified event delivery in Firebase DebugView and checked that disabling analytics stopped new gameplay events and persisted after relaunch.
- **Crash reporting** — I triggered a deliberate crash with the Xcode debugger disconnected and relaunched the app to send the report to Crashlytics.
