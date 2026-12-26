# Shadow Studio · 25 December 2026 · CTO · Victoria Sterling

The second pass appears first. A reviewer’s checkpoint may predate final reruns. Record 16 contains the final execution results. The central disposition in 13 resolves duplicate reports and supersedes interim statuses.

# Victoria Sterling • CTO • second review • Shadow Studio

**SS-CTO-01 independently verified.** The board diff at `scripts/bundle.py:69–80` validates metadata shape, regular-file status, size and execute access before cache reuse. I ran the build fixture with empty executables, non-executable bytes, JSON null, malformed JSON and missing files. Explicit bad helpers stopped before Swift and default caches rebuilt. Both valid paths reused the helper. An explicit symlink was rejected. For clarity, the initial symlink row of `scratch/board25/second/cto-probes.log` removed the link before testing the default path. A separate run retaining the link triggered rebuilding and then stopped because the stub recreated the link target in place. Real PyInstaller symlink recovery is unverified. The packaged debug helper independently returned current with zero package problems. Logs `ss-scripts1` (80), `ss-engine1` (199), `ss-build1` and `ss-package` exited 0.

**Challenge to Hayes.** The original verifier failed before completing speech assertions. That establishes a verification defect only. A WAV conversion is unnecessary because `scripts/verify-engine.py:68–75,93–99` decodes float PCM on the host. `ss-verify1` confirms the packaged browser, speech in 97.2 seconds of input and silence rejection. It does not time transcription or test a complete model. Simulated disk pressure and the passing idempotent-stop case in `ss-sre-ui-final` do not establish real low-storage behavior or sanitizer coverage. The revised download label accurately describes manual installation. The dormant installer still lacks an end-to-end UI exercise.

**Remaining P3 diagnostic issue.** Independently rerunning `package_problems` directly at `scripts/bundle.py:190–203` with null, truncated JSON or a nonempty array for packages still raises AttributeError or JSONDecodeError. The build cache path is fixed. For a damaged existing bundle, return an explicit invalid metadata diagnostic and test these three cases. No invalid bundle passed.

**Revised 91/100, up from 83.** Module ownership 23/25 and migration and scale 16/20 unchanged. Dependencies 19/20 (+1 for packaged imports), build integrity 19/20 (+4 for cache and bundle checks), operational evidence 14/15 (+3 for script, engine and packaged probes). **VERIFICATION INCOMPLETE.** Full Swift, oldest-OS migration, live media hardware and signed distribution checks were not all verified here.

### 25 December 2026 • SS25-15 independently verified

**Pass.** The earlier P3 diagnostic issue is closed. I reviewed `scripts/bundle.py:69–88,198–213,245–251` and reran six focused repository tests successfully. My separate scratch fixture rejected 12 malformed records without exceptions, including null, arrays and invalid dictionaries bearing the correct source digest. Each produced one metadata diagnostic while retaining both independent missing-license errors. A valid locked record passed once both notices were restored. An incorrect version failed the final lock check. Evidence is in `scratch/board25/second/ss-01-metadata.log`. The CTO score remains **91/100**. This correction does not change the outstanding release checks.

## Independent intake

# Victoria Sterling • CTO • Shadow Studio • initial review

