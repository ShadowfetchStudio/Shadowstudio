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
