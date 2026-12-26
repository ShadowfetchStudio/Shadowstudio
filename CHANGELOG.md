# Changes

## 0.1.0 · Build 25 · Unreleased

- Import checks a restored queue before switching libraries. A withdrawn backup can no longer take precedence over a newer choice. Conflicting copies are kept for recovery.
- When recovering an interrupted export, Import rechecks its files and receipt before recording completion, including after a wait for the database.
- Edit checks that a waveform or a silence review still belongs to the selected recording. Cancelling a queued scan releases the listener while active readers finish safely.
- Production remains paused. The hosted reader crash and distribution review are still open.

- Wire notifications work, photo details no longer replace a story's headline, feed dates and decimals read correctly, and backups no longer need a separate Python.
- Wire, Capture and Import follow the Mac's light or dark setting after a dark room.
- Import opens a restored library, offers recovery when its library is damaged, shows whole preview images and removes the private details it recognizes from support reports.
- Voice recovers a take that was cut off and keeps a previous copy of its index.
- Edit opens faster, returns to the playhead after the timeline has moved, accepts more subtitle files and can move projects and unused media to the Trash. Its button to the broadcast room is now **Open Stream**.
- Stream removes a live audio delay after a late delivery and keeps scenes or profiles it cannot read. New recordings and replays are named Shadow Studio. Older ones stay in the Library.
- Finished and failed jobs are announced to VoiceOver, and faint status text is darker in light mode.
- Help can save a support report and explains how to remove the app. The Guide lists the [known issues](docs/Guide.md#known-issues).

## 0.1.0 · Build 24 · Developer preview

- Signed builds can request microphone and camera access again. Earlier signed Studio builds lacked the two entitlements macOS requires, so Voice, Capture and Stream could not use those devices.
- Voice validates staged WAV exports through the last decoded frame and rejects truncated RIFF containers and nonfinite samples. A cancelled export checks cancellation before publishing. A conflicting destination change can stop replacement. See [R28 verification](.ai-learning/CRUCIBLE_R28.md).

- A delayed cancellation from an earlier Voice render no longer stops a subsequent render.
- Wire limits OpenClaw connection probes to supported local addresses. New and updated Wire Keychain entries stay on this device.
- [R27 verification](.ai-learning/CRUCIBLE_R27.md) covers the corrected Voice test worker, build documentation and [endurance runs](.ai-learning/R27_ENDURANCE.md).

## 0.1.0 · Build 23 · Developer preview

- Voice clip export now validates audio decoding (`>= 8 kHz` and a readable audio converter) and decodes a probe frame before replacing an existing export or returning on a same-path export.
- Disabling or closing a stalled multistream route now keeps its `SIGKILL` escalation timer alive even after the route writer is released, preventing orphaned FFmpeg processes.
- `EngineWorker.render` now honors Swift `Task` cancellation directly.

## 0.1.0 · Build 22 · Developer preview

- Voice clip export now verifies the source audio is readable and contains at least one frame before replacing an existing export, protecting prior exports from corrupt or 0-frame files as well as empty files.

## 0.1.0 · Build 21 · Developer preview

- Voice preserves your existing export if the source clip is empty. [Check the source and retry](docs/Guide.md#export-a-voice-clip).
- [Local verification](.ai-learning/CRUCIBLE_2026-12-20_R23.md) covers recovery, room handoffs, encoder delivery and remaining release checks.

## 0.1.0 · Build 20 · Developer preview

- Voice now asks you to finish queued imports, take analysis and clip exports before quitting.

## 0.1.0 · Build 19 · Developer preview

- Keep Import responsive after cancelling a request, and check every room before closing during Quit.
- Prevent overlapping Edit jobs, protect active Voice references and handle mono Stream audio correctly.
- Bound repeated Wire metadata and preserve existing files when publishing on supported volumes.

## 0.1.0 · Build 18 · Developer preview

- Capture now finalizes valid static-screen recordings when stopping under momentary encoder backpressure instead of failing on the optional duplicate tail frame.
- Edit's audio waveform analysis cancels and releases stalled `AVAssetReader` reads promptly so scan slots cannot leak, and subtitle imports reject non-regular files (such as FIFOs) and files over 10 MB before reading.
- Wire clamps imported backup preferences (`refreshMinutes`, `maxPerDesk`, `lookbackHours`, `bridgePort`, `readerSize`) to safe bounds and caps discarded chunked redirect bodies at 4 MB.
- Voice no longer reuses a warm engine worker with an unanswered cancel timer, preventing a delayed cancel escalation from terminating a subsequent render.
- Import's `EngineClient` replaces ObjC `FileHandle.availableData` with POSIX `read` and releases continuations and tasks cleanly on `deinit`.
- Stream tears down `FLVReader`, `DestinationHub`, `PublishingConnection`, and phase state when encoder launch fails, isolates multistream `RouteWriter` stdout to `/dev/null`, and stops any superseded `SCStream` on concurrent capture starts.

## 0.1.0 · Build 17 · Developer preview

- Hardware streams and replays now start with matching audio and video timestamps, even when one encoder starts late.
- Stop now lets VideoToolbox finish the pictures already in progress. The stream still skips pictures that exceed its latency limit.
- Stream frees memory after each reconnect attempt during long broadcasts.
- Moving the playhead updates the timecode, needle and editing actions without refreshing the entire document.
- Dragging a clip reuses the available spaces on its track. Linked captions update when you finish trimming.
- Adding media or a headline from another room lets you keep working while Edit finishes saving.
- Press ⌘J in Edit to jump to a frame. The timecode field accepts seconds and shows the project frame rate.
- Stream prepares the hardware encoder before accepting live frames. Short timer delays no longer build into a persistent sending delay.
- With automatic reconnect on, Stream can retry with x264 if a custom FFmpeg build rejects a required hardware streaming filter.
- Panning and jumping on long timelines reuse visible content. Narrow clips stay selectable. Increase Contrast and Differentiate Without Color strengthen selection outlines.
- Recordings use a bounded buffer for brief stalls. BT.709 color information follows the picture through both recording encoders.
- Capture gives a paused window a chance to resume before ending the take. If the source stays silent, it preserves the usable portion and warns you.
- Voice offers **Try Again** if it cannot prepare a script for generation. Check free space and folder access first.
- Subtitles in new copies of the **Alpine Light** sample sit below the lake's reflection on a shaded background.
- If a disk fills, the notice keeps the reason for stopping even when the recording also skipped frames. Use **Recover Copy** for an interrupted take.
- Import opens directly in Discover. **Get Started** focuses the address field. An invalid toolbar address leaves your draft in place.

## 0.1.0 · Build 16 · Developer preview

- Cancelling a stalled export releases the editor even if the system media reader takes longer to stop. Timed-out reads follow the same path.
- Stream snapshots wait for the four sample recordings. Capture tests use 30 fps for the blank-window recovery check.

## 0.1.0 · Build 15 · Developer preview

- Command-S and Retry Save now queue disk work immediately so you can keep editing. Room switches and focus changes use the same writer. Project switches and Quit still wait for the latest revision.
- The editor reuses timeline length and split eligibility across controls as the playhead moves. Edits, recovery and Undo invalidate cached results.
- The packaged accessibility check waits for Voice to finish opening before evaluating a simulated library failure.

## 0.1.0 · Build 14 · Developer preview

- Quitting immediately after opening Import no longer waits up to 8 seconds for a cold-starting download helper to read stdin before terminating it; `quit-stress` now clears 96/96 quits with 0 timeouts.
- Reset preview throttle state when `FrameCompositor` stops and harden `CapturePipelineTests` idle-preview coalescing across slow CI runners.

## 0.1.0 · Build 13 · Developer preview

- If VideoToolbox cannot create a compression session or blocks the hardware writer queue under media-engine saturation, Studio now treats it as hardware starvation, isolates each stream attempt on its own writer queue, and finishes the broadcast with x264 without waiting for the stalled hardware queue to unblock.
- Keep **Add Last Recording** visible in compact Stream windows (`1120×702`) by placing it on the leading side of the toolbar like Import.

## 0.1.0 · Build 12 · Developer preview

- If another app saturates the Mac’s media engine and VideoToolbox stops returning stream frames, end that attempt after six seconds and reconnect with x264 for the rest of the broadcast. Earlier builds retried the same hardware session and stayed offline until the other work stopped. Do the same when VideoToolbox still returns pictures but loses at least 30% of them for 30 seconds in a row. The saved encoder choice is unchanged. A starved hardware session is released off the video queue so the x264 attempt can start at once.
- When a saved Stream recording skipped at least one second of pictures, say so after saving. The file repeats pictures to keep its frame rate, so it still plays at full rate.
- The fault soak records encoder, send and local-recording drops and the live encoder every 15 seconds. The constant-rate recording output hides dropped pictures, so count them separately.

## 0.1.0 · Build 11 · Developer preview

- Export and recording share one replacement routine. If another program saves over the destination immediately after Studio's exchange, Studio keeps the earlier file as “(previous)” and recovers its own new output instead of reporting the other file as its own. Crash cleanup never removes a file displaced during the exchange.
- Keep **Add Selected Download** visible in narrow windows. Let the Wire reader shrink with its inspector open so all six room buttons remain on screen.
- Apply each room’s appearance while it is active. Make the Voice timer, level readout and sidebar labels easier to read. Voice offers a library switch only when the choice can take effect.
- Name marker options and distinguish seconds from frames for photo duration in Edit.
- Align the Stream frame clock to its scheduled start. A delayed first callback no longer shifts the remaining frame boundaries. Sustained delivery under load remains under review.
- Test synthetic Voice and Stream inputs, repeated transfers across launches, compact button bounds and recovery from an unavailable library. Keep encoder starvation and encoder loss separate in timing reports.

## 0.1.0 · Build 10 · Developer preview

- Quit now offers to stop and save a Capture recording. Cancel keeps recording. Studio stays open if the save fails. During a system shutdown Studio requests a save automatically.
- Wait for a transfer to stop before closing the project. A delayed response to a timed-out system quit cannot close Studio later.
- Voice shows a failed autosave next to the script. A second window cannot silently replace the saved text simply because its clock is ahead.
- Keep separate recovery copies of unrecognized drafts. Check the destination before replacing a private file. Refuse unexpected directories, links and stale Wire token rotations.
- Capture and Stream share the screen access request. After a denial, opening System Settings is an explicit choice.
- Correct a repeating timer that could move a broadcast out of its intended frame interval on long Apple silicon sessions.
- Edit reads one bundled black track for stills, titles and gaps. Opening a project no longer leaves a one-second movie in temporary storage.
- Remove unused methods, including an unbounded recording finalizer. The active recording path still has its timeout and recovery checks.

## 0.1.0 · Build 9 · Developer preview

- Preserve other edits when several applications save to the same recording name. If recovery names are taken, choose the next free one.
- Check the folder before finishing a recording or deleting a partial take. Moving the folder and recreating its old path must leave the replacement folder alone.
- Import keeps completion messages during a burst of progress updates. When the window falls behind, it lets the helper wait for space.
- Read long messages in one pass. Discard an oversized line through its final newline. A broken input pipe now closes the stalled helper.
- Check low-motion live video in the optimized build on CI. Keep both encoder checks and their existing thresholds.

## 0.1.0 · Build 8 · Developer preview

- In Stream, choose **Record with x264 (CPU)** to keep VideoToolbox available for broadcasts and capture. The choice is saved in profiles. The default remains unchanged.
- Finish shutting down Import before quitting. Late window refreshes cannot reopen the helper after shutdown starts.
- Keep timeouts and Quit responsive when the Import helper stops reading a large request.
- Release completed background jobs and interrupt a waiting player when the media helper restarts. Keep early results until the right caller can claim them.
- Keep the debug window tests off live screens. Require a muted synthetic slate, render only Studio’s own views and leave system capture shortcuts alone.
- Check the low-motion stream using the same timer settings as the compositor. Report the number of frames offered and received alongside the existing bitrate limits.

## 0.1.0 · Build 7 · Developer preview

- Add a specific saved capture to the current edit. If the selection disappears, pick it again. Studio never substitutes the latest capture for a missing selection.
- Keep inspector visibility separate in Edit, Import and Wire. Point Help, updates and support to the merged project in every room.
- Limit video waiting inside the live hardware encoder. Count discarded submissions and ask for a fresh keyframe after a missing sample. Competing encoders can still lower delivery below target.
- Hide editor controls in other rooms and restore them on return. Expose the filename and action to assistive technology.
- Keep frames across small timer variations. Restart timing when the requested frame rate changes.
- Show recent encoder progress, including a stalled picture, and keep severe loss visible when a second warning is less urgent.
- Check actual pictures on the unaffected receiver during network failure tests.
- Reject fractional protocol versions and handle oversized duration and transfer values without integer overflow.
- Share native file and folder panels across rooms while retaining the file types, prompts and directory choices for each action.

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