1. **Summary.** Retain the separate room targets and explicit workspace transfers. Fix the Import helper cache check so an interrupted build can recover early.
2. **Initial score 83/100.** Module ownership 23/25 for independent targets and a shared workspace. Migration and scale 16/20 for explicit library error handling with runtime recovery pending. Platform and dependencies 18/20 for Swift and Python constraints with machine-specific media tools. Build integrity 15/20 for detailed final checks with a broken cache preflight. Operational evidence 11/15 for CI probes and isolated debug setup without current signed results. Same five criteria apply on retest.
3. **Inspected.** Clean main `6d3c8c94`, Mac package, room ownership, Import migration, Python environment, engine reuse, packaging and CI.
4. **Evidence.** `Package.swift:5-31` defines one executable and room-level tests. `Sources/Shadowstudio/Workspace.swift:13-55` owns room state and defers unused controllers. `Engine/videoshadows/bridge.py:419-440` reports migration failure and retains a recovery path. `Engine/environment.py:46-58` checks arm64, Python and both locks. `scripts/build.sh:27-35` isolates debug identity. `.github/workflows/checks.yml:23-68,97-108` defines media checks and a packaged room probe.
5. **Confirmed SS-CTO-01 · P2 · build recovery.** Ran `scripts/tests/test_engine_reuse.py`'s EngineReuseTests fixture in scratch. Build once, truncate the cached videoshadows-engine to zero bytes, chmod 0644, keep metadata intact and build again. The first invocation logged rebuilt. The second reached the Swift stub without a rebuild. `scripts/bundle.py:69-74` treats any regular file with matching source metadata as current. `scripts/build.sh:9-20` therefore skips recovery despite `scripts/build-engine.sh:38` requiring an executable. A broken cache can repeatedly waste compilation and packaging work. Final signing checks at `scripts/bundle.py:313-340` are separate. No faulty shipped app demonstrated.
6. **Concerns to verify.** A non-empty executable can still be incomplete. Measure the need for stronger content checks before adding them. A separate scratch probe with JSON null metadata raised AttributeError in both engine_is_current and package_problems at `scripts/bundle.py:74,189` instead of reporting invalid metadata.
7. **Correction.** Check nonzero size and executable access, handle unreadable or malformed metadata as invalid, and preserve the policy of rebuilding default caches while rejecting explicitly selected bad helpers.
8. **Required tests.** Exercise empty executable, valid bytes without execute permission, invalid metadata and valid reuse with both default and explicit ENGINE_DIST. Require recovery or rejection before Swift as appropriate. Repeat packaged engine verification, room probe, upgrade and rollback.
9. **Coverage.** Source review and isolated fixture probes only. No real Python helper build, full suite, media hardware, oldest-OS run, hosted results, notarized archive or migration replay verified here.
10. **Initial recommendation.** VERIFICATION INCOMPLETE. Hold release while the P2 and deployment checks remain open.

---

## Earlier board record

# Reviewer 01 · Chief Technology Officer · Shadow Studio

Reviewer: Victoria Sterling. Round 1, independent, read-only. Baseline 7e8ded5 (application code b14c0a5, build 24).

## 1. Executive summary

Six rooms in one app, kept in separate modules, is a reasonable design. The rooms do not import each other, and only the app shell joins them.

The bundled Python engine carries the risk. It is 575 MB of a 616 MB app. Its unit tests stayed in another repository, and releases are built from that project's development environment. The shipped notices are wrong as a result. They list Qt components that are not in the app and omit x264 and x265, which are.

Test bundles are also signed differently from released ones. That difference hid a missing microphone and camera permission until build 24.

**Would I stake my reputation on this architecture? On the room structure, yes. On the engine supply chain and release process, no.**

**Score: 63/100. Recommendation: reject.**

## 2. Scoring criteria (locked) and initial score

| # | Criterion | Weight | Score | Reason |
|---|---|---:|---:|---|
| 1 | Architecture, boundaries and technical decisions | 20 | 15 | Isolated rooms. Two languages, several stores and a large engine to carry |
| 2 | Data formats and migration readiness | 15 | 10 | Edit projects are versioned and guarded. Voice, Import and Stream data are not |
| 3 | Dependencies, pins and license obligations | 15 | 7 | Hashed Python lock that releases never check. Notices are inaccurate |
| 4 | Build and release reproducibility | 15 | 8 | Receipts and clean-tree checks. The engine depends on an unrecorded environment |
| 5 | Platform and toolchain compatibility | 15 | 10 | Every binary targets macOS 15 or earlier. The linked SDK is accidental and unchecked |
| 6 | Maintainability and five-year sustainability | 10 | 6 | About 29,500 lines of Swift tests. Engine unit tests are absent, one module is outside Swift 6 mode |
| 7 | Engineering and release documentation | 10 | 7 | Thorough README and guide. Engine packaging is described incompletely |
| | **Total** | **100** | **63** | |

The owner removed checks that need older Macs or a second Mac. Criteria 4 and 5 now cover only what can be built, inspected or traced here. Their weights did not change, and nothing was deducted for the absence of a macOS 15 run.

## 3. Areas inspected

Package manifest, module dependencies, storage in Edit, Voice, Wire, Stream and Import, engine source, lock and packaging, build scripts, Info.plist, entitlements, CI, README and guide. I also read the separate local release tool and its receipts.

## 4. Evidence collected

