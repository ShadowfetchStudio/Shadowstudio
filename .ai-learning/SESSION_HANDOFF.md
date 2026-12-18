# Shadow Studio · engineering handoff

**Build 12 (round 16), conditional.** [Round 16 record](CRUCIBLE_2026-12-18_R16.md). Build 11's shared file publication is committed and its race tests fail on build 10. The R15 competing-load miss did not reproduce in the recreated harness (`scripts/competing-load`, copied from `scratch/crucible-r16/shadowstudio/tools`). Two simultaneous 4K60 writers starve VideoToolbox: Stream now switches that broadcast to x264. It also switches after 30 s of at least 30% VideoToolbox loss, seen once (run bd12a) while another agent's iOS Simulator run shared the media engine. A saved take that skipped a second or more says so. The VideoToolbox local recording is not switched and still loses most pictures under that load. Repeat with `LOAD=board2 tools/series.sh "tag wt default"` under the shared lock; read `received_share`, `restarts` and `recording_dropped`. Run scripts/probe.sh on the isolated debug bundle only. Keep the manual volume suite off in unattended runs. Do not use a password or grant disk access to run Crucible.

[Build 10 evidence](R15_FOLLOWUP.md#save-quit-and-timing--build-10) · Hold for release. Reproduce late timer startup separately from hardware encoder contention. Compare both callbacks using identical timestamps. Include a first wake delayed 8.97 ms at 30 fps followed by alternating zero and two milliseconds of jitter. Count early rejections and missed intervals separately. Then replay the recording and dual-publisher load. Keep the 28.5 fps threshold.

- Use a new test home, STUDIO_TEST_ROOT and CS_TEST_ROOT inside a disposable workspace directory. Run scripts/verify-quit.sh with the directory path. This process simulates system termination without logging anyone out. The packaged script tests ordinary quit, forced exit and reopen.
- The automatic suite leaves manual disk-image tests off. Never request elevated disk access from an unattended run. Real removable-volume interruption is still pending.
- Keep the two-frame TitleBackground.mov in the signed app resources and the SwiftPM resource bundle. The probe compares its bytes. The movie writer used for test media lives in Tests.
- If a draft save fails, check the visible warning, save the current script separately, and keep the prior recovery copy. Wire token rotation and the draft writer share StudioKit/PrivateFile.swift.

[Build 9 evidence](R15_FOLLOWUP.md) · Hold 8 because of the three-writer recovery failure. Exercise SaveInterruptionTests, ExportTests and ImportBoundaryTests before changing file publication or the helper queue. Use a disposable folder on the workspace volume. Keep disk image tests off. The two-hour loopback run began on 8. A synthetic 4K writer checks generated frames only. Default overlapping delivery, hosted checks, clean distribution, accessibility and first use need separate evidence.

To repeat the optimized encoder checks, set CS_TEST_ROOT to a disposable workspace folder and run scripts/verify-encoder-rate.sh. Both must emit their CBR line. Follow with swift test --no-parallel. No hardware or software rate threshold changed.

[Build 8 evidence](R15_FOLLOWUP.md) and [offline timings](PRODUCT_EXCELLENCE_R15.md) supersede build 7. The default encoder still misses the competing-load target. The optional x264 recording route passed at a higher CPU cost. Run the two-output fault test with STREAMSHADOWS_CPU_RECORDING=1 to select it. Keep test receivers on loopback. Check hosted results and a clean archive separately. Do not publish this preview.

Rebuild the debug test app before using probe.sh or quit-stress.py. Older probes could show a live Mac display inside a Stream preview. Current probes disable device startup and discard any attempt to render an unsafe Stream state. Check the log for the verified muted slate. Do not authorize disk or screen prompts for the window tests. Keep disk image tests off.

[Build 7 evidence](R15_FOLLOWUP.md) covers capture pacing, local and received motion, competing saves, toolbar visibility and [ten handoffs](PRODUCT_EXCELLENCE_R15.md). Inspect the timestamps of the unaffected destination. A live connection and a valid local recording both hid multi-second interruptions. Keep disk image tests off. The manual ExFAT attempt stopped at an authorization prompt. Never retry a refused mount or escalate it. Use the synthetic folder replacement and volume identity cases in the default suite. Watch the longest decoded interval in addition to the average. Keep the developer preview label until sustained recording and the distribution checks are verified.

Build 7 remains a developer preview. The local suite passed 744 with 41 skips. The packaged interface passed all six Help checks and both Capture label checks. All 86 exit cases reopened cleanly, but one Import helper outlived the app briefly. Investigate the startup and shutdown race. Repeat the receiver tests with the seven-picture limit and inspect the per-segment frame rate separately from gaps. The overload comparison remains below 95% delivery. Keep disk image tests disabled. The [guide](../docs/Guide.md) documents all six actions and recovery steps.

Active work continues here and in ShadowCode. Source revisions and initial counts are in Origins.json. Never reimport a source tree over the combined implementation.

- Start with Sources/Shadowstudio/Workspace.swift for navigation, ownership, transfer guards and safe shutdown. StudioSurface.swift owns the rail and toolbar. StudioProbe.swift is a debug-only integration check.
- The editor lives in Sources/ClipShadows. Capture uses Sources/SnapShadows. Import has a native client and UI under Sources/VideoShadows*, backed by Engine. Voice uses Sources/VoiceShadows and Resources/runtime. Wire uses Sources/WireShadows and WireFeedTransport. Broadcast controls and transport live in Sources/StreamShadows.
- Build with scripts/build.sh after the README setup. Use an isolated STUDIO_BUILD directory. Pass the printed debug app path and a scratch root to scripts/probe.sh. Use synthetic data in a disposable login session for hardware tests.
- Verify local-only media capture with MODE=silent SECONDS_TO_RECORD=105 scripts/endurance-recording.sh followed by an output directory. The generator records its own window. Do not enable the microphone or send real broadcasts.
- Run the full Swift suite and record explicit skips. Count open pipe ends from returned kernel entries. A capacity estimate cannot establish descriptor growth. Keep the current source count in the release notes. Preserve the macOS-only comparison separately.

- Quit stress: `python3 -B scripts/quit-stress.py <debug app> <scratch dir> --rounds 3`. It runs room-switch, transfer and SIGKILL scenarios and relaunches after each one to check integrity. `--scenario editloop:30` and `--scenario latency` time room switches. Workspace.quit waits for a transfer or import, saves and then quits. Only exports and tools ask the user, in a sheet. Never use an application-modal alert there, because it stalls main-actor work.
- Edit stays mounted behind other rooms (StudioSurface). It must remain hidden, disabled and outside the accessibility tree. Leaving Edit pauses and saves through ClipShadowsRootView's `active`.
- Run in-process accessibility queries on the main actor. Off-main queries make SwiftUI update off-main and trap.

## Next experiment

[Round 15 follow-up](R15_FOLLOWUP.md) covers interrupted import publication, copy cancellation and repeated commands. Keep tests for direct imports, explicit transfers and package imports together. Never infer ownership from absence in the active project. Use only the test bundle and generated media. Review older untracked media manually.


Start a longer capture and switch to Edit under export load. Interrupt the transfer and quit immediately. Relaunch and verify the movie, edit and absence of stranded helpers. Repeat with each room’s actual output. Compare equivalent workloads against each pinned build, including memory of helper processes. Independently audit account separation and permissions before preparing a signed release.
