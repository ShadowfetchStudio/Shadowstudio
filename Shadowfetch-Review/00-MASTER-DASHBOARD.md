# Shadow Studio · Review Board dashboard

Updated on 23 December 2026, for `review/ss-shell` at bcfc1a0. The numbers come from `13-DEFECT-REGISTER.md`, `16-REGRESSION-REPORT.md` and the reviewers' reports `02` to `12`. Nothing here is a result until it cites evidence.

| | |
|---|---|
| Phase | The corrections after Round 4 are done. The Chief's final review is next |
| Round | 4 was the last full round. The CISO, QA and Performance checked again after it |
| Baseline | 7e8ded5 |
| Commit checked in Round 4 | 0ac90d2 |
| Last complete local check | cc615d0. Every step passed |
| Newest commit | bcfc1a0. After cc615d0 it changes only tests, `scripts/test-interface.sh`, the GitHub workflow and debug code |
| GitHub's checks | bcfc1a0: the rooms job passed on macOS 27.0.1. The mac job was still running when this was written. No run has passed in every step yet |
| Open P0, P1 and P2 | No engineering fault. SS-025 (P2) waits for the owner's licence decision |
| Open P3 | SS-125 (one path), SS-114 (test setup without a reviewer) and SS-113 (housekeeping) |
| Weighted score so far | 97.65, or 97.80 when GitHub's checks pass |
| Distribution gate | Open. The licence decision for x264, x265 and FFmpeg is not made (SS-025) |
| Verdict | Pending. It belongs to the Chief |

## Defects

The register holds 124 defects in 125 entries. SS-023 and SS-088 are one fault with two numbers, and it counts once. No defect is rated P0.

| State | P1 | P2 | P3 | P4 | Total |
|---|---:|---:|---:|---:|---:|
| Verified by running (11 of them with a part checked by reading) | 5 | 32 | 69 | 10 | 116 |
| Checked by reading only (SS-071, SS-098, SS-123) | 0 | 0 | 3 | 0 | 3 |
| Verified in part, the last test setup waits for a reviewer (SS-114) | 0 | 0 | 1 | 0 | 1 |
| Verified in part, one path open (SS-125) | 0 | 0 | 1 | 0 | 1 |
| Reopened: housekeeping of the review (SS-113) | 0 | 0 | 1 | 0 | 1 |
| Notices verified, licence decision open (SS-025) | 0 | 1 | 0 | 0 | 1 |
| Partly done, by design (SS-062) | 0 | 0 | 1 | 0 | 1 |
| **Total** | **5** | **33** | **76** | **10** | **124** |

- **Verified:** independent checkers verified 116 defects by running the code, a test or a check, or by measuring.
- The severities of SS-098 to SS-125, and the P2 of SS-085, are provisional until the Chief rules.
- Round 4 confirmed SS-107, SS-110, SS-111 and SS-112.

## Tests in the last complete check (cc615d0)

| Tests | Passed | Failed | Skipped |
|---|---:|---:|---:|
| Import engine (Python) | 197 | 0 | 0 |
| Scripts (Python), with and without GitHub's variable | 74 | 0 | 0 |
| Swift, without the two bitrate tests | 1,122 | 0 | 47 |
| The two bitrate tests, alone | 2 | 0 | 0 |
| Interface, at design version 15.0 | 103 | 0 | 4 |

- A skipped test is not a pass.
- The interface tests run some of the Swift tests a second time, so the rows must not be added.
- The release-mode build, the encoder, timeline, soak, quit and handoff checks, the packaged probe, the packaged engine and the release package passed too.
- The owner's settings, launch jobs and library folders did not change.

## Scores

The scores are out of 100. `17-BEFORE-AFTER-SCORES.md` explains them.

| Reviewer | Weight | Round 1 | Round 2 | Round 3 | Round 4 | Final so far |
|---|---:|---:|---:|---:|---:|---|
| CTO | 10 | 63 | 85 | 91 | 95 | 95 |
| Principal Engineer | 15 | 89 | 96 | 99 | 99 | 99 |
| CISO | 15 | 76 | 92 | 97 | 99 | 99 |
| QA | 15 | 76 | 98 | 98 | 97 | 97, or 98 when GitHub passes |
| UX | 10 | 76 | 94 | 97 | 99 | 99 |
| Performance | 10 | 76 | 93 | 96 | 94 | 96 |
| Reliability | 10 | 79 | 96 | 98 | 98.5 | 98.5 |
| Accessibility | 5 | 78 | 96 | 99 | 99 | 99 |
| Product | 5 | 70 | 93 | 94 | 95 | 95 |
| Support | 5 | 78 | 91 | 95 | 97 | 97 |
| **Weighted score** | **100** | **76.85** | **93.70** | **96.70** | **97.45** | **97.65, or 97.80 when GitHub passes** |
| Chief (scored separately) | None | 63 | Not scored | Not scored | Not scored | Pending |

## What remains

1. GitHub's mac job must pass on bcfc1a0.
2. The Chief must rule on the provisional severities and give the final score and the verdict.
3. The owner decides on the x264, x265 and FFmpeg licences, with a qualified person (SS-025). Until then, the app must not be given to anyone else.
4. The owner decides on merging this branch into main, and on private vulnerability reports (SS-039).
5. SS-125 has one open path. `19-REMAINING-IMPROVEMENTS.md` lists everything that stays open, with reasons.