- Extracted notarized builds 23 and 24 to scratch without launching them. Read their signatures, entitlements, load commands, engine contents and notices.
- Checked the minimum macOS of all 146 Mach-O files in build 24. None is above 15.0.
- Loaded the bundled `libavcodec` in a separate process and read its license string and linked libraries.
- Opened a disposable Import database marked schema 99 with the current engine code.
- Compiled the Voice library types on their own and round-tripped a file with extra fields.
- Built a one-file Swift package with both SwiftPM build systems, and measured AppKit controls under each SDK stamp.
- Compared the engine lock with the environment used for releases. Locked versions match today.
- Ran 24 focused release, shared-kit and portability tests myself. All passed. The full suite was run by the coordinator on the same commit, and I read only its summary.

## 5. Confirmed deficiencies

| ID | Severity | Category | Location | Defect |
|---|---|---|---|---|
| CTO-S1 | P2 | Platform | `scripts/build.sh:12-13` | App is stamped with SDK 15.0, which selects compatibility appearance on newer macOS |
| CTO-S2 | P2 | Licensing | `Engine/third_party.py`, `Engine/packaging/engine.spec:3` | x264, x265 and FFmpeg ship in the app without notices |
| CTO-S3 | P2 | Supply chain | `scripts/build-engine.sh:8-18`, `README.md` build steps, release tool `build.sh` | Release engine comes from another project's environment, unchecked against the lock |
| CTO-S4 | P2 | Release | `scripts/build.sh:33`, `.github/workflows/checks.yml` | Tested bundles lack the hardened runtime and entitlements, and CI builds no bundle |
| CTO-S5 | P2 | Testing | `Engine/pyproject.toml:25` | The 4,729-line engine has no Python unit tests in this repository |
| CTO-S6 | P3 | Data | `Engine/videoshadows/storage.py:99`, `Sources/VoiceShadows/WorkspaceStore.swift:1191`, `Sources/StreamShadows/ViewModels/StreamViewModel.swift:1473` | Three stores do not protect data from a newer build |
| CTO-S7 | P3 | CI | `.github/workflows/checks.yml:13-14` | Actions and FFmpeg are not pinned |

### CTO-S1 · Accidental linked SDK

- **Evidence.** Builds 23 and 24 and the fresh baseline build report `minos 15.0, sdk 15.0`, although the toolchain uses the 27 SDK. A one-file package gives 15.0 with SwiftPM's default build system and 27.0 with the native one.
- **Reproduce.** Run `vtool -show-build` on the app's executable.
- **Expected and actual.** The stamp should be the compile SDK or a recorded choice. It is the deployment target, with no check.
- **Impact.** macOS uses the value to choose appearance rules. The same probe measured a title bar and toolbar of 66 points with 27.0 and 52 with 15.0, and controls changed size. Studio also requests Liquid Glass on macOS 26 in several views while standard controls follow the older rules.
- **Root cause.** The default build system in Swift 6.4. I did not trace it further.
- **Correction.** Set the linker's platform version explicitly and fail on a mismatch, or record and assert 15.0. Moving to 27 needs a visual pass of all six rooms.
- **Regression test.** Assert the stamp on the finished bundle.

### CTO-S2 · Media libraries without notices

- **Evidence.** Build 24's engine contains FFmpeg libraries, `libx264` and `libx265`, brought in by PyAV. `libavcodec` links both encoders and reports "LGPL version 3 or later". The PyAV notice folder holds only its BSD text, and no notice mentions x264 or x265. Both projects are published under the GPL unless licensed commercially. The notice index also has no license text for tqdm, flatbuffers, tokenizers and ctranslate2.
- **Reproduce.** List `engine/_internal/av/.dylibs`, then search the notices for x264.
- **Expected.** Notices name each library and meet its terms.
- **Actual.** They do not. `engine.spec` says FFmpeg "stays an external dependency", which is true only of the command-line tool.
- **Impact.** Public distribution may breach these licenses. The effect on an MIT-licensed app needs a qualified license review, which I have not done.
- **Root cause.** The collector copies files named in Python package metadata and never looks at bundled native libraries.
- **Correction.** Decide whether PyAV is needed. If so, use a build without the GPL encoders or meet their terms. Generate notices from the finished bundle.
- **Regression test.** Fail packaging when a native library has no approved notice entry.

### CTO-S3 · Uncontrolled engine environment

