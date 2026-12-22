# Shadow Studio · R28 · 21 December 2026

**Conditional local readiness. Hold public distribution.** Source 88cb64e on crucible/r28, from f8e02be. This round fixed a Voice export that could replace a good recording with a damaged one. No release, installation, signing or notarization was part of this round. **The installed R27 build 23 still has this defect.** Until a fixed build is installed, export to a new filename and listen to the whole recording before deleting anything.

## SS28-01 · High · data protection

| | |
|---|---|
| Reproduce | Export over an existing WAV with a truncated source, with a nonfinite final sample, or after cancelling before the write or a background export |
| Expected | The earlier export stays unchanged |
| Actual | All four paths replaced it, with eight recorded issues |
| Cause | The check decoded one frame. Cancellation was not passed to the background writer |
| Status | Verified for these four paths |

Export now copies to a staged file, checks the WAV container length and decodes through the end. It confirms that neither the source nor the destination changed, then replaces the destination through StudioKit's versioned exchange. Cancellation reaches the background writer. New exports and valid replacements still work. The Voice run had 153 passes and four skips.

A conflict at the exact moment of the final exchange, cancellation in the middle of a copy and removal of a physical drive are **unverified**. Some drives cannot exchange files safely. Save under a new filename there.

## Automated evidence

- Full suite: 890 passed, 46 skipped, none failed, in one run.
- The first hosted run, on 2cc4783, failed one test: `quitDeadlineCannotReopenClosedRooms`. Its fixed delays assumed a 50 ms deadline is always served before work that ends at 150 ms. Forcing the main thread past the deadline produced the same wrong expectation locally, although every save had finished and quitting was correct. What delayed the hosted runner is unknown, and 240 simulated stalls did not reproduce it. The test now waits for the deadline's reply and checks for a single reply. It fails when either late-work protection is removed. No application code changed. The full suite then passed again with 46 skips, and the separate AppKit quit checks passed. That hosted run stopped before the workflow script.
- Address and thread sanitizers: five focused tests passed under each. Leak detection was disabled. Isolated logs contained CoreData service warnings.
- The six-room probe passed at both widths with no missing, clipped or unnamed controls in the tested sets. It covered recovery from a blocked Voice library, shortcuts and accessibility actions. Compact light Voice and dark Import images were reviewed. It used the R19 packaged Import helper after confirming that the Engine sources were unchanged.
- Ten automated handoffs passed in new and returning processes. Transfers took 3.32 to 21.15 ms, excluding preparation.
- In a short Release check, hardware encoding averaged 2,717 kbps and software 2,862 kbps. Both delivered 150 of 150 frames with no drops, and the numbered frames decoded in order.
- Measured source is 66,997 lines.

## Endurance

| Workload | Result |
|---|---|
| Voice library | Passed 1,764 trim, restore and export cycles in 3,600.17 seconds. p95 was 53.03 ms. No model or live microphone. |
| Mixed media | Passed 222 MP4, MKV and MOV cycles in 14,412.78 seconds. At least 89 cycles dropped encoder frames, with a worst cycle of 86. Output overlap left three cycles' drop counts unreadable. The short encoder check above does not describe this load. |
| Two local receivers | Passed in 1,928.81 seconds. See below. |
| Edit with decoded preview | Passed 4,709 consecutive cycles and 471 exports in 28,802.53 seconds. Median cycle time was 193.91 ms, p95 370.54 ms and maximum 3,470.76 ms. Three cycles took over one second, all in the first 30 seconds. |
| Edit memory | Hourly medians settled from 39.4 to 33.5 MiB with no upward trend. The highest one-minute sample was 168.1 MiB and the process peak was 191.2 MiB. |

**Receiver faults.** The test injected throttling, resets, stalls and refused connections. All 21 recoveries succeeded, with a median of 0.7 s and a worst case of 11.7 s. For refused connections, that time starts when the 40-second refusal ends. The one-minute give-up took 60.9 s. The 1,908.27 s recording decoded with no errors, and no video frames or audio blocks were dropped.

The untouched route never restarted because of a fault. The test did stop and restart the whole stream once, which left that route idle for about 0.7 s between its two segments. Within the segments the longest gaps were 61 and 78 ms. This does not show uninterrupted service across the restart. Memory held steady.

The first receiver and editor runs were interrupted at 16:30 on 21 December. The second editor run was terminated at 17:56, in the same second that another app was force quit. The third crashed at 21:24 when the external drive holding it disconnected. None showed a test failure. All partial runs are excluded. The editor binary was built before the Voice change. It tests unchanged Edit code and says nothing about the Voice fix.

## Review

| Pass | Result |
|---|---|
| Destruction | Four export paths replaced a good file |
| Reconstruction | Staged, fully decoded and version-checked export, with tests that failed first |
| Acceleration | Encoder, handoff and long-run timings recorded. No speed change claimed |
| Refinement | The error names a damaged take and the guide explains recovery |
| Certification | Conditional. Named gates below remain |

The seven rounds covered requirements and architecture, function, edge cases, recovery, performance, visual and accessibility, and acceptance. Five contributors combined the ten protocol roles: coordinator, Code engineer, Studio engineer, performance reviewer and a separate acceptance reviewer, who conditionally accepted this narrow fix. This was not ten independent people. A later session, which wrote none of the code, checked the figures here against the raw logs.

## Certification judgment

Release quality **80/100**. Extreme **7,320/10,000**. Scores start at zero and cover this round only. R27 was 78/100 and 7,150/10,000 and is unchanged.

| Evidence and remaining deduction | Release | Extreme |
|---|---:|---:|
| Export protection, fault recovery and endurance. Physical drives and real networks untested | 22/25 | 980/1200 |
| Encoder and long-run timings. Mixed-media frame drops, no launch or energy study | 16/20 | 810/1000 |
| Ten handoffs. Human first-use timing missing | 16/20 | 750/1000 |
| Fail-first tests, one full suite and focused sanitizers. No coverage or mutation figures, hosted checks follow the push | 13/15 | 970/1200 |
| Export checks passed. Final exchange race and live credential migration unverified | 8/10 | — |
| Local bundle only. Developer ID, notarization and clean install not performed | 1/5 | 100/500 |
| Room probes. VoiceOver by ear and contrast pending | 4/5 | 550/800 visual, 450/700 accessibility |
| Tested rooms and generated media only | — | 1230/1500 |
| Reuses StudioKit publication. Wider dependency audit pending | — | 660/1000 architecture, 510/700 maintainability |
| Export guide updated. Clean setup unverified | — | 310/400 |

Product Excellence stays pending. First-time and returning human jobs were not tested.

## Follow-up: build 24, 22 December 2026

Build 24 was signed, notarized and installed after this round from b14c0a5. It carries the export fix. It also adds the microphone and camera entitlements, because `Resources/Shadowstudio.entitlements` had been empty since the merged app was created and Hardened Runtime refuses both devices without them. The package passed signature, ticket and Gatekeeper checks, a clean launch and quit, an Import engine start and a build 23 to 24 swap on copies. The warnings about build 23 above apply only to copies that were not updated. Scores are unchanged and public distribution stays on hold.

## Remaining risks

- Try build 24 with a real microphone and camera. Only its entitlements, launch and quit were checked.
- Test drive removal, a conflict during the final exchange and cancellation in the middle of a copy.
- Investigate encoder drops during long mixed-media sessions.
- Check real network interruptions, clean-Mac installation and VoiceOver by hand.

[Export guide](../docs/Guide.md#export-a-voice-clip) · [R27 endurance](R27_ENDURANCE.md)
