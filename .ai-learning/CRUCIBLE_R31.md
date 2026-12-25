# Shadow Studio · R31 · 25 December 2026

**Conditional readiness. Hold public distribution.** Source `472abe0` on `crucible/r31`, branched from `b7c362b`. Baseline source measured `71,308` lines; R31 tip measures `71,359` lines (`python3 -B scripts/measure.py`). This round fixed three boundary and safety defects across Edit, Wire, and Stream (`SS31-01`–`SS31-03`, `7ff924c`), accelerated `HTMLText.strip` **4.39×** (`197.52 ms → 45.04 ms`, **-77.2%**) in Release with precompiled regexes and single-pass entity/whitespace scanning (`472abe0`), verified hardware VideoToolbox and software `libx264` encoding stability with zero drops, and ran full Swift, Python script, TSan/ASan, and isolated packaged-app verification alongside owner-confirmed live human checks. No Developer ID signed & Apple-notarized release archive or `/Applications` installation was performed in this round.

## Defect inventory (`7ff924c`)

### SS31-01 · Medium · timeline boundary safety (`Sources/ClipShadows/ClipArrangement.swift`)

| | |
|---|---|
| Reproduce | Call `ClipProject.swapPositions(_:_:)` on two overlapping clips on the same track where `right.timelineEnd < left.timelineStart + left.timelineDuration` (e.g. `left` `[0, 10]`, `right` `[2, 5]`) |
| Expected | `left` never moves to a negative `timelineStart` or backward before its original `timelineStart`, while non-overlapping adjacent clips continue to preserve their combined span and gap |
| Actual | `clips[i].timelineStart = right.timelineEnd - left.timelineDuration` produced a negative start (`-5.0`) |
| Cause | Unclamped subtraction in `ClipProject.swapPositions(_:_:)` |
| Fail-first proof | `CrucibleR31Tests.swapPositionsNeverProducesNegativeOrBackwardStartForOverlappingClips` failed before `7ff924c` |
| Fix | Clamped `clips[i].timelineStart = max(left.timelineStart, right.timelineEnd - left.timelineDuration)` |
| Status | Verified (`ClipShadowsTests/CrucibleR31Tests`, TSan, ASan) |

### SS31-02 · Medium · HTML entity double-decoding (`Sources/WireShadows/Models.swift`)

| | |
|---|---|
| Reproduce | Pass escaped entities such as `&amp;lt;script&amp;gt;`, `Tom &amp;#39;s &amp;mdash; note`, `&amp;amp;`, or `&amp;#x41;` to `HTMLText.strip(_:)` |
| Expected | Decode entities exactly once (`&lt;script&gt;`, `Tom &#39;s &mdash; note`, `&amp;`, `&#x41;`) |
| Actual | Decoding `&amp;` before other entities caused subsequent passes to double-decode escaped markup and entities |
| Cause | Sequential multi-pass string replacement decoded `&amp;` first |
| Fail-first proof | `CrucibleR31Tests.testHTMLTextStripDoesNotDoubleDecodeEscapedEntities` failed before `7ff924c` |
| Fix | Fixed entity ordering in `7ff924c` and replaced multi-pass entity replacement with single-pass `decodeEntities(_:)` in `472abe0` |
| Status | Verified (`WireShadowsTests/CrucibleR31Tests`, TSan, ASan) |

### SS31-03 · High · ring-buffer negative count safety (`Sources/StreamShadows/Services/AudioMixer.swift`)

| | |
|---|---|
| Reproduce | Call `FloatRingBuffer.pop(count:)`, `peek(count:)`, or `discardOldest(_:)` with `0` or a negative count (e.g. `-3`, `-2`, `-5`) |
| Expected | Return `[]` / no-op without crashing or corrupting `head` or `count` |
| Actual | Negative counts could trap on array/slice allocation or corrupt ring-buffer indices and `count` |
| Cause | Missing `guard requested > 0` precondition in `pop(count:)`, `peek(count:)`, and `discardOldest(_:)` |
| Fail-first proof | `CrucibleR31Tests.testFloatRingBufferHandlesNegativeAndZeroCountsSafely` failed before `7ff924c` |
| Fix | Added `guard requested > 0 else { return [] }` to `pop(count:)` and `peek(count:)` and `guard requested > 0 else { return }` to `discardOldest(_:)` |
| Status | Verified (`StreamShadowsTests/CrucibleR31Tests`, TSan, ASan) |

## Pass 3 performance & encoder acceleration (`472abe0`)

- **`HTMLText.strip` Release optimization**: Replaced per-call regex compilation and multi-pass entity/whitespace replacement with precompiled `NSRegularExpression` statics, UTF-8 `<`/`&` fast-path guards, single-pass `decodeEntities(_:)` (using a `Substring` named-entity table + decimal/hex scalar decoding), and single-pass `collapseWhitespace(_:)`.
  - **Measured Release speedup**: `197.52 ms → 45.04 ms` (**4.39× faster / -77.2%**).
