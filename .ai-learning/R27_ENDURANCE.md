# Shadow Studio R27 endurance · 21 December 2026

Source 598082c, build 23. The complete debug package suite passed in a single fresh invocation with 888 passes and 46 skips after setting STUDIO_PYTHON. This supersedes the earlier combined retest for the same source.

| Workload | Result |
|---|---|
| Voice library | Passed 1,760 synthetic trim, restore and export cycles in 3,600 seconds. p95 was 53.68 ms. No model or live microphone was used. |
| Edit with decoded preview | The eight-hour workload recorded 4,686 consecutive cycles and 469 exports. Median cycle time was 182.51 ms and maximum was 2,807.58 ms. The final CSV row was at 28,794.55 seconds before the final scheduled sleep. The parent runner was interrupted. The original worker continued, and the kernel exit event recorded zero. The normal Swift Testing summary was lost, so this is workload evidence only. |
| Mixed media | Passed 229 cycles in 14,404.87 seconds across MP4, MKV and MOV. The first interrupted attempt is excluded. The run included encoder drops. |
| Two local receivers | Passed in 1,939.72 seconds. All 21 recoveries succeeded with median 0.6 s and maximum 27.7 s. No unaffected-route restarts. Longest measured gaps within the two clean segments were 44 and 46 ms. The 1,933.821 s recording decoded with zero errors. |

Local evidence is under scratch/crucible-r27/endurance in suite, voice, edit, mixed2 and fault. Run [the editor test](../README.md#build-and-verify) with CS_SOAK_SECONDS=28800 and CS_SOAK_PREVIEW=1. For the other Release tests use studioEndurance with VOICESHADOWS_SOAK_SECONDS=3600, testEnduranceMixedMedia with STREAMSHADOWS_ENDURANCE_SECONDS=14400, and testStreamSurvivesInjectedNetworkFaults with STREAMSHADOWS_FAULT_SOAK_SECONDS=1800 and STREAMSHADOWS_FAULT_SOAK_OUTPUTS=2. Use separate disposable roots.

This local fault test does not establish uninterrupted service across segment boundaries, every receiver configuration or real networks. Live VoiceOver and physical volume interruption remain unverified. The [original review](CRUCIBLE_R27.md) retains its original score.
