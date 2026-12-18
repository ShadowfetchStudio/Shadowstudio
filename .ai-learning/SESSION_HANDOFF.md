# Shadow Studio · engineering handoff

Active work continues here and in ShadowCode. Source revisions and initial counts are in Origins.json. Never reimport a source tree over the combined implementation.

- Start with Sources/Shadowstudio/Workspace.swift for navigation, ownership, transfer guards and safe shutdown. StudioSurface.swift owns the rail and toolbar. StudioProbe.swift is a debug-only integration check.
- The editor lives in Sources/ClipShadows. Capture uses Sources/SnapShadows. Import has a native client and UI under Sources/VideoShadows*, backed by Engine. Voice uses Sources/VoiceShadows and Resources/runtime. Wire uses Sources/WireShadows and WireFeedTransport. Broadcast controls and transport live in Sources/StreamShadows.
- Build with scripts/build.sh after the README setup. Use an isolated STUDIO_BUILD directory. Pass the printed debug app path and a scratch root to scripts/probe.sh. Use synthetic data in a disposable login session for hardware tests.
- Verify local-only media capture with MODE=silent SECONDS_TO_RECORD=105 scripts/endurance-recording.sh followed by an output directory. The generator records its own window. Do not enable the microphone or send real broadcasts.
- Run the full Swift suite and record explicit skips. Count open pipe ends from returned kernel entries. A capacity estimate cannot establish descriptor growth. Keep the current source count in the release notes. Preserve the macOS-only comparison separately.

## Next experiment

Start a longer capture and switch to Edit under export load. Interrupt the transfer and quit immediately. Relaunch and verify the movie, edit and absence of stranded helpers. Repeat with each room’s actual output. Compare equivalent workloads against each pinned build, including memory of helper processes. Independently audit account separation and permissions before preparing a signed release.
