# Shadow Studio · R29 · 25 December 2026

**Conditional local readiness. Hold public distribution.** Source `aa2a1ae` on `crucible/r29`, branched from `734951a` (`review/board-1`). Baseline source measured `71,111` lines; R29 tip measures `71,273` lines (`python3 -B scripts/measure.py`). This round fixed four file-safety and parser-boundary defects (`SS29-01`–`SS29-04`) and accelerated `SubtitleFile.read` by **2.60×** on large WebVTT transcripts. No Developer ID release archive, notarization, or `/Applications` installation was performed in this round.

## Defect inventory

### SS29-01 · High · security & file safety (`Sources/WireShadows/SkillInstaller.swift`)

| | |
|---|---|
| Reproduce | Install `SKILL.md` into a fresh folder, over a symlinked target file (`overwrite: true`), or into a symlinked parent directory |
| Expected | Owner-only permissions (`0o600` file, `0o700` created folder); symlinks at the target file or parent directory rejected without modifying outside targets |
| Actual | `Data.write` wrote with default umask permissions (world-readable) and followed symlinks at the parent directory or target path |
| Cause | `SkillInstaller.install` used path-based `FileManager.createDirectory` and `Data.write(to:options:)` without `O_NOFOLLOW` or explicit POSIX mode |
| Fail-first proof | `CrucibleR29SkillInstallerTests.installUsesOwnerOnlyPermissionsAndRefusesSymlinks` failed before `45352ba` |
| Fix | Validates `isFileURL`, checks `lstat` on parent (`0o700` if created, refuses non-directory), opens `dirFD` with `O_DIRECTORY \| O_NOFOLLOW \| O_CLOEXEC`, verifies `fstatat(..., AT_SYMLINK_NOFOLLOW)` is `S_IFREG`, stages with `openat(..., O_CREAT \| O_EXCL \| O_NOFOLLOW, 0o600)` + `synchronize()`, and publishes via `renameatx_np` (`RENAME_EXCL` when `!overwrite`) |
| Status | Verified (`CrucibleR29SkillInstallerTests`, TSan, ASan). Residual POSIX caveat: when `overwrite: true`, a narrow TOCTOU window exists between the second `fstatat` and `renameatx_np(..., 0)` (rename replaces a racing symlink entry rather than following its target) |

### SS29-02 · Medium · data protection (`Sources/StudioKit/PrivateFile.swift`)

| | |
|---|---|
| Reproduce | Call `PrivateFile.preserve(as:)` with an extensionless backup name that collides, or with a backup URL in a different directory |
| Expected | Collision produces `"backup 2"` (no stray trailing dot); cross-directory backup URL throws `EXDEV` instead of silently writing into the source directory |
| Actual | Extensionless collisions produced `"backup 2."`; cross-directory URLs silently ignored the backup's parent directory and renamed into `self.directory` |
| Cause | `preserve(as:)` unconditionally concatenated `"." + backup.pathExtension` and passed `backup.lastPathComponent` to `renameatx_np(directory, ...)` without checking directory identity |
| Fail-first proof | `CrucibleR29PrivateFileTests.preserveWithoutExtensionAvoidsTrailingDotAndRejectsCrossDirectoryBackup` failed before `45352ba` |
| Fix | Compares `fstat(directory)` and `lstat(backup.deletingLastPathComponent())` device/inode (throws `POSIXError(.EXDEV)` on mismatch) and omits the dot when `backup.pathExtension.isEmpty` |
| Status | Verified (`CrucibleR29PrivateFileTests`, TSan, ASan) |

### SS29-03 · High · data integrity & file safety (`Sources/ClipShadows/ProjectLibrary.swift`)

