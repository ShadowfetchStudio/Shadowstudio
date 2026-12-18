# Changes

## 0.1.0 · Build 6 · Developer preview

- Preserve competing saves during export recovery and reject a replacement destination folder or staged file before publication.
- Pace video and system audio on the capture clock when the microphone is off. Check the saved movie if Studio reports a gap. Microphone input and mixing still use the macOS recording output.
- Show a paused picture in the capture menu and popover, including a warning if recording ends during a sustained pause.
- Give audio and video the same short lead-in when going live to prevent a local receiver from disconnecting during a quiet opening frame. Saved replays still start at zero.
- Use the name Shadow Studio throughout permission instructions. Keep existing project and preference locations.
- Keep disk image tests manual. Remove the fallback that could trigger repeated administrator prompts. A refused mount ends the attempt.
- Add a silent, process-only system audio check with independent stereo AAC and video verification.

## 0.1.0 · Build 5 · Developer preview

- Restore delivery from a stalled window while keeping the selected window and the original recording clock. Long recordings are still under test. Review the saved movie if Studio reports an interruption.
- Wait for in-flight frames on export cancellation and prevent simultaneous reader shutdowns. Retain the previous export when cancellation wins.
- Show Stream activity and optional Wire headlines in one menu. Ignore old camera and microphone permission callbacks after stopping.
- Check all five handoffs to Edit in new and returning projects. The app now shares one searchable Stream shortcut list. Archive replacement exercises and sample import data live only in the tests.

## 0.1.0 · Build 4 · Developer preview

Light mode uses a native background for the viewer controls and timecode. Room, capture, format, feed and streaming labels now share a single definition for each choice. Long recordings on an idle Mac remain under investigation.

## 0.1.0 · Build 3 · Developer preview

Cancel local imports and relinks with ⌘. or the progress bar’s Cancel button. Quit can interrupt a cross-volume copy. Repeated Send commands keep the original transfer under control. Transfers from Wire now save immediately. Interrupted file and package imports use one recovery record per batch, checked against all readable projects and previous versions before cleanup. Existing untracked files stay untouched.

## 0.1.0 · Build 2 · Developer preview

Quit during a transfer into Edit now cancels or finishes the copy and then quits, instead of showing a blocking alert that left the app open. A transfer is saved as soon as it lands in Edit, so a crash no longer loses it. Returning to Edit keeps the editor in place, which cuts the switch from 231 to 91 ms in the debug build. See the [Round 15 review](.ai-learning/CRUCIBLE_2026-12-17_R15.md).

## 0.1.0 · Build 1 · Developer preview

First combined build of the six macOS tools. ShadowCode remains a separate project. Existing applications, libraries and credentials are left in place.

The shared workspace adds explicit transfers to Edit, a project media grid, a keyboard workspace menu and a guarded quit sequence. Round 14 covers project reopen, streamed pipe cleanup, the import helper and a packaged Capture accessibility check. See the [review](.ai-learning/CRUCIBLE_2026-12-17_R14.md) for remaining risks.
