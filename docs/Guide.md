# Shadow Studio guide

This guide covers 0.1.0 build 25, an unreleased review build. If Import refuses a restored queue, keep the original backup and any rejected copy. Reopen the current library and check the queue before choosing another backup. If a recovered export changed, inspect the files in its destination before retrying.

Open **Edit** and choose **Projects**. Pick the project that should receive the next file. To try the developer preview, use a new project and copies of your media. Existing standalone libraries stay where they are.

## Set up a preview

Use an Apple silicon Mac with macOS 15 or later. If you received a signed preview, verify its ZIP against the supplied checksum, quit the previous copy, then move **Shadow Studio** to Applications. Keep your existing project files in place. Open the app and choose **Try a Sample** to practice without importing personal media.

Edit can open a local project without the download tools. Shadow Studio ships without bundled GPL FFmpeg, x264, or x265 binaries. Stream needs an FFmpeg executable, and Import uses FFmpeg and ffprobe for downloads, clipping, transcription, and media checks. If automatic detection finds no FFmpeg, **Stream → Output → Open FFmpeg Downloads…** opens the download website in your browser. Install the macOS tools manually or use Homebrew in Terminal (`brew install ffmpeg`).

- In **Stream → Output**, find **FFmpeg engine**. Click the circular arrow to check again and look for **Detected**. For a custom installation, choose **Browse…** and select the `ffmpeg` executable. Clear a stale path with the × button to resume automatic detection.
- In **Import → Settings → Tools**, use **Choose…** for a custom folder containing both `ffmpeg` and `ffprobe`. Click **Check Again** and confirm both tools show checkmarks.

For live encoding, the FFmpeg build needs the `setts` and `noise` bitstream filters. Use a short rehearsal with your intended output settings before going live.

### Tools and downloads

Cutting, captions, capture and voice recording work without extra tools. Get these only for the features you want. Leave free space for the download and its working files.