- **Evidence.** The release tool falls back to the original VideoShadows project's environment. Build 24 carries that project's metadata, which requires PySide6. The notice index lists PySide6 and shiboken6, though neither ships. The bundle also contains `setuptools` and `tomli`, which are not in the lock. No script compares the environment with the lock, and README installs PyInstaller without a version.
- **Reproduce.** Read the engine's `videoshadows-3.0.0.dist-info/METADATA` and `THIRD-PARTY-NOTICES/INDEX.json` in build 24.
- **Expected.** A release uses a clean environment made from this repository's lock.
- **Actual.** Locked versions match only because nobody has changed the other environment.
- **Impact.** An upgrade in a retired project could change what Studio ships, and the receipt would not show it.
- **Root cause.** The engine was moved into Studio without its build environment.
- **Correction.** Create the environment from the lock for each release, pin and hash PyInstaller, and record the installed set in the receipt.
- **Regression test.** Change one package version and require the engine build to fail.

### CTO-S4 · Tested bundles differ from shipped bundles

- **Evidence.** `scripts/build.sh` signs without the hardened runtime or `Resources/Shadowstudio.entitlements`. The separate release tool applies them. Packaged probes use the development bundle, and CI never calls `build.sh`. Notarized build 23 has no entitlements. Build 24 has the audio and camera keys.
- **Reproduce.** Run `codesign -d --entitlements -` on both builds, then read the signing line in `build.sh`.
- **Expected.** Packaged tests run under the restrictions customers get.
- **Actual.** They run without them.
- **Impact.** The specific fault is fixed, and `ReleaseTests` now checks the entitlement file. Another fault that affects only signed builds could escape the same way.
- **Root cause.** Signing rules live outside the product repository.
- **Correction.** Apply the runtime flag and entitlements to ad hoc bundles too, and build one in CI.
- **Regression test.** Verify the flags and entitlements on the bundle, then start its engine and complete the handshake.

### CTO-S5 · Engine unit tests left behind

- **Evidence.** `pyproject.toml` points pytest at `tests`, which does not exist. The original project has 128 test functions, and its engine files match these today. Studio's Swift tests do exercise the bridge, so coverage is not zero.
- **Reproduce.** Search the repository for `test_*.py`.
- **Expected and actual.** Code should carry its tests. This copy does not, and CI runs none.
- **Impact.** Queue, recovery and storage logic can change here without a direct regression test.
- **Root cause.** The engine source was copied without its tests.
- **Correction and test.** Bring over the tests that apply, drop the Qt ones and run them in CI.

### CTO-S6 · No protection from newer data

- **Evidence.** The Import engine checks only for schemas below 27. It opened and wrote to a database marked 99. Voice's `library.json` has no version. A file with a version field and an extra field lost both after one decode and encode. Stream decodes its profiles as one list, so one unknown value drops the whole list in memory, and the next change saves over it. The Stream case is a code trace.
- **Expected.** An older build refuses or preserves newer data, as Edit projects and Voice drafts already do.
- **Actual.** It can change or drop it.
- **Impact.** This matters when a user returns to an earlier build. No newer format exists today, so there is no current loss.
- **Root cause.** Each room kept its own storage rules after the merge.
- **Correction.** Version and refuse newer files in Voice and Import. Decode Stream profiles one at a time and keep unreadable entries.
- **Regression test.** Open a newer fixture in each store and compare its bytes afterwards.

### CTO-S7 · Unpinned CI inputs

- **Evidence.** The workflow uses `actions/checkout@v5` and `actions/setup-python@v6`, and installs Homebrew's current FFmpeg. ShadowCode pins its actions by commit.
- **Expected and actual.** The same commit should be tested with the same tools. These can change between runs.
- **Impact.** A moved tag runs unreviewed code. An FFmpeg update can change media results with no source change.
- **Root cause.** The two products do not share a CI standard.
- **Correction.** Pin the actions by commit and record the FFmpeg version.
- **Regression test.** Reject unpinned actions with a small check.

## 6. Concerns needing verification

- **GPL obligations.** This is my largest open question. The libraries are present and unlisted. Whether they can ship with this app at all depends on a license review.
- **Swift 5 mode in Wire.** It is the only module outside Swift 6 mode and has 13 `@unchecked Sendable` uses. I found no resulting race.
- **External FFmpeg.** Stream depends on the user's own FFmpeg. I did not find a defined range of supported versions.
- **Bundled Chromium.** It ages between releases and has no separate update path.

## 7. Preferences and P4 enhancements

