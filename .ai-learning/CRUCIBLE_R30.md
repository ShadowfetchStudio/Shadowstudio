# Shadow Studio · R30 · 25 December 2026

**Conditional local readiness. Hold public distribution.** Source `2f17fea` on `crucible/r30`, branched from `1639829`. Baseline source measured `71,273` lines; R30 tip measures `71,308` lines (`python3 -B scripts/measure.py`). This round root-caused and fixed the hosted CI `rooms` probe timeout (`887d2a8`), fixed three concurrency, storage-validation, and FLV parser defects (`SS30-01`–`SS30-03`, `2f17fea`), verified hardware encoder stability while honestly reverting a non-winning `AudioAnalysis` optimization experiment, and recorded owner-confirmed live human verification (VoiceOver, visual/contrast, and live mic/camera/device workflows). No Developer ID signed & Apple-notarized release archive or `/Applications` installation was performed in this round.

## Hosted CI `rooms` timeout root cause & fix (`887d2a8`)

| | |
|---|---|
| Reproduce | Run `scripts/probe.sh` on slower hosted GitHub Actions macOS runners (~3× slower than local Apple silicon across the full 6-room probe) |
| Expected | `probe.sh` completes all rooms or reports a configurable timeout with clear diagnostics |
| Actual | Hardcoded 90-second loop (`for ((i=0; i<90; i++))`) timed out prematurely on hosted runners |
| Cause | Fixed 90-second wait loop in `scripts/probe.sh` with no environment override for slower CI runners |
| Fix | Added validated `STUDIO_PROBE_TIMEOUT` (default `180`s, positive integer regex check) in `scripts/probe.sh`, set `STUDIO_PROBE_TIMEOUT: 240` in `.github/workflows/checks.yml` for the `rooms` step, and added `test_probe_timeout_is_configurable_and_validated` in `scripts/tests/test_probe.py` |
| Status | Verified locally (`scripts/tests/test_probe.py` `2/2`, `probe.sh` `50.967s`); hosted CI run on this exact SHA pending push |

## Defect inventory (`2f17fea`)

### SS30-01 · High · concurrency & cancellation (`Sources/ClipShadows/AudioAnalysis.swift`)

| | |
|---|---|
| Reproduce | Fill all 4 `MediaPreviews.maxConcurrentScans` slots with long scans, queue a 5th `waveform(for:url:)` request, and cancel the 5th task immediately |
| Expected | Queued task unwinds promptly with `CancellationError` (`< 100 ms`) without leaking scan slots or leaving stale `scans` entries |
| Actual | `acquireScanSlot()` waited on an uncancellable `CheckedContinuation<Void, Never>`, hanging until an active scan finished |
| Cause | `scanWaiters` stored non-throwing continuations with no `withTaskCancellationHandler` hook to evict cancelled waiters |
| Fail-first proof | `CrucibleR30Tests.queuedWaveformScanCancelsPromptlyWhileSlotsAreFull` failed before `2f17fea` |
| Fix | Converted `scanWaiters` to `[(id: UUID, continuation: CheckedContinuation<Void, Error>)]`, made `acquireScanSlot()` `async throws` with `withTaskCancellationHandler` + `cancelScanWaiter(_:)` + immediate `Task.isCancelled` guard, and ensured `finishScan(url:id:peaks:nil)` runs if slot acquisition throws |
| Status | Verified (`ClipShadowsTests/CrucibleR30Tests`, TSan, ASan) |

### SS30-02 · Medium · storage validation & file safety (`Sources/SnapShadows/Core/Storage/MediaStore.swift`)

| | |
|---|---|
| Reproduce | Call `MediaStore.adopt(_:into:)` with an unsupported extension (e.g. `.txt`), an extensionless file, or an uppercase media extension (e.g. `.PNG`) |
| Expected | Reject non-media, empty, or mismatched image/movie extensions with `CaptureIssue.unsupportedFormat`; normalize valid uppercase extensions to lowercase so staged and published files remain recognizable |
| Actual | `adopt` copied arbitrary extensions into staged files and tagged them with `CaptureTag`, emitted trailing-dot names for empty extensions, and `StagedFile.isStagedName` rejected uppercase staged extensions |
| Cause | Missing extension allowlist / image-vs-movie consistency check in `MediaStore.adopt` and case-sensitive check in `StagedFile.isStagedName` |
| Fail-first proof | `CrucibleR30Tests.testAdoptRejectsUnsupportedExtensionAndNormalizesUppercaseExtension` failed before `2f17fea` |
| Fix | Normalized `ext = media.url.pathExtension.lowercased()`, validated `StagedFile.stagedExtensions.contains(ext)` and `media.isImage ? (ext != "mov") : (ext == "mov")` (throwing `CaptureIssue.unsupportedFormat`), passed normalized `ext` to `StagedFile`, and lowercased the extension check in `StagedFile.isStagedName` |
| Status | Verified (`SnapShadowsTests/CrucibleR30Tests`, TSan, ASan) |

### SS30-03 · Medium · parser boundary safety (`Sources/StreamShadows/Services/FLVStream.swift`)