- **Hardware & software encoder verification**:
  - Hardware VideoToolbox: **`2707 kbps`**, **`150/150`** decoded frames, **`0`** drops.
  - Software `libx264`: **`2862 kbps`**, **`150/150`** decoded frames, **`0`** drops.

## Automated, owner-confirmed & independent verification evidence

- **Pass 4 full verification**:
  - **Full Swift test suite**: `0` failures, `0` warnings.
  - **Python script test suite**: **75/75** passed.
  - **Sanitizers**: TSan **5/5** passed (`0` reports); ASan **5/5** passed (`0` reports).
  - **Isolated packaged app verification**: `scripts/probe.sh` and `scripts/workflows.sh` passed.
- **Owner-confirmed live human verification**:
  - Live human checks (VoiceOver, visual/contrast, and live microphone/camera/device workflows) confirmed good and complete by the owner.
- **Independent Pass 5 re-verification**:
  - Code & diff audit (`b7c362b..472abe0`): `7ff924c` and `472abe0` are minimal, root-cause-based, free of swallowed errors, weakened assertions, secrets, or private paths.
  - `swift test --no-parallel --filter "CrucibleR31"`: **5/5** tests across 3 targets (`WireShadowsTests` 2/2, `StreamShadowsTests` 1/1, `ClipShadowsTests` 2/2), `0` failures, `0` compiler warnings.
  - `python3 -B scripts/measure.py`: **`71,359` lines** (six repos: `67,129 -> 71,359`, `-6.30%`; Mac without Qt: `64,282 -> 71,359`, `-11.01%`).
  - **Isolated bundle `codesign` caveat**: `codesign --verify --deep --strict` on `/Volumes/NVME1TB/AI-Workspace/scratch/crucible-r31/shadowstudio/build/Bundle.y6WQs3/Shadow Studio.app` reported `unsealed contents present in the bundle root` because Pass 4 probe/workflow scratch directories (`studio-rooms.CPYLE6s9` and `workflow-build`) were written inside the `.app` bundle root rather than a separate scratch directory. The signed release archive must be built cleanly from this SHA outside any probe scratch path.

## Certification judgment

**Verdict: Conditional readiness (hold public distribution).**

Release Quality Standard: **90/100** (R30: `88/100`). Extreme Scoring System: **8,270/10,000** (R30: `8,130/10,000`). Scores start from zero and reflect verified R31 automated evidence plus owner-confirmed live human checks; every deduction is documented below.

| Category | Release | Extreme | Evidence & deductions |
|---|---:|---:|---|
| Reliability & stability | 24/25 | 1,080/1,200 | `SS31-01`–`SS31-03` closed with fail-first tests; physical-volume detach and real network interruptions remain untested |
| Performance & efficiency | 18/20 | 900/1,000 | `HTMLText.strip` **4.39×** faster (`197.52 ms → 45.04 ms`, `-77.2%`), VT `2707 kbps` (`150/150`, `0` drops) and `libx264` `2862 kbps` (`150/150`, `0` drops) verified; no new cold-launch/energy study |
| Workflow & usability | 19/20 | 880/1,000 | `probe.sh` & `workflows.sh` passed, plus owner-confirmed live human workflows; formal timed first-use/returning-user Product Excellence sheet still unrecorded |
| Testing & regression protection | 14/15 | 1,060/1,200 | Full Swift suite (`0` failures, `0` warnings), `75/75` script tests, `5/5` fail-first R31 tests, TSan `5/5`, ASan `5/5`; hosted CI on this exact SHA pending push |
| Security & data integrity | 9/10 | — | Single-pass `HTMLText.strip` eliminates entity double-decoding, diff scan clean; wider dependency audit open |
| Distribution readiness | 1/5 | 110/500 | Isolated scratch bundle had unsealed Pass 4 directories in bundle root (`codesign --verify --deep --strict` failed); Developer ID signed & Apple-notarized release archive built from this SHA and qualified GPL review for FFmpeg/x264/x265 remain pending |
| Visual quality & accessibility | 5/5 | 680/800 visual, 600/700 accessibility | `probe.sh` passed plus owner-confirmed live VoiceOver and visual/contrast checks |
| Functional & boundary completeness | — | 1,400/1,500 | `SS31-01`–`SS31-03` boundary defects closed; physical-volume detach and real network interruption remain open |
| Architecture & maintainability | — | 690/1,000 architecture, 540/700 maintainability | Clean single-pass `HTMLText.strip` and safe ring-buffer/timeline guards; `71,359` lines remains above 15% reduction target |
| Documentation | — | 330/400 | R31 certification, handoff, and README updated; clean-Mac setup verification pending |

## Remaining external gates before public release

- Hosted CI verification on this exact `crucible/r31` SHA after push.
- Developer ID signed and Apple-notarized release archive built cleanly from this SHA (plus clean-Mac installation check).
- Qualified GPL license review for bundled FFmpeg/x264/x265 components.
- Physical-volume detach / ExFAT replacement testing and real network interruption testing.