- Check how often Import needs the bundled browser. Its Playwright folder is 365 MB.
- Drop the 15% source reduction target. It rewards line count and competes with safety work.
- Stop using the original repositories as build inputs. Keep them as history.
- Split `RTMPStreamer`, `StreamViewModel` and the Voice `WorkspaceStore` along existing seams when they next change.

## 8. Required tests

1. Linked SDK, runtime flags and entitlements on the finished bundle.
2. Engine build from a clean locked environment, with a failing mismatch case.
3. Notice inventory generated from bundled native libraries.
4. Python engine tests in CI.
5. Newer-format fixtures for Voice, Import and Stream.

## 9. Unverified areas

Live window appearance under each SDK stamp, hosted CI state, a full license review and live operation of the packaged engine.

**Out of scope by the owner's decision:** real microphones and cameras, live broadcasts, paid providers and agent accounts, a clean second Mac, older Macs, drive removal, power loss, spoken VoiceOver review and first-time users.

## 10. Initial release recommendation

**Reject at 63.** The minimum is 95. Five P2 items are open. CTO-S2 and CTO-S3 should block any public distribution. The room architecture can stay as it is.

## Round 2

Reviewed at 41acb81 on the merged branch. The criteria and weights are unchanged.

### Score: 85/100 (Round 1: 63)

| # | Criterion | Weight | Round 1 | Round 2 |
|---|---|---:|---:|---:|
| 1 | Architecture, boundaries and technical decisions | 20 | 15 | 18 |
| 2 | Data formats and migration readiness | 15 | 10 | 14 |
| 3 | Dependencies, pins and license obligations | 15 | 7 | 10 |
| 4 | Build and release reproducibility | 15 | 8 | 11 |
| 5 | Platform and toolchain compatibility | 15 | 10 | 14 |
| 6 | Maintainability and five-year sustainability | 10 | 6 | 9 |
| 7 | Engineering and release documentation | 10 | 7 | 9 |
| | **Total** | **100** | **63** | **85** |

### What I checked

- **My Round 1 findings.** CTO-S1, S5, S6 and S7 are fixed. CTO-S4 is fixed in the repository. CTO-S2 and S3 are partly fixed.
- **Tests I ran.** All 29 script tests, 38 engine storage, migration and restore tests, and the focused Swift tests for resampling, saved lists, Voice's index, setup, release identity and Wire backup passed.
- **The packaged engine.** Speech detection works inside it. The unused 35 MB library is gone, and the bundle check fails when I put it back.
- **The merged app.** It passes the new check for signature, entitlements, design version, package record and notices. The false PySide6 entries are gone.

### Remaining deductions

| Criterion | Points | Reason |
|---|---:|---|
| 1 | 1 | The engine still carries FFmpeg with GPL encoders only to read audio for transcription |
| 1 | 1 | Studio, Wire (1.8.1) and the engine (3.0.0) still report three unrelated versions |
| 2 | 1 | Wire's story database has no format version and no refusal of newer data. By code trace, `StoryStore.swift:132-160`. No newer format exists today |
| 3 | 2 | The x264, x265 and FFmpeg license decision is open |
| 3 | 1 | License texts for SVT-AV1 and CTranslate2 are missing. The check reports them but passes |
| 3 | 2 | Voice packages are installed without hashes (SS-041) |
| 4 | 1 | CTO-S8, below |
| 4 | 1 | No engine has been built from a clean environment made from the lock. The one used matches by version only |
| 4 | 2 | The separate release tool does not run the new bundle check, still falls back to the retired project's environment and has no remote copy |
| 5 | 1 | The new CI steps, including the bundle build, have not run on GitHub |
| 6 | 1 | Wire remains outside Swift 6 mode, with 13 `@unchecked Sendable` uses |
| 7 | 1 | No page here describes the full release path, including notarization |
| | **15** | |

### New defect

**CTO-S8 · P3 · A build can package an old Import engine.** `scripts/build.sh:9-11`, `scripts/bundle.py` (`package_problems`). This was also true in Round 1, and I missed it.

- **Evidence.** I changed the engine source in a copy of the repository, then ran `build.sh` with an engine built before the change. It continued without rebuilding the engine. The edited copy's bundle check then passed the app containing the old engine.
- **Reproduce.** Build once, edit any file in `Engine/videoshadows`, then build again.
- **Expected.** The app contains the current engine, or the build stops.
- **Actual.** The build only asks whether an engine exists. The check compares package versions, not Studio's own engine source.
- **Impact.** A fix to Import can be missing from a local build that passes every packaging check. Releases made from a fresh clone are not affected.
- **Smallest correction.** Record a digest of the engine source, locks and packaging files in `build-info.json`. Rebuild when it differs, and compare it in the bundle check.
- **Regression test.** Change one engine file and require a rebuild or a failed check.