| | |
|---|---|
| Reproduce | Call `ProjectLibrary.save(_:replacing:)` when `<uuid>.json.previous` is a symlink to an external file or when `revision.url` is swapped/non-regular |
| Expected | Refuse symlinked `.previous` backup and non-regular/swapped project target, leaving both the outside target and primary project untouched |
| Actual | `save` re-read `Data(contentsOf: revision.url)` by path instead of the locked descriptor and overwrote `.previous` without verifying `S_IFREG` |
| Cause | Missing `fstat`/`lstat` identity check on the locked `fd`, path-based re-read, and missing `lstat` regular-file check on `backupURL(revision.url)` |
| Fail-first proof | `CrucibleR29ProjectLibraryTests.saveRefusesSymlinkedBackupAndNonRegularTarget` failed before `45352ba` |
| Fix | Verifies `fstat(fd)` is `S_IFREG` and matches `lstat(revision.url.path)` (`st_dev`/`st_ino`), reads `currentBytes` from `fd` via `FileHandle(fileDescriptor:closeOnDealloc:false)`, and verifies `lstat(backup.path)` is `S_IFREG` (or `ENOENT`) before writing |
| Status | Verified (`CrucibleR29ProjectLibraryTests`, TSan, ASan) |

### SS29-04 · Medium · parser boundary safety (`Sources/VoiceShadows/TakeRecovery.swift`)

| | |
|---|---|
| Reproduce | Parse a malformed WAV whose `"fmt "` chunk declares `size < 16` (e.g. `4`) immediately followed by a `"data"` chunk |
| Expected | Throw `CocoaError(.fileReadCorruptFile)` |
| Actual | `WAVLayout` read 16 bytes past the `"fmt "` chunk boundary into the following `"data"` chunk and accepted arbitrary bytes as `frameBytes` (or risked zero `frameBytes`) |
| Cause | Missing bounds checks on chunk `size <= length - offset`, `fmt` chunk `size >= 16`, and `frameBytes > 0` |
| Fail-first proof | `CrucibleR29TakeRecoveryTests.truncatedFmtChunkIsRejected` failed before `45352ba` |
| Fix | Added `guard size <= length - offset`, `guard size >= 16`, and `guard frameBytes > 0`, throwing `CocoaError(.fileReadCorruptFile)` on violation |
| Status | Verified (`CrucibleR29TakeRecoveryTests`, TSan, ASan) |

## Performance & encoder benchmarks

| Benchmark | Before (`45352ba`) | After (`aa2a1ae`) | Delta |
|---|---:|---:|---:|
| `SubtitleFile.read` (5,000-cue WebVTT, Release median) | 44.36 ms | 17.04 ms (Pass 5 re-run: 16.99 ms) | **2.60× faster (-61.6%)** |
| Release VideoToolbox HW (`verify-encoder-rate.sh`) | — | `2718 kbps`, `150/150` frames, `0` drops, `1.00` share | Pass |
| Release `libx264` SW (`verify-encoder-rate.sh`) | — | `2862 kbps`, `150/150` frames, `0` drops, `0.97` share | Pass |

Optimization (`aa2a1ae`, `Sources/ClipShadows/SubtitleFile.swift`): switched line splitting to `[Substring]` with fast-path `\r` detection, replaced per-line Foundation `contains("-->")` with a UTF-8 byte scan, precompiled `NSRegularExpression` instances (`timingRegex`, `tagRegex`) with `<`/`{`/`&` byte guards, hoisted `namedEntities` to `static let`, and replaced string-splitting timestamp parsing with direct UTF-8 digit scanning.

## Automated & independent verification evidence

- **Full test suite**: **1,176 tests** — `1,129` passed, `47` skipped, `0` failed, `0` compiler warnings.
- **Independent Pass 5 re-verification**:
  - `swift test --no-parallel --filter "CrucibleR29"` (debug): `5/5` tests across 4 targets passed, `0` failures, `0` warnings.
  - `swift test -c release --no-parallel --filter "parseLargeVTTTranscript"`: Release build `0` warnings, median `16.99 ms` (`min 16.90 ms`, `max 17.23 ms`).
  - `python3 -B scripts/measure.py`: `71,273` lines (six repos: `67,129 -> 71,273`, `-6.17%`; Mac without Qt: `64,282 -> 71,273`, `-10.88%`).
  - Secret & private-path diff scan (`734951a..HEAD`): clean (no secrets or hardcoded user/volume paths).
  - Signing identity check (`security find-identity -v -p codesigning`): valid `Developer ID Application` identity present in keychain (`2` valid identities found).
  - Isolated debug bundle `codesign --verify --deep --strict --verbose=2`: `valid on disk`, `satisfies its Designated Requirement`.
