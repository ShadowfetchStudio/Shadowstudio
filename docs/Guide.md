# Shadow Studio guide

Open **Edit** and choose **Projects**. Pick the project that should receive the next file. To try the developer preview, use a new project and copies of your media. Existing standalone libraries stay where they are.

## Make a short movie

1. In **Capture**, save a window, region or display capture. Keep the source window visible while recording. Check that a short test take shows motion before starting a long session.
2. Choose **Add to Edit** beside the saved file. This sends that specific file, even if a newer capture exists. Clipboard-only screenshots stay off the timeline.
3. In **Voice**, choose a take in Clips. Choose **Workspace → Add Selected Voice Clip**. In Edit, play the timeline and check the voice against the picture.
4. To add a headline, select a story in **Wire** and use **Workspace → Add Headline as Caption**. Check the wording and timing before exporting.
5. In **Edit**, choose **Export**. Open the finished file in a player, check the start and end, then confirm that picture and sound stay together.

## Jump to a frame

In **Edit**, press **⌘J** or click the clock below the preview. Enter seconds, minutes and seconds, or a full timecode. At 30 fps, `00:00:04:15` takes you to 4.5 seconds. Press Return to go there. Escape leaves the playhead where it was.

Step one frame with **←** or **→**. **⌘B** splits inside a clip. At a cut, press **X** to mark the clip starting there. **⇧⌘F** finds a clip, caption or marker by name.

## Choose a different source

| Room | What to select | Workspace action |
| --- | --- | --- |
| Capture | Most recent saved capture | Add Latest Capture |
| Import | One completed download in Library | Add Selected Download |
| Wire | A story in the reader | Add Headline as Caption |
| Voice | An available take in Clips | Add Selected Voice Clip |
| Edit | A local media file | Import Files… |
| Stream | A recording after it finishes | Add Last Recording |

Use **Import** only for media you have permission to use. Inspect an address before adding it to the queue. **Help → Show Activity Log** opens the download history while Import is selected.

In a narrow window, look for **Add Selected Download** at the leading side of Import’s toolbar. Select a completed item in **Library** first. If you switch rooms, the project stays open and the window follows the active room’s appearance. Choose **System** in that room to follow the Mac.

## Check a live production

Open **Stream** to prepare a scene. Make a short local recording and listen to the result before connecting any destination. Opening Stream does not start a broadcast. A live screen preview can still show what is on your display if Studio has access. Before sharing the Studio window, select **Slate**, check all layers and confirm the mixer is muted. Choose a specific window or camera only when you want it in the picture.

Watch for **Slow video** or **Video stalled**. These describe progress on the Mac. A connected receiver can still lose pictures. Check the receiving side, stop other demanding video work and test again before going live. Heavy simultaneous 4K capture, recording and encoding remain a limitation of this preview.

### Record while streaming

If you are streaming with VideoToolbox and recording locally while another capture is running, try **Record with x264 (CPU)** in Stream’s recording controls. Select it before starting the local recording. The broadcast still uses VideoToolbox. This choice uses more CPU and changes the local file’s compression and size. Make a short test and check the receiving platform, recording and CPU load. Turn the option off if the Mac is already busy.

If VideoToolbox stops returning frames for about six seconds while Studio keeps sending pictures, or loses at least 30% of them for 30 seconds, the broadcast reconnects with x264 for the rest of that broadcast. The log names the cause and the inspector shows x264 as the live encoder. Your saved encoder choice does not change, and the next broadcast starts with it again. A local recording that uses VideoToolbox is not switched. If a saved recording skipped a second or more of pictures, Studio shows a warning. Review that file before sharing it.

Profiles remember the choice. Earlier profiles keep their original behavior and use the same encoder for both jobs.

## Recover from a mistake

- **Voice cannot open its library** — reconnect the original folder or drive. The standard library lives under Application Support in `Shadowstudio/Voice/VoiceData`. If the error names `library.json`, keep the audio and existing index together. Restore a known-good copy of the index if necessary, then select **Try Again**. A developer checkout selected through `VOICESHADOWS_ROOT` takes precedence until that setting is removed.

- **Quit while recording** — choose **Stop and Save** to let Capture finish the file. Choose **Cancel** to keep recording. If the save fails, Studio stays open. Keep the partial file until you have checked a recovered copy.
- **Quit while copying into Edit** — Studio cancels the copy and waits for it to settle. If a copy takes longer than 15 seconds to stop, wait for it to finish and quit again. End an active export, stream or scheduled recording first.
- **Voice draft not saved** — choose **Save Script…** and use a new filename. A saved script contains the words. Keep a note of the voice and delivery settings if they matter. If a second window changed the draft, save your work before closing either window. A draft larger than 32 MiB needs an explicit save.
- **Unrecognized draft** — Studio preserves an unreadable or newer draft alongside the active draft before writing a replacement. Look for a file named **CreateSpeechDraft-unreadable.json** or a numbered copy. Keep these copies until you have checked the contents.
- **Screen access denied** — Capture and Stream use the same macOS permission. In the permission controls, choose **Settings…** to review access in System Settings. Return to Studio after changing access. Camera and microphone access are separate choices. A Slate scene does not need a display capture.

- **Several saves at once** — inspect the original folder before saving again. Keep the latest file and any copy named **(previous)**, possibly followed by a number. Compare both before deciding which to use.
- **Recording folder moved** — reconnect the original folder. If the warning lists a hidden file, press ⇧⌘. in Finder to see it. Preserve that file and the destination until you know which holds your work. A displaced file can be another person’s edit.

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
| Import | ⌥⌘I | Show or hide details |
| Edit | ⌘/ | Open Edit Keyboard Shortcuts |
| Edit | ⌘E | Export |
| Stream | ⌘K | Open Quick Actions |

## Updates and support

The six rooms update together. Look for a Shadow Studio archive on the [releases page](https://github.com/ShadowfetchStudio/Shadowstudio/releases). An empty list means there is no published build. See the [release notes](../CHANGELOG.md) for source changes.

When [reporting a problem](https://github.com/ShadowfetchStudio/Shadowstudio/issues), include your build, macOS version, the room and the steps that reproduce it. For video problems include resolution, frame rate and which outputs were active. Remove stream keys, personal links, credentials and private media before sharing anything.