### Before any new release

`Info.plist` still says build 24, which is already used by a notarized build. Raise it first. This is a release step and costs no points.

### Recommendation

**Do not release yet.** Settling the license question, adding the two texts and hashing the Voice packages gives 90. Moving the release tool to the new check, proving a clean engine build and fixing CTO-S8 gives 94. A version guard in Wire's database gives 95. The license question alone blocks giving the app to anyone else.

## Round 3

Reviewed at e4dfff0. The criteria and weights are unchanged.

### Score: 91/100 (Round 1: 63, Round 2: 85)

**94 once the license decision is settled.**

| # | Criterion | Weight | Round 1 | Round 2 | Round 3 |
|---|---|---:|---:|---:|---:|
| 1 | Architecture, boundaries and technical decisions | 20 | 15 | 18 | 18 |
| 2 | Data formats and migration readiness | 15 | 10 | 14 | 15 |
| 3 | Dependencies, pins and license obligations | 15 | 7 | 10 | 13 |
| 4 | Build and release reproducibility | 15 | 8 | 11 | 13 |
| 5 | Platform and toolchain compatibility | 15 | 10 | 14 | 14 |
| 6 | Maintainability and five-year sustainability | 10 | 6 | 9 | 9 |
| 7 | Engineering and release documentation | 10 | 7 | 9 | 9 |
| | **Total** | **100** | **63** | **85** | **91** |

### What earned the points

- **Data formats, +1.** Wire refuses a library from a newer version. I ran its backup helper on one, and the file was unchanged.
- **Dependencies, +3.** Voice packages install only if their hashes match (+2). Every bundled component has a license text, and the check fails without one (+1).
- **Build, +2.** I built the engine from a clean, hash-checked environment and got the same libraries and programs as the checked app (+1). CTO-S8 is fixed: an edited engine is rebuilt, or the build stops (+1).

The app also no longer carries private paths from the Mac that built it, apart from debug builds. The bundle check found every path I planted.

### The license decision

- **What it costs:** 3 points. Two are in criterion 3 for the open x264, x265 and FFmpeg question. One is in criterion 1, because the engine carries those encoders only to read audio for transcription.
- **What it blocks:** giving the app to anyone else. It does not block use on this Mac.
- **Who decides:** the owner, with a qualified license review. The choices are to meet the GPL terms or to bundle an FFmpeg build without x264 and x265. Either choice, once recorded, returns all 3 points. This is not an engineering failure.

### Remaining deductions

| Criterion | Points | Reason |
|---|---:|---|
| 1 and 3 | 3 | The license decision, above |
| 1 | 1 | Wire's local API reports `app_version` 1.8.1, but the app is 0.1.0. No field gives the Studio version, so an agent can't tell which build answered |
| 4 | 1 | The separate release tool does not run the bundle check on the app it has signed, exported and zipped |
| 4 | 1 | That tool falls back to the retired VideoShadows environment and has no remote copy |
| 5 | 1 | The updated CI workflow has not run on GitHub. It needs a push that the owner approves |
| 6 | 1 | Wire remains outside Swift 6 mode, with 13 `@unchecked Sendable` uses |
| 7 | 1 | Studio's documents don't say where the release and notarization steps are. The release tool's own guide still describes the old engine environment and signing |
| | **9** | |

### New defects

None.

### Limits

- No release-configuration app has been built from this version. A copy of build 24's program held no private paths after the new strip step.
- The new signing command has not been used with a real Developer ID. Its release check found no signing faults in build 24, which the release tool signed.
- I did not view any screens or judge timings.

**Out of scope:** real microphones and cameras, live broadcasts, paid providers, a second Mac, older Macs, drive removal, power loss, spoken VoiceOver review and first-time users.

### Before any new release

Raise the build number. `Info.plist` still says 24, which a notarized build already uses. This costs no points.

### Recommendation

**Ready for use on this Mac. Do not give it to anyone else until the license decision is made.** That decision alone brings the score to 94. Any one of the other six points then reaches 95. I would start with the release tool: its changes are already listed and together return 2 points, for 96.