| To do this | You need | Download |
| --- | --- | --- |
| Download, clip, transcribe or check media in Import | FFmpeg and ffprobe | `brew install ffmpeg` in Terminal, or your own copies |
| Go live or record in Stream | FFmpeg | `brew install ffmpeg` in Terminal, or your own copy |
| Read some sites correctly in Import | Deno or Node | Optional. Install one and check **Import → Settings → Tools** |
| Transcribe in Import | A speech model | About 100 to 600 MB, depending on the model. It downloads once, only if you allow it |
| Generate speech in Voice | uv, Terminal and an internet connection for setup | Up to about 5 GB. Follow [Set up Voice](#set-up-voice) |
| Run Wire's backup and pruning commands in Terminal | Python 3.10 or later | Backup and restore inside Wire do not need it |

### Set up Voice

1. In **Voice**, choose **Set Up Voice Engine…**. It shows the folder that will hold the engine and model.
2. Install uv from [docs.astral.sh/uv](https://docs.astral.sh/uv/).
3. Choose a model size, then **Copy Command**. Automatic suits most Macs. Choose 8-bit for a smaller download.
4. Choose **Open Terminal**, paste the command and press Return. Keep the Mac awake and online until it finishes.
5. Return to Voice and choose **Check Again**.

Setup checks every Python package it downloads against a recorded hash and stops if one does not match.

You can record and import takes without this setup.

## Make a short movie

1. In **Capture**, save a window, region or display capture. Keep the source window visible while recording. Check that a short test take shows motion before starting a long session.
2. Choose **Add to Edit** beside the saved file. This sends that specific file, even if a newer capture exists. Clipboard-only screenshots stay off the timeline.
3. In **Voice**, choose a take in Clips. Choose **Workspace → Add Selected Voice Clip**. In Edit, play the timeline and check the voice against the picture.
4. To add a headline, select a story in **Wire** and use **Workspace → Add Headline as Caption**. Check the wording and timing before exporting.
5. In **Edit**, choose **Export**. Open the finished file in a player, check the start and end, then confirm that picture and sound stay together.

To remove a project you no longer need, open the project browser in Edit and choose **Move to Trash…**. Its media stays in the library. **Move Unused Media to Trash…** clears media that no project uses. To bring either back, choose **Put Back** in the Trash.

## Jump to a frame

In **Edit**, press **⌘J** or click the clock below the preview. Enter seconds, minutes and seconds, or a full timecode. At 30 fps, `00:00:04:15` takes you to 4.5 seconds. Press Return to go there. At 30 fps the frame number runs from 0 to 29. If a value is out of range, correct it in the same field or press Escape to leave the playhead where it was.

Step one frame with **←** or **→**. **⌘B** splits inside a clip. At a cut, press **X** to mark the clip starting there. **⇧⌘F** finds a clip, caption or marker by name.

After scrolling away, enter the same timecode again to bring that frame back into view. Drag a caption to give it its own timing. That detaches it from the picture. **⌘Z** restores both the timing and the link. Zoom in for edge handles on short clips.

## Choose a different source

| Room | What to select | Workspace action |
| --- | --- | --- |
| Capture | Most recent saved capture | Add Latest Capture |
| Import | One completed download in Library | Add Selected Download |
| Wire | A story in the reader | Add Headline as Caption |
| Voice | An available take in Clips | Add Selected Voice Clip |
| Edit | A local media file | Import Files… |
| Stream | A recording after it finishes | Add Last Recording |

Use **Import** only for media you have permission to use. In Discover, choose **Get Started** to type or paste addresses, one per line. Press **⌘Return** to inspect them before adding them to the queue. For one link, press **⌘L**, paste the address and press Return. A valid toolbar submission replaces the batch in Discover. **Help → Show Activity Log** opens the download history while Import is selected.

In a narrow window, look for **Add Selected Download** at the leading side of Import’s toolbar. Select a completed item in **Library** first. If you switch rooms, the project stays open and the window follows the active room’s appearance. Choose **System** in that room to follow the Mac.

## Check a live production

Open **Stream** to prepare a scene. Make a short local recording and listen to the result before connecting any destination. Opening Stream does not start a broadcast. A live screen preview can still show what is on your display if Studio has access. Before sharing the Studio window, select **Slate**, check all layers and confirm the mixer is muted. Choose a specific window or camera only when you want it in the picture.

Watch for **Slow video** or **Video stalled**. These describe progress on the Mac. A connected receiver can still lose pictures. Check the receiving side, stop other demanding video work and test again before going live. Heavy simultaneous 4K capture, recording and encoding remain a limitation of this preview.

### Record while streaming

If you are streaming with VideoToolbox and recording locally while another capture is running, try **Record with x264 (CPU)** in Stream’s recording controls. Select it before starting the local recording. The broadcast still uses VideoToolbox. This choice uses more CPU and changes the local file’s compression and size. Make a short test and check the receiving platform, recording and CPU load. Turn the option off if the Mac is already busy.

With automatic reconnect on, Studio retries with x264 if VideoToolbox cannot start, stops returning frames for about six seconds while pictures keep arriving, or loses at least 30% of them for 30 seconds. Studio also tries x264 when FFmpeg rejects the hardware path’s `noise` or `setts` filter. Check the log for the cause and the inspector for the live encoder. The next broadcast starts with your saved choice. If automatic reconnect is off, follow the error message. Choose a full FFmpeg build in Output or start again with x264.

The local recording keeps its original encoder. If a saved recording lost audio or skipped a second or more of pictures, Studio shows a warning. Review that file before sharing it.

Profiles remember the choice. Earlier profiles keep their original behavior and use the same encoder for both jobs.

## Export a Voice clip

1. Open **Voice → Clips** and play the take you want to keep.
2. Choose **Export…** to open **Export Clip** and save the WAV under a new name if you want to keep both versions.
3. Wait for the export confirmation. Play the saved file before deleting the original take.

If Quit asks you to wait, let the import, take analysis or export finish. Studio checks the WAV container and decodes the staged take through its last frame. A damaged ending may prevent export even when the beginning plays. Restore or regenerate the source if Studio reports damage.

If replacement fails, check free space, permissions and whether another app changed the destination. Some drives cannot safely exchange files. Choose a new filename on a writable drive, keep the previous WAV and listen to the entire new export before deleting anything. If Studio reports a recovered file, compare it with the destination first.

## Recover from a mistake

- **Voice cannot prepare a script** — check the free space on the Mac's startup disk and access to the temporary folder. Choose **Try Again** to run the same script with the same voice. If you changed the voice or its details, review the script and generate a new take.

- **Low space while recording in Stream** — check the recordings folder and make space before the next take. In Stream’s Library, choose **Recover Copy** on an interrupted recording. Keep the source and play the recovered copy through the end. The last fragment may be missing or damaged.
- **Stream says some saved scenes or profiles could not be read** — do not change any scene or profile yet.
  - If you used a newer version of Shadow Studio before, quit and open that version. Your full list is still there until your first change in this one.
  - Otherwise carry on. The scenes and profiles that could be read still work. Recreate the missing ones. Your first change saves a list without them, and the message stops.
  - Studio keeps the original data in its settings, under `scenePresets.unreadable` or `profiles.unreadable`. There is no button to restore it. To save it for support, run `defaults export studio.shadowfetch.shadowstudio ~/Desktop/Studio-Settings.plist` in Terminal. That file holds the settings of every room, so keep it private.
- **Capture reports a pause** — review the saved take near the interruption. Bring the selected window back into view. If the source stops sending frames, Capture tries the same window again and saves the available footage when it cannot resume. Record a short test before repeating the take.

- **Voice cannot open its library** — if the original folder or drive is disconnected, reconnect it and choose **Try Again**. The standard library lives under Application Support in `Shadowstudio/Voice/VoiceData`. If the message names `library.json`, keep the audio and the index together, then:
  - Choose **Open Previous Version** if Studio offers it. Check the date it shows first. This is the index as it was before the last change, so the newest voice, name, trim or transcript may be missing. Studio keeps an unreadable index beside it as `library-unreadable.json` and never switches without your choice.
  - If there is no offer, restore `library.json` from your own backup, then choose **Try Again**.
  - If the library was saved by a newer version of Shadow Studio, update the app. Studio leaves the library unchanged.
  - A developer checkout selected through `VOICESHADOWS_ROOT` takes precedence until that setting is removed.
- **Voice says another copy changed the library** — choose **Keep This Version** or **Open Other Version**. The version you don’t choose stays in `VoiceData` as `library-other-copy.json` or `library-this-copy.json`.
- **Voice closed during a recording** — reopen Voice. Studio looks for takes that never reached the library and adds a repaired copy of each as **Recovered Take** with its date. Play it to the end in Voice Editor and check its transcript against the audio. Takes recorded with an earlier version have no transcript to recover. The last moment may be missing. The original stays in `VoiceData/references`. A take that finished less than a minute ago may appear at the next launch.

- **Wire library is damaged or needs moving** — in Wire, open **Settings → Privacy & Storage** and choose **Backup Instructions**. The commands use the library that Shadow Studio has open. Libraries from older separate apps are left alone.

- **Quit while recording** — choose **Stop and Save** to let Capture finish the file. Choose **Cancel** to keep recording. If the save fails, Studio stays open. Keep the partial file until you have checked a recovered copy.
- **Quit while copying into Edit** — Studio cancels the copy and waits for it to settle. If a copy takes longer than 15 seconds to stop, wait for it to finish and quit again. End an active export, stream or scheduled recording first.
- **Voice draft not saved** — choose **Save Script…** and use a new filename. A saved script contains the words. Keep a note of the voice and delivery settings if they matter. If a second window changed the draft, save your work before closing either window. A draft larger than 32 MiB needs an explicit save.
- **Unrecognized draft** — Studio preserves an unreadable or newer draft alongside the active draft before writing a replacement. Look for a file named **CreateSpeechDraft-unreadable.json** or a numbered copy. Keep these copies until you have checked the contents.
- **Screen access denied** — Capture and Stream use the same macOS permission. In the permission controls, choose **Settings…** to review access in System Settings. Return to Studio after changing access. Camera and microphone access are separate choices. A Slate scene does not need a display capture.

- **Several saves at once** — inspect the original folder before saving again. Keep the latest file and any copy named **(previous)**, possibly followed by a number. Compare both before deciding which to use.
- **Recording folder moved** — reconnect the original folder. If the warning lists a hidden file, press ⇧⌘. in Finder to see it. Preserve that file and the destination until you know which holds your work. A displaced file can be another person’s edit.

- **Import cannot open its library** — keep the damaged library where it is, in `~/Library/Application Support/Shadowstudio/Imports`. Choose **Restore Backup** if you saved one, then check the queue before you start it. If you have no backup, **Start with an Empty Library…** begins again. Either way, Studio keeps the damaged library and shows where it is. Downloaded files are kept separately in the folder you chose.

- **Wrong project or file** — check Edit before retrying. Use Undo for a mistaken timeline edit. During a copy, use Cancel or press ⌘. and wait for the operation to finish.
- **Unfinished capture** — choose Recover in Capture. Keep the source until you have played and checked the result.
- **Frozen picture** — restore the source window and check for motion. A closed or hidden source can leave a playable file with a frozen section. Review the affected interval before sharing.
- **Interrupted import** — reopen Import and check the queue and target folder. Let a running download finish. If the helper restarted during a clip export, verify the saved clip before retrying.
- **Missing inspector** — use the inspector control in the room you are working in. Edit, Import and Wire remember their visibility separately.

## Keyboard shortcuts

| Use in | Keys | Action |
| --- | --- | --- |
| Any room | ⌃⌥⌘1 through ⌃⌥⌘6 | Switch to Capture, Import, Wire, Voice, Edit or Stream in that order |
| Any room | ⌃⌥⌘Return | Run the current room’s Workspace action |
| Import | ⌘N or ⌘L | Start a download or open the address field |
| Import | ⌘Return | Inspect addresses |
| Import | ⌘F | Find an item |
| Import, Wire, Voice, Edit and Stream | ⌥⌘I | Show or hide the inspector. In Voice this is Clip Details |
| Edit | ⌘J | Jump to a time or frame |
| Edit | ⇧⌘F | Find a clip, caption or marker |
| Edit | ⌘/ | Open Edit Keyboard Shortcuts |
| Edit | ⌘E | Export |
| Stream | ⌘K | Open Quick Actions |

## Remove Shadow Studio

Shadow Studio never deletes your libraries for you. Follow these steps in order.

1. In **Import → Settings → Background Queue**, turn off **Keep downloading when Shadow Studio is closed**. This removes `~/Library/LaunchAgents/com.shadowfetchstudio.videoshadows.queue.plist`. Skip this and macOS keeps trying to start the queue.
2. In **Stream**, remove each destination and choose **Remove and Delete Key**. Finish or export work you want to keep, then quit Shadow Studio.
3. Move **Shadow Studio** from Applications to the Trash. Your files stay on the Mac.
4. To remove your libraries too, copy anything you want first. In Finder, choose **Go → Go to Folder…** and open each folder below.

| Folder or file | What it holds |
| --- | --- |
| `~/Library/Application Support/Shadowstudio/Edit` | Edit projects and their copied media |
| `~/Library/Application Support/Shadowstudio/Imports` | Import queue, library and settings |
| `~/Library/Application Support/Shadowstudio/Wire` | Wire research library and exports |
| `~/Library/Application Support/Shadowstudio/Voice` | Voices, takes and the voice engine |
| `~/Library/Application Support/Shadow Studio/tools/` | Optional tools stored separately. Keep any executables used by other apps. |
| `~/Library/Preferences/studio.shadowfetch.shadowstudio.plist` | Settings |
| `~/Pictures/Shadowstudio/Captures` | Screenshots and screen recordings |
| `~/Movies/Shadowstudio/Recordings` | Stream recordings |
| `~/Downloads/Shadow Studio` or `~/Downloads/VideoShadows` | Downloads made with the default folder |

Once you have saved what you need, remove the whole `~/Library/Application Support/Shadowstudio` folder. It can also hold hidden private copies that a stopped Wire import or setup left behind, named `.WireShadows-Import-…` or `.WireShadows-Start-…`. Press ⇧⌘. in Finder to see them.

Wire’s Terminal backup commands save to your home folder, in folders named `ShadowStudio-Wire-Backup…`, `ShadowStudio-Wire-Research…` and `ShadowStudio-Wire-Retention…`. These can hold your news library and the settings of every room. Delete the ones you no longer need.

If you chose other folders for captures, recordings, downloads or the voice engine, your files are there instead. If you installed the Wire agent skill, it is in `~/.hermes/skills/wireshadows` and `~/.agents/skills/wireshadows`.

Saved keys are in the login keychain. Open **Keychain Access** and search for `studio.shadowfetch.shadowstudio`. Delete only the entries with that name, or with `.ingest` or `.browser` after it.

## Known issues

- **Import's inspector can end up partly outside the window.** This can happen if you widen the inspector in a large window, hide it, make the window smaller and show it again. Choose another page in Import, or make the window much wider. Nothing is lost.
- **FFmpeg is installed separately.** Shadow Studio ships without bundled GPL FFmpeg, x264, or x265 binaries. Import needs FFmpeg and ffprobe to download, clip, transcribe, or check media, and Stream needs FFmpeg to go live and record. **Stream → Output → Open FFmpeg Downloads…** opens the download website. After manual installation, choose **Browse…** or click the circular arrow to check again. See [Set up a preview](#set-up-a-preview).
- **A recording or broadcast can have very short gaps in the microphone sound.** This can happen with some microphones in long sessions. Make a test recording before an important one.
- **Support reports can miss a private detail.** The report from **Help → Save Support Report…** can keep a file, project or other name made only of ordinary words. Import has its own report, in **Import → Settings → Advanced → Review Support Report…**. It can keep a web address written in an unusual way, including a sign-in name and password in it. Read every report before you share it, and remove anything private.

## Updates and support

Choose **Help → Save Support Report…** to make one text file for the whole app. It lists your build, macOS version, permissions, the state of each room and recent problems. Studio removes the file names, web addresses, sign-in details and library content that it recognizes. Nothing is sent. Read the file before you share it, because [some details can stay](#known-issues).

The six rooms update together. Look for a Shadow Studio archive on the [releases page](https://github.com/ShadowfetchStudio/Shadowstudio/releases). An empty list means there is no published build. See the [release notes](../CHANGELOG.md) for source changes.

When [reporting a problem](https://github.com/ShadowfetchStudio/Shadowstudio/issues), include your build, macOS version, the room and the steps that reproduce it. For video problems include resolution, frame rate and which outputs were active. Remove stream keys, personal links, credentials and private media before sharing anything. Problem reports are public. Never put details of a security problem in a public issue. Choose **Help → Report a Security Problem** and follow the steps on the [security page](../SECURITY.md) instead.
