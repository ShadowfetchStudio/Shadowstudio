# Shadow Studio · 25 December 2026 · source and scope

The last [written Crucible report](../.ai-learning/CRUCIBLE_R31.md) is R31, 90/100 conditional on a separate rubric. R32 left an executable probe record in `scratch/crucible-r32/shadowstudio/probe/probe.8N5RIc/log` and release build 24 at ac2999f. Main is one verifier change later. In [GitHub Actions](https://github.com/ShadowfetchStudio/Shadowstudio/actions/runs/51786439165) rooms passed. The [Mac job](https://github.com/ShadowfetchStudio/Shadowstudio/actions/runs/51786439165/job/160097552935) failed with signal 11 during a ClipShadows sample read and the packaged checker could not import wave. The hosted environment ran macOS 27.0.1.

The published archive `Shadowstudio-0.1.0-24.zip` matched both the posted SHA-256 and GitHub asset digest `fd3f18aa2d5b227aa02d1d1cf339fcb47d945f876d572101a8d03bc44493e8a7`. Deep strict code-signature verification passed for team MJ53Q33F9P. These checks identify the downloaded original only. The candidate is local. No update, installation over a user copy, external submission or publication took place.

## Review of 25 December 2026

Both the checked-out main branch and GitHub resolved to [6d3c8c94](https://github.com/ShadowfetchStudio/Shadowstudio/commit/6d3c8c94c96d0c86161ce7789e9f9c0bc30a09a4). [Latest CI](https://github.com/ShadowfetchStudio/Shadowstudio/actions/runs/51786439165) and [release](https://github.com/ShadowfetchStudio/Shadowstudio/releases/tag/v0.1.0-24) checked separately. Published v0.1.0-24 at ac2999f. Local inspection on macOS 27.3.1 arm64 with Swift 6.4. Package minimum macOS 15. Fresh git worktree review/board-dec25. Original main was clean. No changes to older worktrees including the paused ShadowCode notes. No open GitHub PRs when checked.

One Mac shell with six independently owned tools for news, capture, voice, import, editing and streaming. Intentional transfers via Workspace. Swift 6, AppKit/SwiftUI, AVFoundation, SQLite, libcurl, locked Python engine, PyInstaller, Chromium and an external FFmpeg dependency.

**Inventory** of 695 tracked paths at baseline. Top-level counts include Sources 268, Tests 203, scripts 43, Engine 42, Resources 29, docs 29, .ai-learning 27, Licenses 22, Shadowfetch-Review 22, .github 1, .gitignore 1, AGENTS.md 1. Main file types include .swift 474, .md 68, .py 67, .png 28, .txt 26, .sh 13, other 4, .json 2, .entitlements 2, .yml 1, .spec 1, .toml 1. Counts cover the tree. Individual review coverage appears in reports 02–12.

**Reproduction.** From root run swift test --no-parallel, scripts/measure.py, script and engine unittests, CONFIGURATION=debug scripts/build.sh, scripts/probe.sh, scripts/workflows.sh and scripts/verify-engine.py on a disposable copy. Synthetic inputs and no publishing. Environment and execution counts in 14 and 16. Workspace home, temp, data and caches under scratch/board25/ss. No user accounts, real secrets, external broadcasts, installations or publishing.

**Acceptance criteria set at discovery.** Follow Board v1.0. All ten domains at least 95, weighted score at least 97, chair at least 97. No P0–P2 left. All builds, tests, workflow, accessibility, privacy and performance gates require evidence for this candidate. Preserve the prior register and keep unverified changes open. Require lossless edits and cancellation, bounded media operations, new and returning transfers, offline package validation with speech and silence, and all room probes. Verify supported media tools on a clean Mac.

---

## Earlier board record

# Project overview · Shadow Studio

Review Board baseline: commit 7e8ded5 (application code b14c0a5, build 24). Branch `review/board-1`. Started 22 December 2026.

**Purpose.** Six creative tools in one native Mac app: Capture, Import, Wire (news), Voice, Edit and Stream. Audience: independent creators who record, edit and broadcast. Developer preview.

| Area | Facts |
|---|---|
| Platform | macOS 15 or later, Apple silicon. SwiftUI and AppKit |
| Code | About 59,600 lines of Swift in `Sources`, 29,500 in tests, plus the Python Import engine |
| Modules | SnapShadows (Capture), VideoShadows* (Import), WireShadows, VoiceShadows, ClipShadows (Edit), StreamShadows, StudioKit (shared file safety), Shadowstudio (host app) |
| Dependencies | System frameworks, libcurl, sqlite3. External FFmpeg and ffprobe. Bundled PyInstaller engine |
| Build | `scripts/build.sh`, release packaging in a separate local repository |
| Tests | `swift test --no-parallel`, `scripts/probe.sh`, `workflows.sh`, `verify-*.sh` |
| CI | `.github/workflows` on an Xcode 27 runner |

**Features.** Screen capture and recording, download queue, news desk, recording/transcription/speech generation, timeline editing/captions/export, scenes/mixing/multistream broadcasting, and transfers into Edit.

## Acceptance criteria

The board's release requirements apply to everything that can be checked here: every reviewer at least 95, weighted score at least 97, no open P0, P1 or P2, builds and tests pass, and no release-critical check outstanding. Each reviewer fixes weighted criteria before corrections begin and keeps them for later rounds.

## Out of scope, by the owner's decision of 22 December 2026

Real microphones and cameras, live broadcasts, paid providers and agent accounts, a clean second Mac, older Macs, physical drive removal, power loss, spoken VoiceOver review by a person, and first-time human users.

These could not be run here, so they carry no weight, cost no points and do not block the verdict. The verdict says nothing about them. Defects that can be shown in code, fixtures or rendered images still count, whichever area they touch.
