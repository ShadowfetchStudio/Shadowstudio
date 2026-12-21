# Shadow Studio · R27 · 20 December 2026

[21 December 2026 · Endurance follow-up](R27_ENDURANCE.md) · The full package suite passed in one run. Voice, mixed media and fault injection passed. Edit completed with a missing runner summary. The original review below records the earlier evidence.

**Conditional local readiness. Hold public distribution.** The requested shared R27 handoff was absent. Snapshot a778230 preserves the unfinished R26 changes on 0f90a87. Fixture fix 67117ee and README correction 76cfc21 are local to crucible/r27. Build 23 retained. Four reviewers combined the ten protocol roles across engineering, QA, performance, UX, accessibility and independent acceptance. This run used the existing architecture.

## Defects and retests

- SS27-1 · High test reliability. The R26 fake worker wrote an event field where EngineWorker requires type and a terminal status. A completion could go unrecognized indefinitely. Replayed the invalid fixture separately. The new fixture emits progress, waits for explicit stale cancellation of request 1 during request 2 and completes or exits on a deadline. Focused, package and sanitizer passes confirm request 2 wrote its output. No production worker change in this fix.
- SS27-2 · Medium test setup. The first package run lacked Engine/.venv/bin/python. VideoShadowsCore reported 26 issues. Set STUDIO_PYTHON to the workspace projects/videoshadows/.venv/bin/python and reran both Video targets. All 52 passed. Keep the environment explicit in future worktrees.
- SS27-3 · Medium documentation. ReleaseTests.identityAndReleaseNotesMatch failed because the README named build 21 while the plist and changelog named 23. Updated the version and Voice export description. Repeated all 241 Clip tests including 18 skips. The identity check passed.

## Evidence

Raw logs in scratch/crucible-r27/shadowstudio/logs. The initial swift test -j 4 --no-parallel run failed. Combining unaffected targets in full with replacements in video and clip gives 888 passed, 46 skipped, zero remaining failures. No single green full rerun. Thread and address sanitizers each ran four focused Wire and Voice cases. Leak detection was disabled. System Contacts service connection errors appeared in the isolated logs. No manual volume tests.

The debug bundle used the existing R19 packaged engine after checking Engine sources were unchanged. Probe finished in 71.16 s under load. All six rooms had no missing, clipped or unnamed controls in the tested sets at both widths. Voice recovered from a blocked library. Reviewed compact dark Import and light Voice images. Capture, Voice, Stream, Download and Wire handoffs passed in new and returning processes. Transfer times ranged from 4.47 to 33.76 ms excluding preparation. These are automated timings. Source measurement was 66,951 lines.

Release encoder checks passed under load with 149 hardware frames offered and one software drop. After compilation both delivered 150/150 with zero drops, at 2705 and 2862 kbps respectively. Hardware acceleration confirmed and 150 numbered frames decoded in order. No long receiver continuity claim.

## Certification judgment

Release quality **78/100**. Extreme **7,150/10,000**. Scores start at zero and cover current evidence only. Prior R25 judgment was 89/100. No comparable R26 certification found.

| Evidence and remaining deduction | Release | Extreme |
|---|---:|---:|
| Recovery and cancellation passed. Endurance and physical disconnects pending | 20/25 | 900/1200 |
| Encoder repeat passed. Sustained memory and receiver latency pending | 16/20 | 800/1000 |
| Ten handoffs. Human first-use timing pending | 16/20 | 750/1000 |
| Target retests and focused sanitizers. Hosted suite pending | 13/15 | 950/1200 |
| Mock credential and file checks. Live migration pending | 8/10 | — |
| Local bundle only. Distribution signature, notarization and clean install pending | 1/5 | 100/500 |
| Room probes. VoiceOver by ear and contrast pending | 4/5 | 550/800 visual, 450/700 accessibility |
| Functional scope limited to tested rooms and media | — | 1200/1500 |
| Existing architecture and fixture reviewed. Wider dependency audit pending | — | 650/1000 architecture, 500/700 maintainability |
| Build notes repaired. Clean setup instructions need validation | — | 300/400 |

Product Excellence remains pending before and after. Automated room operations do not establish novice effort or distinctive value. No release, installation or push.
