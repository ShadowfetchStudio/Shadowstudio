# Shadow Studio · Review Board dashboard

Updated on 22 December 2026, for `review/board-1` at 22352c6. The numbers come from `13-DEFECT-REGISTER.md`, `16-REGRESSION-REPORT.md` and the reviewers' reports `02` to `12`. Nothing here is a result until it cites evidence.

| | |
|---|---|
| Phase | 5 of 8: corrections after the isolation audit. The Round 4 review is next |
| Round | 3 was the last one scored. The Round 4 review has not started |
| Baseline | 7e8ded5 |
| Last commit that the reviewers checked | e4dfff0, in Round 3 |
| Last complete local check | 96ec9c0. Every step passed |
| Complete local check of 22352c6 or later | None yet |
| GitHub's checks | Two runs, at 96ec9c0 and 22352c6. Both failed (SS-098, SS-099) |
| Defects open, with a correction in progress | 15: 0 P1, 2 P2, 6 P3, 7 P4 |
| Defects corrected / verified | 97 / 75 |
| Distribution gate | Open. The licence decision for x264, x265 and FFmpeg is not made (SS-025) |
| Verdict | None yet |

## Defects

The register holds 112 defects in 113 entries. SS-023 and SS-088 are one fault with two numbers, and it counts once. No defect is rated P0.

| State | P1 | P2 | P3 | P4 | Total |
|---|---:|---:|---:|---:|---:|
| Open, correction in progress (SS-099 to SS-113) | 0 | 2 | 6 | 7 | 15 |
| Corrected, waiting for a reviewer | 0 | 3 | 13 | 1 | 17 |
| Verified, with one part still waiting for a reviewer (SS-010, SS-084) | 0 | 1 | 1 | 0 | 2 |
| Notices verified, licence decision open (SS-025) | 0 | 1 | 0 | 0 | 1 |
| Partly done, by design (SS-062) | 0 | 0 | 1 | 0 | 1 |
| Checked by reading only (SS-071) | 0 | 0 | 1 | 0 | 1 |
| Verified by running (6 of them with a part checked by reading) | 5 | 25 | 44 | 1 | 75 |
| **Total** | **5** | **32** | **66** | **9** | **112** |

- **Corrected:** 97 of the 112 defects have a merged correction. For SS-062 it covers only a part, by design. For SS-025 it covers only the notices.
- **Verified:** independent reviewers verified 75 defects by running the code, a test or a check, or by measuring. For 6 of them, a part was checked only by reading.
- The severities of SS-098 to SS-113 are provisional until the Chief rules in Round 4. The P2 of SS-085 is provisional too.
- SS-107, SS-110, SS-111 and SS-112 are not confirmed.

## Tests in the last complete check (96ec9c0)

| Tests | Passed | Failed | Skipped |
|---|---:|---:|---:|
| Import engine (Python) | 181 | 0 | 0 |
| Scripts (Python) | 50 | 0 | 0 |
| Swift, without the two bitrate tests | 1,094 | 0 | 47 |
| The two bitrate tests, alone | 2 | 0 | 0 |
| Interface, at design version 15.0 | 102 | 0 | 4 |

- **Blocked:** the record counts no test as blocked. It counts tests that did not run as skipped. A skipped test is not a pass.
- The interface tests run some of the Swift tests a second time, so the rows must not be added.
- The package was built and passed its check for a test signature. The probe and the packaged engine check passed too.
- This check did not build the tests in release mode and left out other steps that GitHub runs. Section 13 of `16-REGRESSION-REPORT.md` explains it.

## Scores

**No reviewer has scored since Round 3.** The scores below have not been changed. They are out of 100.

| Reviewer | Round 1 | Round 2 | Round 3 |
|---|---|---|---|
| CTO | 63 | 85 | 91 (94 once the licence decision is settled) |
| Principal Engineer | 89 | 96 | 99 |
| CISO | 76 | 92 | 97 |
| QA | 76 | 98 | 98 |
| UX | 76 | 94 | 97 |
| Performance | 76 | 93 | 96 |
| Reliability | 79 | 96 | 98 |
| Accessibility | 78 | 96 | 99 |
| Product | 70 | 93 | 94 (96 once the licence decision is settled) |
| Support | 78 | 91 | 95 |
| Chief (scored separately) | 63 | Not scored | Not scored |
| **Weighted score of the ten reviewers** | **76.85** | **93.7** | **96.7** |

## What remains

1. The corrections of SS-099 to SS-113 must be finished and merged. Two engineers are working on them.
2. The final commit needs a complete local check. It must include the steps that GitHub runs and the wider comparison of the owner's folders.
3. GitHub's checks must pass in every step. The later steps have never passed for this branch.
4. The Round 4 review must check every pending correction. The Chief must rule on the provisional severities, and the reviewers must score again.
5. The licence decision for x264, x265 and FFmpeg is still open (SS-025). It belongs to the owner and a qualified person. Until it is made, the app must not be given to anyone else.
6. Only the owner can turn on private vulnerability reports on GitHub (SS-039).
