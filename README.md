# Shadow Studio

Shadow Studio is one Mac app for making videos. Record your screen, import media you may use, collect news, record or generate a voice, edit it all together, then export or stream. Files stay on your Mac unless you send them somewhere.

**0.1.0 build 25** · Unreleased review build for Apple silicon running macOS 15 or later. Production and distribution remain paused. See the [changes](CHANGELOG.md) and [verification record](Shadowfetch-Review/16-REGRESSION-REPORT.md). The [Round 31 audit](.ai-learning/CRUCIBLE_R31.md) covers an earlier revision.

[Install a preview and check media tools](docs/Guide.md#set-up-a-preview) · [Build from source](#build-and-verify)

[Make a short movie](docs/Guide.md) · [Keyboard shortcuts](docs/Guide.md#keyboard-shortcuts) · [Recovery](docs/Guide.md#recover-from-a-mistake)

Start in Edit, create a project and import a local file. Switch rooms with the left rail or Control-Option-Command plus 1 through 6. The active project stays open. Control-Option-Command-Return runs the current room’s transfer action.

| Room | Work here | Send to Edit |
| --- | --- | --- |
| Capture | Capture a screen area, window or display | Choose **Add to Edit** beside the saved file, or **Add Latest Capture**. Clipboard-only images stay private. |
| Import | Discover or queue media you have permission to use | Select one completed item in the library. |
| Wire | Review and organize news | Select a story and add its headline as a caption. |
| Voice | Record, transcribe or generate a take | Choose a clip in the library. |
| Edit | Search project media, cut, caption, mix and export | Import local files, double-click a thumbnail to append it or use its plus button. |
| Stream | Prepare scenes, rehearse, record and broadcast | Stop recording and add the last recording. |

Use the viewer and timeline to check an edit. Choose Undo for a mistaken edit. Open the project again from the editor’s project browser. Inspect an exported movie in a player before sharing it. **Open Stream** goes to the broadcast controls and never starts a broadcast. Going live is a separate step in Stream. Settings follow the selected room. The editor defaults to dark and also offers Light and System.

The menu bar can show Wire headlines after you open Wire and enable its menu. A broadcast, active recording or recovery keeps the status menu available even with headlines off. Opening Stream from the menu changes rooms without starting a broadcast.

## Good to know

**Export a Voice clip.** Studio checks a staged copy through the last decoded frame before replacing a WAV. If the source is incomplete or damaged, [restore the take or generate it again](docs/Guide.md#export-a-voice-clip).

**Jump to a frame.** In Edit, press **⌘J** or click the clock under the preview. Enter seconds or a [timecode](docs/Guide.md#jump-to-a-frame) and press Return.

**Saving in Edit.** Command-S starts saving immediately. Keep editing while the status reads Saving. Wait for Saved before disconnecting storage. If saving fails, use Retry Save or Save a Copy. Project changes and Quit wait for outstanding writes.

**Moving between rooms.** On a small window, **Add Selected Download** in Import and **Add Last Recording** in Stream sit at the leading side of the toolbar so they stay visible. Wire keeps the room buttons visible with the inspector open. Each room follows its own appearance preference. If Voice cannot open its library, [check the folder before retrying](docs/Guide.md#recover-from-a-mistake).

**Quitting during Capture.** Choose **Stop and Save** to finish the recording, or **Cancel** to continue. If Studio reports a failed save, keep the original recording and check [recovery](docs/Guide.md#recover-from-a-mistake). End active streams and pending schedules before quitting.

**Protect a script.** If Voice reports that a draft could not be saved, choose **Save Script…** and use a new filename. Earlier builds could replace an older recovery copy. Studio keeps separate copies and checks for conflicting edits. [See recovery and access instructions](docs/Guide.md#recover-from-a-mistake).

**Before a long take**, keep the source window visible. If the picture pauses, Studio displays a warning. Review the recording before sharing it. A 20-minute 1080p60 system-audio test passed with silent input. Hidden windows, microphone mixing and real conversations still need separate checks. [See the recording tests](.ai-learning/R15_FOLLOWUP.md).

**When streaming**, watch the frame rate and connection status. “Slow video” or “Video stalled” refers to video leaving the encoder on this Mac. Check the receiving platform as well. If the picture freezes under heavy load, stop a background export or recording and try the software encoder in a rehearsal before broadcasting again.

Stream can show a live display in its preview if screen access is enabled. Select **Slate** before opening private material or sharing the Studio window. Check the audio mixer separately.

With automatic reconnect on, Studio retries with x264 when the Mac’s hardware encoder stalls or FFmpeg rejects its required bitstream filters. That choice lasts for the current broadcast. With automatic reconnect off, review the message in Stream and choose the next step. The local recording keeps its own encoder. Studio warns after saving if audio was lost or a second or more of pictures was skipped. When recording competes with a live stream and 4K capture, try [recording with x264](docs/Guide.md#record-while-streaming). This uses more CPU and leaves hardware encoding available for the stream. The option is off by default.

## Build and verify

On a Mac with limited storage, point `STUDIO_TEST_ROOT` at an existing, writable scratch directory before running the tests. The media fixtures use that directory, including temporary Voice scripts and audio slices. XCTest can reset `TMPDIR`. To move the compiler's build products too, use SwiftPM's `--scratch-path` option.

Use Xcode 27.1, [uv](https://docs.astral.sh/uv/), FFmpeg and ffprobe. The app ships the Python that builds its Import helper. uv supplies a self-contained one. The bundle check refuses a Python from python.org or Homebrew, which brings files without a license notice. Hardware streaming uses the standard FFmpeg `setts` and `noise` bitstream filters. Check custom builds with `ffmpeg -bsfs`. The latter removes only the AAC encoder’s first delay packet, with byte modification disabled. The build creates a single app with a private Python import helper. An ad hoc signature is for local development. No notarized public download is offered here.

```sh
uv venv --managed-python --python 3.12.15 --seed Engine/.venv
Engine/.venv/bin/python -m pip install --no-compile --require-hashes -r Engine/requirements-lock.txt
Engine/.venv/bin/python -m pip install --no-compile --require-hashes -r Engine/build-tools-lock.txt
PLAYWRIGHT_BROWSERS_PATH=0 Engine/.venv/bin/python -m playwright install chromium --only-shell
./scripts/build.sh
swift test --no-parallel
bash scripts/test-interface.sh
python3 -B scripts/measure.py
```

**Do not open the app that `build.sh` prints on a Mac you work on.** It has the installed app's identity, so it uses this account's real Shadow Studio settings, saved keys and libraries. For a copy to try, run `CONFIGURATION=debug ./scripts/build.sh`. That copy has its own identity, settings and saved keys, and its folders are named `Shadowstudio Test`.

`build.sh` rebuilds the Import helper when its source, locks, notices or packaging files have changed. If you name a finished helper in `ENGINE_DIST`, an outdated one stops the build instead.

The engine build stops if any package in that environment differs from the two lock files, and names it. After changing a package or its lock, run `Engine/.venv/bin/python -B scripts/verify-engine.py ENGINE FOLDER` with the built engine and an empty scratch folder. It runs speech detection and the hidden browser inside a copy of the packaged helper.

`build.sh` signs the app and then checks it: identity, entitlements, design version, required files, engine source and packages, a license text for every component, and no folder names from the Mac that built it. To check any bundle again, run `python3 -B scripts/bundle.py check APP`. Add `--release` to require a Developer ID signature with the hardened runtime. `python3 -B scripts/bundle.py sign APP "IDENTITY"` applies the release rules. A local build uses the same entitlements without the hardened runtime, because macOS would then refuse to load the app’s own libraries. The app keeps the macOS 15.0 design version on purpose. Newer versions change control sizes and need their own review.

Run the script tests with `STUDIO_PYTHON="$PWD/Engine/.venv/bin/python" python3 -B -m unittest discover -s scripts/tests -t .` from this folder.

Shadow Studio ships without bundled GPL FFmpeg, x264, or x265 binaries (verified by `scripts/bundle.py check`). When FFmpeg is missing, **Stream → Output → Open FFmpeg Downloads…** opens the download website. Install the macOS tools manually or run `brew install ffmpeg`. Use **Browse…** to select the `ffmpeg` executable or click the circular arrow to check again. **Import → Settings → Tools** needs both `ffmpeg` and `ffprobe`. See [setup instructions](docs/Guide.md#set-up-a-preview). [Component notices](Licenses/Native/index.json) list each shipped library and its license text.

**Signed releases.** A separate project, `shadowfetch-release`, builds, signs, notarizes and packages this app. It is kept beside this checkout and is not published. Its README has the steps and a rehearsal that needs no certificate. Before a release, raise `CFBundleVersion` in `Info.plist` and commit. The tool refuses a build number that was already released and builds only from a clean checkout.

When testing in a separate worktree, set `STUDIO_PYTHON` to the absolute path of the prepared environment’s Python executable if `Engine/.venv/bin/python` is absent. Run both VideoShadows test targets to verify the helper can launch.

To verify transfers into Edit, run `bash scripts/workflows.sh /absolute/disposable/directory` with an existing scratch folder. This uses a generated image, audio clip, recording, import manifest and article. It launches the test twice to check a new project and a returning project.

To verify recovery after interruption on Xcode 27, build the optimized tests with `swift build -c release --build-tests -Xswiftc -enable-testing`. Run `python3 -B scripts/verify-interruptions.py /absolute/disposable/directory`. The driver creates a separate library per operation, interrupts the exact save, copy or export worker and reopens its library. It retains synthetic projects and logs in the printed directory.

After the same build, run `bash scripts/verify-timeline.sh /absolute/disposable/directory` in a logged-in Mac session. The test sends accessibility actions, clicks and drags to its own invisible editor. It checks clip identity, the playhead, thumbnails, moves, trims, undo and drags interrupted by a jump.

For longer sessions, use `CS_VIEWER_SECONDS=14400 bash scripts/verify-timeline.sh /absolute/disposable/directory`. After each burst of 121 seeks across 1,000 cuts, the test checks the visible range, the player view’s readiness and the timestamp and color of the last decoded frame. Add `CS_TIMELINE_CAPTIONS=1 CS_VIEWER_RAPID=1` to stress a seek immediately after zooming. It first alternates shots 481 and 968, then cycles through four scales.

To time scrolling and drag previews, use `CS_TIMELINE_MEDIA=1 CS_ZOOM_PROBE=1 CS_PAN_PROBE=1 CS_DRAG_PROBE=1 swift test -c release --no-parallel --filter 'zoomedTimelineFollowsLongJumps|panTimelineAtFourScales|dragPreviewTimings'`. Add `CS_TIMELINE_CAPTIONS=1` to include a linked caption on every cut. Use `CS_TIMELINE_MIXED=1` to vary trims, fades and volume while preserving clip widths. Compare ten-point steps (`PAN`) with 180-point steps (`FASTPAN`) at each zoom. Each step checks the scroll position immediately and again after a display interval.

For an editing endurance run, set `CS_TEST_ROOT` to an existing disposable directory. The following command spends an hour splitting and undoing, saving, reopening, decoding a new preview and exporting a one-second sample every tenth cycle. It logs the timings in a new CSV. Set `CS_SOAK_SECONDS=28800` for eight hours or omit `CS_SOAK_PREVIEW` to isolate editing and composition costs.

```sh
log=$(mktemp "${CS_TEST_ROOT:?Set CS_TEST_ROOT first}/editor.XXXXXXXX") &&
CS_SOAK_LOG="$log" CS_SOAK_SECONDS=3600 CS_SOAK_PREVIEW=1 \
  swift test -c release --no-parallel --filter sustainedEditing &&
printf 'Editor timings written to %s\n' "$log"
```

On a physical Mac, run `STUDIO_REQUIRE_HARDWARE=1 CS_TEST_ROOT=/absolute/disposable/directory bash scripts/verify-encoder-rate.sh`. The five-second check requires an accelerated VideoToolbox session and at least 143 of 150 decoded pictures on each encoder. A separate check marks 150 pictures with unique numbers and verifies every number after decoding, in order. This check lets the encoder set the pace.

To verify every live preset while recording on the same Mac, use a disposable test directory and run the following command. It uses one local receiver so that the shared limits of multiple destinations cannot lower a 60 fps preset to 30 fps. Each preset must use hardware acceleration and deliver at least 95% of the scheduled pictures.

```sh
STUDIO_REQUIRE_HARDWARE=1 STREAMSHADOWS_STRESS=1 \
  STREAMSHADOWS_TEST_DIRECTORY=/absolute/disposable/directory \
  swift test -c release --no-parallel --filter testSingleDestinationHardwarePresetMatrix
```

On GitHub, a warning about too few input frames means the runner could check payload and frame loss but could not establish real-time throughput. Losing more than seven supplied pictures fails the real-time test on either host. The counts must also explain every picture from submission to decoding on the hardware path.

To check reconnects while recording, use [two local receivers](.ai-learning/CRUCIBLE_2026-12-19_R19.md#reproduce-the-multi-hour-live-test). The default test writes both streams directly to disk. If the unaffected receiver misses its 500 ms limit, repeat with `STREAMSHADOWS_MEASURE_RECEIVER_IO=1` and two outputs. This measures the time between raw reads separately from the time spent writing the unaffected receiver's file. It allows 8 MiB of pending data and fails on overflow, a read gap above 500 ms, any missing bytes or either original video delivery check. Report both runs. The control changes only the test receiver.

To rehearse an upgrade between two signed preview builds with the same version, point `STUDIO_TEST_PREVIOUS_PREVIEW` and `STUDIO_TEST_NEXT_PREVIEW` at the two extracted app bundles. Run `swift test -c release --filter testSignedPreviewSwapsOnlyScratchCopies`. The test checks the signatures and build numbers and exchanges only private test copies.

For a direct release launch, quit any running release copy and compile `swiftc -parse-as-library scripts/fixtures/SmokePreview.swift -o /path/to/scratch/SmokePreview`. Run that executable with the release app path and an existing scratch directory. It launches with a fresh home, but on this account's real Shadow Studio settings, because macOS keeps settings per account. The app would start with the choices saved there and save its window position and menu bar item there. The check therefore stops before it starts the app if the account already has those settings. Run it in another Mac account, or add `--use-real-settings` to go on anyway. The first run leaves settings behind, so a second run in the same account needs that option too. It suppresses onboarding and verifies that Edit creates empty project and media folders. The check requires a normal exit after Quit. It leaves the disposable library in the printed location.

For a packaged integration run, build with `CONFIGURATION=debug ./scripts/build.sh` and pass the printed application path and an empty scratch directory to `./scripts/probe.sh`. Use a logged-in Mac desktop. This creates synthetic video and audio, checks Capture through the accessibility API, transfers a saved fixture, reopens the project and exercises 48 room changes. Rebuild older test bundles. It also fails if the median return to Edit takes longer than 300 ms twice in a row, and prints the time, limit and load. The probe requires an isolated, muted Stream slate and renders only the app’s own views with AppKit. It checks playback separately because video surfaces may be missing from the saved view. The probe is excluded from the production executable. To stress Quit during room changes, transfers and forced kills, pass the same debug app and a scratch directory to `python3 -B scripts/quit-stress.py`. Each Quit must finish within 8 seconds. After each one, the script relaunches the app and checks the project, the transferred media and the caption.

macOS keeps settings per account, so the scratch directory does not hold a test build's settings. All test builds share one settings file. The probe clears it at every start, so do not run two at once. Wire and Stream use two more files with names of their own. `probe.sh` and `quit-stress.py` remove their own run's two kinds of file, and nothing else, from your Preferences folder after the app has quit, also when a run fails or is stopped. If a probe leaves its app open for you to inspect, it prints the command that removes them later.

## Data and permissions

Back up existing work before trying a preview. Studio has its own bundle identifier. It does not bulk-import your six libraries. Open copies of projects and media deliberately. Capture, microphone, camera, speech and automation features may require new permissions. Voice models require separate setup. Some tools contact external services when used. Review sources, account permissions and storage locations before working with private media. The optional Python runtime and the download helper are distinct.

[Round 14 reference jobs](.ai-learning/REFERENCES_R14.md) · [Source revisions](Origins.json) · [License](LICENSE) · [Component notices](Licenses) · [Privacy](Resources/PRIVACY.md) · [Security](SECURITY.md) · [Changes](CHANGELOG.md)

The original ClipShadows, SnapShadows, VideoShadows, VoiceShadows, WireShadows and StreamShadows repositories remain separate historical sources. ShadowCode continues as an [independent application](https://github.com/ShadowfetchStudio/ShadowCode).

## Engineering status

**R29 source preview.** [Round 29](.ai-learning/CRUCIBLE_R29.md) (conditional local readiness, **83/100** Release / **7,550/10,000** Extreme) hardened file-safety and WAV chunk boundaries (`SS29-01`–`SS29-04`) and accelerated `SubtitleFile.read` 2.60×. The full suite recorded 1,129 passes and 47 skips (`0` failures); TSan (`32/32`), ASan (`32/32`), both optimized encoders (`150/150` frames, `0` drops), `probe.sh` (`51.58 s`), and `workflows.sh` passed. Public distribution remains on hold pending hosted CI on this revision, a Developer ID signed and notarized archive, GPL license review, physical-volume/network tests, and human VoiceOver/camera/mic verification.

**R28 source preview.** [Verification](.ai-learning/CRUCIBLE_R28.md) recorded 890 passes and 46 skips. All ten handoffs passed. Both optimized encoders delivered 150 of 150 frames. The [R27 endurance report](.ai-learning/R27_ENDURANCE.md) describes the previous revision. Build 24 includes the new export safeguards and is the first signed preview with microphone and camera entitlements. Build 23 has neither.

[R23](.ai-learning/CRUCIBLE_2026-12-20_R23.md) · [R22](.ai-learning/CRUCIBLE_2026-12-20_R22.md) · [R21](.ai-learning/CRUCIBLE_2026-12-20_R21.md) · [R20](.ai-learning/CRUCIBLE_2026-12-20_R20.md)

[Build 17 certification](.ai-learning/CRUCIBLE_2026-12-19_R19.md) · [Product review](.ai-learning/R19-ProductExcellence.md) · [Build 16 evidence](.ai-learning/R18-Edit.md)

If Stream runs out of space, keep any interrupted take and use **Recover Copy** in the Library. If a recording or export collides with a second save, check the original folder for a file with **(previous)** in its name. If the folder moved, reconnect it and check both versions before retrying. See [recovery](docs/Guide.md#recover-from-a-mistake).

The Import helper preserves completion events during progress bursts. The two encoder rate tests run separately in an optimized build on CI. The release thresholds remain unchanged. Build 8 had a save-recovery defect and failed the hosted hardware rate check.

Import now waits for its media helper to exit during Quit. If an operation stops while the helper is restarting, check the queue and destination before retrying. [Recovery steps](docs/Guide.md#recover-from-a-mistake) cover interrupted work.

[Round 15 follow-up](.ai-learning/R15_FOLLOWUP.md) · [Round 15 evidence](.ai-learning/CRUCIBLE_2026-12-17_R15.md) · [Round 14 evidence](.ai-learning/CRUCIBLE_2026-12-17_R14.md) · [Next tests and file map](.ai-learning/SESSION_HANDOFF.md)

During import, press **⌘.** or choose **Cancel** in Edit to stop a copy. Quit can interrupt a large transfer. On relaunch Studio checks unfinished import receipts against saved projects and previous versions. If a project cannot be read, cleanup waits. An interrupted transfer may need to be started again. Original source files stay in place.

The 15% source reduction target is open. Run `python3 -B scripts/measure.py` for both the six-repository comparison and the Mac-only comparison. The [follow-up](.ai-learning/R15_FOLLOWUP.md) tracks savings and added safeguards. Keep production libraries backed up and use this build for evaluation.

For a short local recording check, run `MODE=silent SECONDS_TO_RECORD=105 ./scripts/endurance-recording.sh .build/capture-test`. The harness compiles the app’s recording sources and records its own test pattern. It leaves the synthetic movie and analysis log under the selected directory.

For a half-hour check use `PRESET=1080 FPS=60 SECONDS_TO_RECORD=1800` with the same command, replacing the shorter duration. If motion fails, inspect `LONG_INTERVAL` for up to eight gaps over 50 ms. Compare the two pattern numbers. A small change during a long gap means the source also made few updates. A large change means many updates failed to reach the file. The movie alone cannot identify which stage caused a delay.
