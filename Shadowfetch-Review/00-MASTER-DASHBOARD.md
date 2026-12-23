# Shadow Studio · Review Board dashboard

Updated on 23 December 2026, for `review/ss-shell` at 9c7859a. The numbers come from `13-DEFECT-REGISTER.md`, `16-REGRESSION-REPORT.md` and the reviewers' reports `02` to `12`, and the Chief's decision, `20`. Nothing here is a result until it cites evidence.

| | |
|---|---|
| Phase | The Chief's decision is written and is provisional |
| Round | 4 was the last full round. The CISO, QA and Performance checked again after it. QA and the Chief did a final review |
| Baseline | 7e8ded5 |
| Commit checked in Round 4 | 0ac90d2 |
| Last complete local check | cc615d0. Every step passed |
| Newest product commit | 9c7859a. After cc615d0, only tests, `scripts/test-interface.sh`, the GitHub workflow and debug code changed. The records commit adds one comment to `scripts/bundle.py` |
| GitHub's checks | bcfc1a0: rooms passed, and mac failed on one test that did not wait long enough (SS-126). 9c7859a: rooms passed. **Waiting for the mac job:** it was still running when this was written |
| Open P0, P1 and P2 | One P2: SS-025. It is both a confirmed open P2 and an owner's decision. No other fault above P3 is known |
| Open P3 | SS-125 (one path), SS-114 (macOS 27's design, which the app does not use) and SS-113 (housekeeping). SS-062 stays by design. The Chief ruled that all four may stay |
| Weighted score so far | 97.65. The Chief's own score is 96.5, and the gate asks for 97 |
| Distribution gate | Closed to everyone but the owner. SS-025 is open |
| Verdict | **VERIFICATION INCOMPLETE**, provisional. See `20-FINAL-RELEASE-DECISION.md` |

## Defects

The register holds 125 defects in 126 entries. SS-023 and SS-088 are one fault with two numbers, and it counts once. No defect is rated P0.

| State | P1 | P2 | P3 | P4 | Total |
|---|---:|---:|---:|---:|---:|
| Verified by running (11 of them with a part checked by reading) | 5 | 32 | 69 | 10 | 116 |
| Checked by reading only (SS-071, SS-098, SS-123, SS-126) | 0 | 0 | 4 | 0 | 4 |
| Verified for the app's present design only (SS-114) | 0 | 0 | 1 | 0 | 1 |
| Verified in part, one path open (SS-125) | 0 | 0 | 1 | 0 | 1 |
| Reopened: housekeeping of the review (SS-113) | 0 | 0 | 1 | 0 | 1 |
| Open: a confirmed P2 and an owner's decision (SS-025) | 0 | 1 | 0 | 0 | 1 |
| Partly done, by design (SS-062) | 0 | 0 | 1 | 0 | 1 |
| **Total** | **5** | **33** | **77** | **10** | **125** |

- **Verified:** independent checkers verified 116 defects by running the code, a test or a check, or by measuring.
- The Chief confirmed the severities of SS-005, SS-085 and SS-098 to SS-125. The one of SS-126 is provisional.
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
| QA | 15 | 76 | 98 | 98 | 97 | 97 |
| UX | 10 | 76 | 94 | 97 | 99 | 99 |
| Performance | 10 | 76 | 93 | 96 | 94 | 96 |
| Reliability | 10 | 79 | 96 | 98 | 98.5 | 98.5 |
| Accessibility | 5 | 78 | 96 | 99 | 99 | 99 |
| Product | 5 | 70 | 93 | 94 | 95 | 95 |
| Support | 5 | 78 | 91 | 95 | 97 | 97 |
| **Weighted score** | **100** | **76.85** | **93.70** | **96.70** | **97.45** | **97.65** |
| Chief (scored separately) | None | 63 | Not scored | Not scored | Not scored | 96.5 |

## What remains

1. Read the result of GitHub's mac job (`16-REGRESSION-REPORT.md`, section 15). Then the Chief makes the decision final.
2. The owner decides on the x264, x265 and FFmpeg licences, with a qualified person (SS-025, an open P2). Until then, the app must not be given to anyone else.
3. The owner decides on merging this branch into main, and on private vulnerability reports (SS-039).
4. Customers need a list of known issues, with SS-125, the separate FFmpeg installation and the limits of reports.
5. `19-REMAINING-IMPROVEMENTS.md` lists everything that stays open, with the Chief's rulings and conditions.