## Round 4

Reviewed at 0ac90d2. The criteria and weights are unchanged.

### Score: 95/100 (Round 1: 63, Round 2: 85, Round 3: 91)

**99 once the owner's decisions are settled:** 3 points for the license and 1 for a remote copy of the release tool. The last point depends on GitHub's result, not on a decision.

| # | Criterion | Weight | Round 1 | Round 2 | Round 3 | Round 4 |
|---|---|---:|---:|---:|---:|---:|
| 1 | Architecture, boundaries and technical decisions | 20 | 15 | 18 | 18 | 19 |
| 2 | Data formats and migration readiness | 15 | 10 | 14 | 15 | 15 |
| 3 | Dependencies, pins and license obligations | 15 | 7 | 10 | 13 | 13 |
| 4 | Build and release reproducibility | 15 | 8 | 11 | 13 | 14 |
| 5 | Platform and toolchain compatibility | 15 | 10 | 14 | 14 | 14 |
| 6 | Maintainability and five-year sustainability | 10 | 6 | 9 | 9 | 10 |
| 7 | Engineering and release documentation | 10 | 7 | 9 | 9 | 10 |
| | **Total** | **100** | **63** | **85** | **91** | **95** |

### What earned the points

- **Architecture, +1.** Wire's local API now says which Studio version and build answered.
- **Build, +1.** The release tool runs Studio's bundle check after signing, after export and on the unpacked ZIP.
- **Maintainability, +1.** Wire builds in Swift 6 mode. I read the three places the change touched. The two shared objects are used only behind a serial queue or a lock.
- **Documentation, +1.** README says where the release steps are and what to change first.

### Remaining deductions

| Criterion | Points | Reason |
|---|---:|---|
| 1 and 3 | 3 | The x264, x265 and FFmpeg license decision. It belongs to the owner and blocks giving the app to anyone else |
| 4 | 1 | The corrected release tool exists only on this Mac, on a review branch that is not merged into its main branch. The retired environment is no longer used. A remote copy needs the owner's word |
| 5 | 1 | GitHub has not yet passed the whole workflow. At 5fb5ffe the application step failed on two tests, so the bundle step did not run. The result for this version was not known to me |
| | **5** | |

### Results

| ID | Result | Evidence in short |
|---|---|---|
| SS-084 | VERIFIED | A release-configuration bundle that I assembled from this version's program passed the check. My own scan of 4,225 items found no path of this Mac |
| SS-097 | VERIFIED | The coloured selection is drawn, and a companion test proves that fixed ink fails |
| SS-085, as a process fault | VERIFIED | The scan reports a test file that goes around the helper, and GitHub runs it |
| Release tool, README pointer, `studio_version` | VERIFIED | My own run with stand-ins, and the tests |
| Removed release test and removed macOS 15 render test | VERIFIED | What they protected is gone or covered elsewhere |
| SS-098, SS-099, SS-102, SS-112 | VERIFIED | Code, finished packages and logs. SS-112 was a real fault |
| Changes in 0ac90d2 | VERIFIED | Tests pass. Every test that starts an export now names its own settings |

### New defects

None that cost points. Three P4 notes:

- The scan of test files does not report direct `CFPreferences` or Keychain calls, or an `EditorStore` that keeps the default export settings. No current test exports with those defaults.
- `AGENTS.md` asks for isolated folders but does not say that macOS keeps settings and saved keys per account. That misunderstanding caused SS-085. One sentence there would help the next contributor.
- The release tool accepts build "24.0" after 24.

### What I did not check

- GitHub's run of this version, and why the Import page stopped the test program on macOS 27.0.1 (SS-114).
- The release tool with a real Developer ID, upload, export or ticket. Its live path is tested with stand-ins only. I did not run its own test suite.
- Which app macOS would choose for a project file. I opened no app and viewed no screens.
- The other corrections that are assigned to other reviewers.

**Out of scope:** real microphones and cameras, live broadcasts, paid providers, a second Mac, older Macs, drive removal, power loss, spoken VoiceOver review and first-time users.

### Before any new release

Raise the build number, merge the release tool's review branch into its main branch, and run one rehearsal. `Info.plist` still says 24, and the corrected tool refuses it. This costs no points.

### Recommendation

**Ready for use on this Mac, provided GitHub's run of this version passes or its failure is explained. Do not give the app to anyone else until the license decision is made.**
