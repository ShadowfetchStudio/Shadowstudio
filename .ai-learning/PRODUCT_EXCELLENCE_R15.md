# Shadow Studio · ShadowCode Product Excellence Score

**Hypothesis** — A creator should be able to bring a selected asset or headline into the open edit and find the same result after relaunch.

December 18, 2026 · Apple M6 Mac mini, 24 GB, macOS 27.2.1. Build 5 (428c421) and build 6 ran the same five synthetic jobs from scripts/workflows.sh. Each phase ran once per build. See the [engineering checks](R15_FOLLOWUP.md) for separate endurance and recovery evidence.

### Comparison first

The [Riverside project panel guide](https://support.riverside.com/hc/en-us/articles/38427310555933-Project-panel-in-the-editor) scored 10/10 on documented entry, feedback, correction, return and confirmation. Each step earned 2/2. This is a benchmark for guidance only. No competitor timings or hands-on score are available.

## Five workflows

Each cell is one successful preparation and transfer in milliseconds, shown separately. The model selected the source room from Edit and issued one transfer after preparing the fixture. The app returned to Edit automatically. This took two room changes and zero app changes. The fresh pass also tried an empty transfer in each room. Each failed without changing the edit. After preparing content, every retry succeeded. Each returning pass resumed the previous project and transferred new content.

The runner reopened the project after each transfer, compared clips and captions and checked the media copies byte for byte. It used stored fixtures in place of a real capture, dictation or broadcast. Counts refer to model actions. Human clicks, comprehension and time to find a control remain unmeasured.

| Task | New before | New after | Returning before | Returning after |
| --- | --- | --- | --- | --- |
| Add the last screenshot | 0.9 + 25.1 | 1.7 + 12.6 | 0.4 + 11.5 | 0.4 + 13.9 |
| Place a saved voice clip | 61.3 + 35.0 | 38.6 + 22.9 | 36.5 + 26.5 | 64.1 + 25.9 |
| Add the stopped recording | 242.7 + 18.8 | 228.9 + 9.0 | 226.9 + 8.3 | 227.2 + 9.1 |
| Add a selected import | 532.1 + 6.7 | 257.1 + 4.5 | 304.5 + 10.1 | 308.6 + 4.5 |
| Turn the selected headline into a caption | 552.8 + 1.6 | 425.9 + 1.3 | 555.6 + 18.1 | 415.5 + 2.2 |

## Evidence and points

Feature count earns 0 points. Give each score a reason and a reproducible reference.

| Category | Cap | Before | Before evidence | After | After evidence |
| --- | ---: | ---: | --- | ---: | --- |
| Workflow efficiency | 25 | 20 | Ten persisted results with one transfer each | 20 | The same ten passed with empty selection recovery |
| Usability | 20 | 15 | The menu tracked recording and pauses, but some prompts named an old app | 17 | Corrected permission guidance and explicit picture warnings. No novice sessions |
| Reliability | 15 | 10 | Repeated quit recovery passed but interrupted motion and competing saves were unsafe | 12 | Staged and competing file tests passed. Hidden windows still interrupt motion |
| Performance | 15 | 11 | Editor soak and motion samples include long holds and slow audio mode | 12 | 20-minute system audio test at 59.96 fps. Handoff times varied and unsampled inputs remain |
| Visual craftsmanship | 10 | 7 | Compact and large window probes retained the timeline and inspector | 7 | Compact light and dark Capture screens reviewed. Capture lists repeat the latest item |
| Distinctive value | 10 | 7 | Five tools deliver to one edit without a file round trip by the operator | 7 | The benefit repeated. No timed comparison with a competing editor |
| Accessibility | 5 | 3 | 38 labels found in the sampled window | 3 | Same tree check in build 6. Spoken output and complete keyboard-only journeys pending |

## Review record

**Product judgment · 73 → 78 of 100.** Release readiness is scored separately.

- Engineering found real interruptions in delivery, competing writes and receiver startup. The additional file and capture checks matter more than the small differences in single-pass transfer times.
- Product design should explain exactly which media will enter Edit. The dark Capture view repeats the recently saved item and leaves most of the right side unused. Compare a single selection with a larger preview.
- The clean project and its reopened state both retained all expected content. First use by an independent person and spoken accessibility remain pending.
- The recording writer recovered brief stalls. A more aggressive request loop while the window was hidden failed to restore reliable pictures. Keep the source boundary and warning.
- Distribution remains conditional on the final signed archive. General release remains blocked on recording evidence. Device, account and removable-volume coverage is incomplete.

## Build 7 follow-up

The same synthetic handoffs ran in a new project and after reopening. The first Capture job took the latest image. The returning job deliberately chose an earlier saved image after trying a missing file. The missing file left the edit unchanged. All ten successful transfers reopened with the expected content. Values show preparation and transfer in milliseconds. These are one pass per condition.

| Job | New | Returning |
| --- | ---: | ---: |
| Capture | 0.6 + 13.3 | 0.6 + 13.0 |
| Voice | 47.1 + 25.4 | 30.6 + 27.1 |
| Recording | 223.7 + 16.7 | 224.3 + 8.5 |
| Import | 442.3 + 4.8 | 312.3 + 4.3 |
| Headline | 517.4 + 1.4 | 480.7 + 1.7 |

The debug app let the accessibility probe add an earlier capture from its own row, restore the editor toolbar, save and reopen. Two Capture samples found the expected labels and no unnamed buttons. The duplicate latest item is gone. Large windows still leave unused space below a short list. The earlier review remains above. Separate user sessions and spoken output remain pending.

### Final local candidate

The inspector test failed before separate storage keys, then passed for Edit, Import and Wire. Help now shows the merged application’s support routes across rooms. The five new/returning handoffs repeated successfully. Transfer times alone, in milliseconds, were 11.56/9.83 for Capture, 24.37/22.36 for Voice, 9.06/8.08 for recording, 3.83/4.36 for Import and 1.80/1.95 for a headline. The operator’s selection time is unknown.

The revised toolbar prevented access to hidden editor actions, but the median return took 84.33 ms against 73.62 ms with leaked controls. The bounded streaming prototype shortened the worst picture gap to 129 ms while still missing the delivery target. Keep the existing 78-point judgment. The measured gains do not establish performance parity, independent first use or spoken accessibility.

## Build 8 follow-up

Each cell is preparation plus transfer time in milliseconds from one local run. Each task ended with a persisted update in Edit.

| Job | New | Returning |
| --- | ---: | ---: |
| Add a saved capture | 0.6 + 14.3 | 0.4 + 12.2 |
| Add a voice clip | 44.9 + 25.9 | 38.3 + 25.5 |
| Add a finished recording | 261.2 + 12.3 | 229.7 + 10.4 |
| Import an item | 425.5 + 5.3 | 462.1 + 7.8 |
| Add a headline | 406.1 + 1.5 | 444.9 + 2.0 |

The engineering review found and fixed helper shutdown races and indefinite waits. The design review kept CPU recording optional because the extra demand is measurable. A new user can still miss that setting and encounter frame loss under heavy load. The clean-project runs used a controlled fixture. Spoken review and independent discovery remain open. Retain 73 → 78 on the product scale. The release blocker is tracked separately.

## Build 9 follow-up

Each entry is one preparation plus one transfer in milliseconds. The same synthetic workflows reopened the project and checked saved files. Other tests were running. Treat small differences as inconclusive.

| Job | New | Returning |
| --- | ---: | ---: |
| Add a saved capture | 0.9 + 43.8 | 1.0 + 18.2 |
| Add a voice clip | 60.6 + 31.0 | 48.5 + 27.2 |
| Add a finished recording | 238.2 + 43.6 | 234.1 + 29.5 |
| Import an item | 478.6 + 7.6 | 443.4 + 23.5 |
| Add a headline | 472.0 + 2.2 | 470.2 + 2.4 |

Engineering found an Import completion could be lost in a burst and another editor’s file could be mistaken for an interrupted recording. The new fixtures preserve completion order and other saves. Design review checked the recovery message, the separate inspector states and the exact recent-file action. Clean-profile review checked all six Help destinations and two Capture accessibility trees. Independent first use and spoken feedback are still pending. Retain the earlier 73 → 78 product assessment until there is additional task evidence.

Alternating two local build 9 revisions within each room reduced the effect of other workloads on the quit comparison. Median exit time across the nine cases was similar at 122.7 and 123.6 ms. One 3,063 ms first Import exit remains a usability concern. No project or transfer failed during the two 72-quit comparisons.
