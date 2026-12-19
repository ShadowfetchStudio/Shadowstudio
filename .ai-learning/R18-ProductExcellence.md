# Shadowstudio · ShadowCode Product Excellence Score

**Hypothesis** — Can creators send material to Edit and continue working while their project is saved?

19 December 2026 · Build 14 (75e8e61) and build 16 (2d20547), Mac mini M6, macOS 27.3. See the [Crucible record](R18-Edit.md) for test limitations, code changes and engineering assessment.

## Five workflows

One controller run per build and phase using scripts/workflows.sh. Each cell gives setup + handoff milliseconds. From Edit, select a room, then send the prepared selection. Two room switches including automatic return, no app switch. Fresh trials deliberately attempt an empty transfer before retrying with a selection. Returning trials use new material in the reopened project. Timings include engine startup and competing host activity. No human task time was measured.

| Task | New before | New after | Returning before | Returning after |
| --- | --- | --- | --- | --- |
| Add a capture | 26.92 + 100.55 | 408.50 + 467.17 | 1.02 + 26.54 | 16.06 + 164.52 |
| Send voice audio | 148.86 + 54.80 | 710.38 + 213.55 | 15.55 + 48.66 | 78.21 + 197.68 |
| Add the last recording | 502.20 + 55.33 | 671.02 + 75.13 | 274.06 + 26.48 | 303.10 + 86.00 |
| Send a local download | 14642.33 + 171.69 | 3901.54 + 28.05 | 721.47 + 11.62 | 3927.59 + 26.33 |
| Add a headline as a caption | 4604.95 + 42.23 | 866.74 + 47.82 | 497.66 + 2.39 | 803.33 + 42.99 |

## Evidence and points

Feature count earns 0 points. Give each score a reason and a reproducible reference.

| Category | Cap | Before | Before evidence | After | After evidence |
| --- | ---: | ---: | --- | ---: | --- |
| Workflow efficiency | 25 | 22 | Five persisted handoffs, blocking Save | 23 | Immediate Save submission and shared autosave during switches |
| Usability | 20 | 17 | Some save waits have little feedback | 19 | Editing can continue during a save and stalled export cancellation |
| Reliability | 15 | 13 | Build 14 quit and recovery tests | 14 | Queued edits, Undo and revision conflict coverage |
| Performance | 15 | 11 | Repeated scans, blocked main actor | 13 | Faster queries and submission, loaded outliers remain |
| Visual craftsmanship | 10 | 9 | Existing compact and wide layouts | 9 | Compact and wide evidence in Crucible record |
| Distinctive value | 10 | 9 | Five rooms deliver directly into one edit | 9 | Same-room reuse and project identity persist |
| Accessibility | 5 | 4 | Existing roles and help | 4 | Live clip announcement and keyboard search, other rooms checked via AX |

## Review record

See [R18 Edit certification](R18-Edit.md) and the [prior product assessment](PRODUCT_EXCELLENCE_R15.md). Different builds have different baselines. Feature count earns zero. The comparison with [Riverside project organization](https://support.riverside.com/hc/en-us/articles/38427310555933-Project-panel-in-the-editor) from the December 18 review remains a guidance benchmark. No competitor speed comparison was performed.
