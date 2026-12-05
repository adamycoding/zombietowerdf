# Sprint 5 GitHub Report — Adam

- **Repository** — [adamycoding/zombietowerdf](https://github.com/adamycoding/zombietowerdf)
- **Project** — Zombie Tower Defense for iOS
- **GitHub username** — `adamycoding`
- **Activity covered** — November 3–December 1, 2026

## Merged PRs

**Search used** — `repo:adamycoding/zombietowerdf is:pr is:merged merged:2026-11-03..2026-12-05`

| PR title | PR link | Author | Reviewers | Merge date |
|---|---|---|---|---|
| Adam’s gameplay changes for waves, enemy types, and tower upgrades | [#18](https://github.com/adamycoding/zombietowerdf/pull/18) | `jonathynrusso` | No submitted reviews | 2026-11-03 |
| Boss intervals waves | [#20](https://github.com/adamycoding/zombietowerdf/pull/20) | `adamycoding` | `jonathynrusso` | 2026-11-12 |
| Remote config | [#23](https://github.com/adamycoding/zombietowerdf/pull/23) | `jonathynrusso` | `adamycoding` | 2026-12-01 |

PR #18 integrated the gameplay files I submitted. I authored PR #20 for the Mega Boss waves. I reviewed and merged PR #23, which brought my save, analytics, and crash reporting commits into `main` alongside the remote config changes.

## Commit Activity

- **Total** — 10 non-merge commits under my name on `main` during the reported period.
- **Date range of my commits** — November 3–29, 2026.
- **Integration commit** — My earlier gameplay changes also entered `main` through [`d10bdc8`](https://github.com/adamycoding/zombietowerdf/commit/d10bdc8), credited to the teammate who committed the files I submitted.

### Adam (`adamycoding`)

| Date | Commit | Message |
|---|---|---|
| 2026-11-03 | [`333cf27`](https://github.com/adamycoding/zombietowerdf/commit/333cf27) | update |
| 2026-11-03 | [`8f35cd5`](https://github.com/adamycoding/zombietowerdf/commit/8f35cd5) | new commit |
| 2026-11-03 | [`805f6c0`](https://github.com/adamycoding/zombietowerdf/commit/805f6c0) | Add files via upload |
| 2026-11-12 | [`bebafa9`](https://github.com/adamycoding/zombietowerdf/commit/bebafa9) | update boss rounds every 10 levels |
| 2026-11-29 | [`b3e10f7`](https://github.com/adamycoding/zombietowerdf/commit/b3e10f7) | Local Save and Load, Cloud Save/ Cross Device Sync |
| 2026-11-29 | [`5aa8abf`](https://github.com/adamycoding/zombietowerdf/commit/5aa8abf) | Crash report, Game Analytics |

## Work by Jira Ticket
- **MH2D-21 — Mega Boss.** Added a Mega Boss encounter every 10 waves, with stronger bosses at later milestones.
- **MH2D-109 — Local Save and Load.** Added local checkpoints that restore wave progress, money, base health, towers, and upgrades.
- **MH2D-33 — Cloud Save / Cross-device Sync.** Added account-based Firestore saves and verified cross-device loading and offline synchronization using iPhone simulators.
- **MH2D-111 — Gameplay Analytics.** Logged run, wave, and tower events with the current wave and money. Added a persistent Settings toggle and verified event delivery in Firebase DebugView.
- **MH2D-112 — Crash Reporting.** Integrated Firebase Crashlytics, configured build-time dSYM uploads for readable stack traces, and verified the debug test crash.