- **Sanitizers**: TSan `32/32` passed (`0` reports); ASan `32/32` passed (`0` reports).
- **Isolated packaged app verification**: `bundle.py check` passed; `scripts/probe.sh` passed in `51.58 s` (Return to Edit median `92 ms`, `0` unnamed or clipped controls); `scripts/workflows.sh` passed (new project `1.040 s`, returning project `0.892 s`).

## Certification judgment

**Verdict: Conditional readiness (hold public distribution).**

Release Quality Standard: **83/100** (R28: `80/100`). Extreme Scoring System: **7,550/10,000** (R28: `7,320/10,000`). Scores start from zero and reflect verified R29 evidence only; every deduction is documented below.

| Category | Release | Extreme | Evidence & deductions |
|---|---:|---:|---|
| Reliability & stability | 22/25 | 990/1200 | SS29-02/03/04 hardened; physical-volume detach, real network interruptions, and prior R28 mixed-media encoder drops remain untested |
| Performance & efficiency | 17/20 | 850/1000 | `SubtitleFile.read` 2.60× speedup (`17.04`/`16.99 ms`), HW/SW `150/150` `0` drops, Return to Edit `92 ms`; no R29 cold-launch/energy study and R28 mixed-media drops open |
| Workflow & usability | 17/20 | 770/1000 | `probe.sh` (`51.58 s`) and `workflows.sh` (`1.040 s` new / `0.892 s` returning) passed; human first-use timing and live mic/camera session untested |
| Testing & regression protection | 13/15 | 1010/1200 | `1,176` tests (`1,129` passed, `47` skipped, `0` failed), fail-first R29 suite, TSan `32/32`, ASan `32/32`; hosted CI on this exact SHA pending push, no coverage/mutation metrics |
| Security & data integrity | 9/10 | — | SS29-01..04 verified; narrow POSIX overwrite-mode rename TOCTOU caveat and live credential migration / dependency audit open |
| Distribution readiness | 1/5 | 110/500 | Isolated ad-hoc bundle passed `bundle.py check` + `codesign`, Developer ID identity present; no Developer ID signed & Apple-notarized archive, no clean-Mac install, GPL FFmpeg/x264/x265 license review open |
| Visual quality & accessibility | 4/5 | 560/800 visual, 460/700 accessibility | `probe.sh` confirmed `0` unnamed/clipped controls across 6 rooms at both widths; human VoiceOver by ear and contrast audit pending |
| Functional & boundary completeness | — | 1290/1500 | SS29-01..04 closed; synthetic fixtures only, no live mic/camera or real network session |
| Architecture & maintainability | — | 670/1000 architecture, 520/700 maintainability | Clean fd-pinned POSIX publication and UTF-8 parser; `71,273` lines remains above 15% reduction target, wider dependency audit open |
| Documentation | — | 320/400 | R29 certification, handoff, and README updated; clean-Mac setup verification pending |

Product Excellence remains pending human first-use and returning-user timing.

## Remaining external & human gates before public release

- Hosted CI verification on this exact `crucible/r29` SHA after push.
- Developer ID signed and Apple-notarized release archive (`shadowfetch-release`) built from this SHA, plus clean-Mac installation check.
- Qualified GPL license review for bundled FFmpeg/x264/x265 components.
- Physical-volume detach / ExFAT replacement testing and real network interruption testing.
- Live human VoiceOver-by-ear, contrast, and real microphone/camera verification.