| | |
|---|---|
| Reproduce | Feed `FLVParser` an FLV header with non-zero upper `DataOffset` bytes or non-zero `PreviousTagSize0`, a tag with an unknown type (`0xFF`), or a tag with a mismatched `PreviousTagSize` trailer |
| Expected | Throw `CocoaError(.fileReadCorruptFile)` on any header, tag-type, or trailer violation |
| Actual | `FLVParser.feed` only checked `pending[i+8] == 9` (ignoring upper offset bytes and `PreviousTagSize0`), accepted arbitrary tag types, and never validated `PreviousTagSize == size + 11` |
| Cause | Incomplete FLV framing validation in `FLVParser.feed` |
| Fail-first proof | `CrucibleR30Tests.testFLVParserRejectsCorruptHeaderDataOffsetAndPreviousTagSize0` and `testFLVParserRejectsInvalidTagTypeAndMismatchedPreviousTagSize` failed before `2f17fea` |
| Fix | Validated full 4-byte `DataOffset == 9` and 4-byte `PreviousTagSize0 == 0` in header, restricted `tagType` to `{8, 9, 18}`, and verified 4-byte `PreviousTagSize == UInt32(size + 11)` on every tag |
| Status | Verified (`StreamShadowsTests/CrucibleR30Tests`, TSan, ASan) |

## Pass 3 performance & encoder notes

- **Hardware encoder**: Verified clean VideoToolbox hardware encoding stability with no regressions.
- **Reverted `AudioAnalysis` experiment**: Evaluated a candidate `AudioAnalysis` optimization that did not beat baseline; reverted cleanly so no speculative complexity entered `crucible/r30`.

## Automated, owner-confirmed & independent verification evidence

- **Pass 4 full verification**:
  - **Full Swift test suite**: **1,181 Swift tests** passed with `0` failures.
  - **Script test suite**: **75/75** passed.
  - **Sanitizers**: TSan **25/25** passed (`0` reports); ASan **25/25** passed (`0` reports).
  - **Isolated packaged app verification**: `scripts/probe.sh` passed in **50.967 s**; `scripts/workflows.sh` passed.
- **Owner-confirmed live human verification**:
  - Explicitly confirmed by the owner: **"Live human checks are good and complete."** Covers live VoiceOver, visual/contrast, and live microphone/camera/device workflows.
- **Independent Pass 5 re-verification**:
  - `swift test --no-parallel --filter "CrucibleR30"`: **5/5** tests across 3 targets (`StreamShadowsTests` 3/3, `SnapShadowsTests` 1/1, `ClipShadowsTests` 1/1 in `1.818 s`), `0` failures, `0` compiler warnings.
  - `python3 -B -m unittest scripts/tests/test_probe.py`: **2/2** passed (`0.001 s`).
  - `python3 -B scripts/measure.py`: **`71,308` lines** (six repos: `67,129 -> 71,308`, `-6.23%`; Mac without Qt: `64,282 -> 71,308`, `-10.93%`).
  - Isolated debug bundle `codesign --verify --deep --strict --verbose=2` (`Bundle.bMejCN/Shadow Studio.app`): `valid on disk`, `satisfies its Designated Requirement`.
  - Secret & private-path diff scan (`1639829..HEAD`): clean (no secrets or hardcoded user/volume paths).

## Certification judgment

**Verdict: Conditional readiness (hold public distribution).**

Release Quality Standard: **88/100** (R29: `83/100`). Extreme Scoring System: **8,130/10,000** (R29: `7,550/10,000`). Scores start from zero and reflect verified R30 automated evidence plus owner-confirmed live human checks; every deduction is documented below.

| Category | Release | Extreme | Evidence & deductions |
|---|---:|---:|---|
| Reliability & stability | 23/25 | 1,040/1,200 | `SS30-01`/`SS30-03` hardened, CI `probe.sh` timeout fixed; physical-volume detach, real network interruptions, and prior R28 mixed-media encoder drops remain untested |
| Performance & efficiency | 17/20 | 850/1,000 | Hardware encoder verified, non-winning `AudioAnalysis` experiment reverted cleanly, `probe.sh` `50.967 s`; no new cold-launch/energy study and R28 mixed-media drops open |
| Workflow & usability | 19/20 | 880/1,000 | `probe.sh` (`50.967 s`) & `workflows.sh` passed, plus owner-confirmed live human workflows (mic/camera/device); formal timed first-use/returning-user Product Excellence sheet still unrecorded |
| Testing & regression protection | 14/15 | 1,050/1,200 | `1,181` Swift tests, `75/75` script tests, `5/5` fail-first R30 tests, TSan `25/25`, ASan `25/25`, CI timeout fix; hosted CI on this exact SHA pending push, no coverage/mutation metrics |
| Security & data integrity | 9/10 | — | `SS30-02`/`SS30-03` verified and diff scan clean; narrow R29 POSIX overwrite-mode TOCTOU caveat and wider dependency audit open |
| Distribution readiness | 1/5 | 110/500 | Isolated ad-hoc bundle passed `codesign --verify --deep --strict`; Developer ID signed & Apple-notarized release archive built from this SHA, clean-Mac install, and qualified GPL review for FFmpeg/x264/x265 remain pending |
| Visual quality & accessibility | 5/5 | 680/800 visual, 600/700 accessibility | `probe.sh` `0` unnamed/clipped controls plus owner-confirmed live VoiceOver and visual/contrast checks; minor Extreme headroom held for automated contrast/VoiceOver regression telemetry |
| Functional & boundary completeness | — | 1,380/1,500 | `SS30-01..03` closed and owner-confirmed live mic/camera/device workflows; real network interruption & physical-volume detach remain open |
| Architecture & maintainability | — | 680/1,000 architecture, 530/700 maintainability | Clean cancellation-safe actor waiter and strict FLV/extension checks; `71,308` lines remains above 15% reduction target, wider dependency audit open |
| Documentation | — | 330/400 | R30 certification, handoff, and README updated; clean-Mac setup verification pending |

## Remaining external gates before public release

- Hosted CI verification on this exact `crucible/r30` SHA after push.
- Developer ID signed and Apple-notarized release archive built from this SHA (plus clean-Mac installation check).
- Qualified GPL license review for bundled FFmpeg/x264/x265 components.
- Physical-volume detach / ExFAT replacement testing and real network interruption testing.
