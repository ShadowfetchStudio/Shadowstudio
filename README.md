# Shadow Studio

**0.1.0 build 17** · Developer preview for Apple silicon running macOS 15 or later.

**Jump to a frame.** In Edit, press **⌘J** or click the clock under the preview. Enter seconds or a [timecode](docs/Guide.md#jump-to-a-frame) and press Return.

**Saving in Edit.** Command-S starts saving immediately. Keep editing while the status reads Saving. Wait for Saved before disconnecting storage. If saving fails, use Retry Save or Save a Copy. Project changes and Quit wait for outstanding writes.

**Moving between rooms.** On a small window, **Add Selected Download** in Import and **Add Last Recording** in Stream sit at the leading side of the toolbar so they stay visible. Wire keeps the room buttons visible with the inspector open. Each room follows its own appearance preference. If Voice cannot open its library, [check the folder before retrying](docs/Guide.md#recover-from-a-mistake).

**Quitting during Capture.** Choose **Stop and Save** to finish the recording, or **Cancel** to continue. If Studio reports a failed save, keep the original recording and check [recovery](docs/Guide.md#recover-from-a-mistake). End active streams and pending schedules before quitting.

**Protect a script.** If Voice reports that a draft could not be saved, choose **Save Script…** and use a new filename. Earlier builds could replace an older recovery copy. Studio keeps separate copies and checks for conflicting edits. [See recovery and access instructions](docs/Guide.md#recover-from-a-mistake).

[Make a short movie](docs/Guide.md) · [Keyboard shortcuts](docs/Guide.md#keyboard-shortcuts) · [Recovery](docs/Guide.md#recover-from-a-mistake)

**Before a long take**, keep the source window visible. If the picture pauses, Studio displays a warning. Review the recording before sharing it. A 20-minute 1080p60 system-audio test passed with silent input. Hidden windows, microphone mixing and real conversations still need separate checks. [See the recording tests](.ai-learning/R15_FOLLOWUP.md).

**When streaming**, watch the frame rate and connection status. “Slow video” or “Video stalled” refers to video leaving the encoder on this Mac. Check the receiving platform as well. If the picture freezes under heavy load, stop a background export or recording and try the software encoder in a rehearsal before broadcasting again.

Stream can show a live display in its preview if screen access is enabled. Select **Slate** before opening private material or sharing the Studio window. Check the audio mixer separately.

If another app takes over the Mac’s hardware video encoder during a broadcast, Studio finishes that broadcast with x264 and says so in the log. The local recording keeps its encoder. If it skipped a second or more of pictures, Studio says so after saving. When a local recording competes with a live stream and 4K capture, try [recording with x264](docs/Guide.md#record-while-streaming). This uses more CPU and leaves hardware encoding available for the stream. The option is off by default.

Shadow Studio combines six native tools in one Mac application. Start in Edit, create a project and import a local file. Switch rooms with the left rail or Control-Option-Command plus 1 through 6. The active project stays open. Control-Option-Command-Return runs the current room’s transfer action.

| Room | Work here | Send to Edit |
| --- | --- | --- |
| Capture | Capture a screen area, window or display | Choose **Add to Edit** beside the saved file, or **Add Latest Capture**. Clipboard-only images stay private. |
| Import | Discover or queue media you have permission to use | Select one completed item in the library. |
| Wire | Review and organize news | Select a story and add its headline as a caption. |
| Voice | Record, transcribe or generate a take | Choose a clip in the library. |
| Edit | Search project media, cut, caption, mix and export | Import local files, double-click a thumbnail to append it or use its plus button. |
| Stream | Prepare scenes, rehearse, record and broadcast | Stop recording and add the last recording. |

Use the viewer and timeline to check an edit. Choose Undo for a mistaken edit. Open the project again from the editor’s project browser. Inspect an exported movie in a player before sharing it. Go Live opens the broadcast controls. Starting a public stream requires a separate action. Settings follow the selected room. The editor defaults to dark and also offers Light and System.

The menu bar can show Wire headlines after you open Wire and enable its menu. A broadcast, active recording or recovery keeps the status menu available even with headlines off. Opening Stream from the menu changes rooms without starting a broadcast.

## Build and verify

Use Xcode 27.1, Python 3.12, FFmpeg and ffprobe. Hardware streaming uses the standard FFmpeg `setts` and `noise` bitstream filters. Check custom builds with `ffmpeg -bsfs`. The latter removes only the AAC encoder’s first delay packet, with byte modification disabled. The build creates a single app with a private Python import helper. An ad hoc signature is for local development. No notarized public download is offered here.

```sh
python3.12 -m venv Engine/.venv
Engine/.venv/bin/python -m pip install --require-hashes -r Engine/requirements-lock.txt
Engine/.venv/bin/python -m pip install pyinstaller
Engine/.venv/bin/python -m pip install --no-deps ./Engine
PLAYWRIGHT_BROWSERS_PATH=0 Engine/.venv/bin/python -m playwright install chromium --only-shell
./scripts/build.sh
swift test --no-parallel
python3 -B scripts/measure.py
```

To verify transfers into Edit, run `bash scripts/workflows.sh /absolute/disposable/directory` with an existing scratch folder. This uses a generated image, audio clip, recording, import manifest and article. It launches the test twice to check a new project and a returning project.

For a packaged integration run, build with `CONFIGURATION=debug ./scripts/build.sh` and pass the printed application path and an empty scratch directory to `./scripts/probe.sh`. Use a logged-in Mac desktop. This creates synthetic video and audio, checks Capture through the accessibility API, transfers a saved fixture, reopens the project and exercises 48 room changes. Rebuild older test bundles. The probe requires an isolated, muted Stream slate and renders only the app’s own views with AppKit. It checks playback separately because video surfaces may be missing from the saved view. The probe is excluded from the production executable. To stress Quit during room changes, transfers and forced kills, pass the same debug app and a scratch directory to `python3 -B scripts/quit-stress.py`. Each Quit must finish within 8 seconds. After each one, the script relaunches the app and checks the project, the transferred media and the caption.

## Data and permissions

Back up existing work before trying a preview. Studio has its own bundle identifier. It does not bulk-import your six libraries. Open copies of projects and media deliberately. Capture, microphone, camera, speech and automation features may require new permissions. Voice models require separate setup. Some tools contact external services when used. Review sources, account permissions and storage locations before working with private media. The optional Python runtime and the download helper are distinct.

[Round 14 reference jobs](.ai-learning/REFERENCES_R14.md) · [Source revisions](Origins.json) · [License](LICENSE) · [Component notices](Licenses) · [Changes](CHANGELOG.md)

The original ClipShadows, SnapShadows, VideoShadows, VoiceShadows, WireShadows and StreamShadows repositories remain separate historical sources. ShadowCode continues as an [independent application](https://github.com/ShadowfetchStudio/ShadowCode).

## Engineering status

If a recording or export collides with a second save, check the original folder for a file with **(previous)** in its name. If the folder moved, reconnect it and check both versions before retrying. See [recovery](docs/Guide.md#recover-from-a-mistake).

The Import helper preserves completion events during progress bursts. The two encoder rate tests run separately in an optimized build on CI. The release thresholds remain unchanged. Build 8 had a save-recovery defect and failed the hosted hardware rate check.

Import now waits for its media helper to exit during Quit. If an operation stops while the helper is restarting, check the queue and destination before retrying. [Recovery steps](docs/Guide.md#recover-from-a-mistake) cover interrupted work.

[Round 15 follow-up](.ai-learning/R15_FOLLOWUP.md) · [Round 15 evidence](.ai-learning/CRUCIBLE_2026-12-17_R15.md) · [Round 14 evidence](.ai-learning/CRUCIBLE_2026-12-17_R14.md) · [Next tests and file map](.ai-learning/SESSION_HANDOFF.md)

During import, press **⌘.** or choose **Cancel** in Edit to stop a copy. Quit can interrupt a large transfer. On relaunch Studio checks unfinished import receipts against saved projects and previous versions. If a project cannot be read, cleanup waits. An interrupted transfer may need to be started again. Original source files stay in place.

The 15% source reduction target is open. Run `python3 -B scripts/measure.py` for both the six-repository comparison and the Mac-only comparison. The [follow-up](.ai-learning/R15_FOLLOWUP.md) tracks savings and added safeguards. Keep production libraries backed up and use this build for evaluation.

For a short local recording check, run `MODE=silent SECONDS_TO_RECORD=105 ./scripts/endurance-recording.sh .build/capture-test`. The harness compiles the app’s recording sources and records its own test pattern. It leaves the synthetic movie and analysis log under the selected directory.
