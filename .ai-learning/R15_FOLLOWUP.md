# Round 15 follow-up · Shadow Studio

**Build 3, developer preview.** The [initial report](CRUCIBLE_2026-12-17_R15.md) remains the historical baseline. The published code under test was a1db057. The following 3d1f0f9 added a CI note. Tests used an M6 Mac mini with 24 GB, macOS 27.2.1, test-only bundle IDs and synthetic sources. No account, public stream or personal capture was used.

## Compare first

For the job of bringing material into an edit, the [Riverside project panel](https://support.riverside.com/hc/en-us/articles/38427310555933-Project-panel-in-the-editor) earns 10/10 on documented guidance. Entry, feedback, correction, returning to work and confirmation each earn 2. The guide covers previews, selection, filters and returning to finished work. There was no timed run of the competing binary. The guide grade contributes no points to Crucible.

## Evidence from the first milestone

| Check | Observation |
| --- | --- |
| Destruction | Killing build 2 at 0, 5, 10, 20, 40, 80 and 160 ms in three rounds left six unlisted 37 MiB copies. The previous harness accepted this. It now checks the signal or exit code, termination marker, helpers, saved project, media pool, clip references and unlisted files. Completed transfers receive a SHA-256 comparison. |
| Reconstruction | A private staging directory and a receipt cover import, relink and package installation through the project save. Recovery checks the dead process, directory identity, generated name, device, inode, size and modification time. Any unreadable revision defers withdrawal. Active, duplicate, legacy and previous projects are checked. Existing unrelated media remain untouched. |
| Forced quits | 28 of 28 same-volume kills reopened cleanly. 16 transfers persisted and 12 were absent. No partial or unlisted copy, lost caption, dangling clip or stranded helper. Two cross-volume runs of 14 forced quits each also passed using a separate mounted APFS disk image and a 389 MiB source. |
| Acceleration | With the blocking copy, 2 of 14 normal quits missed the 8 s bound. The other 12 had a 5,242 ms median. The cancellable copy passed all 14 with a 352 ms median and 820 ms maximum. Same-volume clones remain enabled. Two completed 389 MiB transfers matched the original SHA-256 after relaunch. Timings are debug measurements under concurrent load. |
| Refinement | 10 of 10 repeated transfers followed by Quit passed, median 375 ms and maximum 577 ms. 10 of 10 direct imports followed by Quit passed, median 297 ms and maximum 377 ms. The packaged accessibility walk found 38 labels, no missing expected capture labels and no unnamed buttons. A synthetic capture transferred and reopened, then 48 room switches completed during a separate synthetic recording. |
| Regression | The first full package run executed 275 XCTest and 339 Swift Testing cases successfully. 19 XCTest and 20 Swift Testing cases were skipped. The shared import task change then passed 26 focused Swift tests and the hardware bitrate case at 2,897 kbps against a target of 3,000. The earlier hosted failure delivered 14% of the expected frames. A local pass does not resolve this variability. |
| Size | Before this milestone the gross count was 64,417 lines. After safeguards and the debug probe it was 64,576 of the six repositories’ 67,129. This is 3.80% below the combined baseline and 0.46% above the Mac-only baseline of 64,282. The 15% target remains open. |

## Repeat the checks

Run `swift test --no-parallel` with an isolated scratch path. Build with `CONFIGURATION=debug ./scripts/build.sh` and use the printed test app path with `scripts/probe.sh "$app" "$scratch"`. Run `python3 -B scripts/quit-stress.py "$app" "$scratch" --only kill --source-seconds 9 --rounds 4`. For physical copying, point `--source-dir` to a disposable directory on a different volume, use `--source-seconds 96 --rounds 2` and run `--only transfer`, `kill`, `repeat`, `direct` and `complete` separately. Each invocation creates its own project. Keep generated media separate from the installed app and personal projects.

Initial local evidence is in the workspace under `scratch/crucible-r15-followup/log` including `kill-before`, `kill-ss3`, `cross-*`, `faster-*`, `complete-ss5`, `ss6-*`, `studio-full1`, `test-ss6` and `probe-ss6`. Retain summary logs after clearing the generated media and build caches.
