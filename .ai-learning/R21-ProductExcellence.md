# Shadowstudio · ShadowCode Product Excellence Score

**Hypothesis** — Each room should send a selected item to Edit without an export or file picker, including after relaunch.

Build 18 (4792e37) and Build 19 (f4025ad), Apple silicon Mac mini, macOS 27.3. Two paired runs each in ABBA order using scripts/workflows.sh on synthetic media. Values are median milliseconds from selection through transfer. Each cell represents two successful single transfer commands, each switching once to Edit with no application switch. Fresh runs also try an empty transfer, check for a recoverable issue and verify the project remains unchanged. These are controller timings and action counts. Human discovery and preparation time remain unmeasured.

## Five workflows

All 40 paired transfers persisted. The returning Voice transfer was 4.46 ms faster and the new Wire transfer was 2.82 ms slower. With two observations per cell, these differences warrant a repeat before drawing conclusions. The earlier single runs under concurrent builds were more variable. See `logs/flow-before`, `logs/flow-after`, `logs/paired-before` and `logs/paired-after` under the R21 evidence root.

| Task | New before | New after | Returning before | Returning after |
| --- | --- | --- | --- | --- |
| Add a saved still | 10.71 ms | 8.38 ms | 8.73 ms | 8.65 ms |
| Add a Voice take | 16.01 ms | 16.11 ms | 21.64 ms | 17.18 ms |
| Add a Stream recording | 4.45 ms | 4.65 ms | 4.40 ms | 4.38 ms |
| Add imported media | 4.19 ms | 3.55 ms | 4.14 ms | 4.41 ms |
| Use a Wire headline as a caption | 1.97 ms | 4.79 ms | 3.27 ms | 4.86 ms |

## Evidence and points

The checker records 71 points before and 76 after. Both reviews remain incomplete because distinctive value lacks a measured comparison. No normalization was applied.

| Category | Cap | Before | Before evidence | After | After evidence |
| --- | ---: | ---: | --- | ---: | --- |
| Workflow efficiency | 25 | 22 | All five jobs persisted across relaunch. One transfer per selection. | 22 | Same five transfers with byte or caption checks and no additional navigation. |
| Usability | 20 | 16 | Empty selections recover in place. Conflicting Edit commands could both start. | 17 | Export controls honor other work. Empty selections still recover. Unassisted discovery pending. |
| Reliability | 15 | 9 | Six reproduced failures include reference deletion and lost Import sessions. | 13 | Focused regressions, recovery and packaged Quit checks passed. Extended receiver testing pending. |
| Performance | 15 | 12 | Baseline probe took 43.50 s with 297.7 MiB peak sampled RSS. | 12 | 47.31 s with 228.6 MiB sampled peak. Wire repeated metadata fell to 17,800 bytes. Concurrent load limits timing comparisons. |
| Visual craftsmanship | 10 | 8 | Compact dark Import and the six-room probe retain a consistent rail and detail panels. | 8 | Compact light Voice and Stream and dark Import remain readable. Long paths truncate. |
| Distinctive value | 10 | pending | No timed alternative. | pending | No timed alternative. |
| Accessibility | 5 | 4 | Baseline probe checks keyboard shortcuts, labels and compact geometry across six rooms. | 4 | All twelve room and size checks pass. VoiceOver by ear remains pending. |

## Review record

- Engineering, failure tests and performance — See the R21 Crucible record and logs paired-before and paired-after.
- Product design, native fit and accessibility — Controls retain their native presentation. Compact checks passed. VoiceOver listening remains open.
- First use with clean settings and a returning user — Each project survived a new process. No recruitment or user observation was performed.
- Alternative, comparable task, source and date — A Finder export and reimport comparison remains pending. No distinctive-value points assigned.
- Security or data-loss blockers and distribution checks — No data loss observed in the tested transfers. Developer ID distribution remains unverified.
- Biggest remaining friction, discarded approach and next experiment — The handoff still requires identifying the right source. Measure unassisted selection and recovery before changing navigation.
