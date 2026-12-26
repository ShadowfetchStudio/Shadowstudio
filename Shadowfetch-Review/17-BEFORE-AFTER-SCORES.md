# Shadow Studio · 25 December 2026 · independent judgments

| Domain | Reviewer | Weight | Initial | Recheck | Change |
|---|---|---:|---:|---:|---:|
| [CTO](02-CTO-REVIEW.md) | Victoria Sterling | 10% | 83 | 91 | +8 |
| [Engineering](03-PRINCIPAL-ENGINEER-REVIEW.md) | Alexander Hayes | 15% | 70 | 92 | +22 |
| [CISO](04-CISO-REVIEW.md) | Evelyn Morgan | 15% | 66 | 83 | +17 |
| [QA](05-QA-REVIEW.md) | Rebecca Lawson | 15% | 70 | 88 | +18 |
| [UX](06-UX-UI-REVIEW.md) | Isabella Laurent | 10% | 90 | 94 | +4 |
| [Performance](07-PERFORMANCE-REVIEW.md) | Marcus Chen | 10% | 70 | 83 | +13 |
| [Reliability](08-RELIABILITY-REVIEW.md) | Nathan Brooks | 10% | 76 | 87 | +11 |
| [Accessibility](09-ACCESSIBILITY-REVIEW.md) | Amelia Foster | 5% | 82 | 91 | +9 |
| [Product](10-PRODUCT-REVIEW.md) | Charlotte Bennett | 5% | 86 | 94 | +8 |
| [Support](11-CUSTOMER-SUPPORT-REVIEW.md) | Sophia Mitchell | 5% | 82 | 92 | +10 |
| [Chair](12-CHIEF-ADVERSARIAL-REVIEW.md) | Catherine Blackwood | Separate | 51 | 80 | +29 |
| **Weighted score** | Ten domains | 100% | **75.30** | **88.80** | **+13.50** |

All ten domain scores must reach 95, the weighted score and chair must each reach 97, and every mandatory safety and test gate must pass. The current domain minimum is 83. All ten scores are below 95. The weighted score misses by 8.20. The chair has independent veto power. No averaging or historical release can waive outstanding checks.

Each linked report explains the evidence, lost points and changes. No averaging with the chair, older rounds, [Product Excellence](../.ai-learning/BOARD_2026-12-25.md) or Crucible.

| Check | Baseline | Candidate |
|---|---|---|
| Source | `6d3c8c9` | `caae47c` |
| Weighted | 75.30 | 88.80 |
| Chair | 51 | 80 |
| Primary Mac tests | 1,191 listed, 1,141 passed, 49 skipped, 1 failed | 1,199 listed, 1,150 passed, 49 skipped, 0 failed |
| Packaged verifier | Missing wave | Browser, speech and silence passed |
| Additional suites | See record 16 | 199 engine and 82 script tests passed |

---

## Earlier board record

# Shadow Studio · Scores before and after

Compiled by the records officer on 23 December 2026. The scores come from the reviewers' own reports, `02` to `11`. The Chief's come from `12` and `20`. The records officer computed only the weighted totals.

## 1. Scores

Round 1 is the baseline, 7e8ded5. Round 2 checked 41acb81, Round 3 checked e4dfff0 and Round 4 checked 0ac90d2. Three reviewers looked again after Round 4: the CISO, QA and Performance. QA and the Chief also did a final review, at bcfc1a0 and 9c7859a. The CISO, QA and Support then checked the last changes, up to da980fc or e2528bf. "Final so far" uses the newest score of each reviewer.

**After GitHub's run:** both jobs passed on da980fc. QA read the log and moved from 97 to 97.5. QA holds half a point until the cause of SS-127 is known, or several runs in a row pass. The weighted score moved from 97.70 to 97.775, which is shown as 97.78.

**The Chief's final score is 97.0.** The draft was 96.5. The pass returned two half points, one for the tests and one for shipping what was tested. The Chief then took half a point for SS-127, which happened after the draft. The verdict is **CONDITIONALLY APPROVED**, for the owner's own use on the owner's own Mac.

| Reviewer | Weight | Round 1 | Round 2 | Round 3 | Round 4 | Final so far |
|---|---:|---:|---:|---:|---:|---|
| CTO | 10 | 63 | 85 | 91 | 95 | 95 |
| Principal Engineer | 15 | 89 | 96 | 99 | 99 | 99 |
| CISO | 15 | 76 | 92 | 97 | 99 | 99 |
| QA | 15 | 76 | 98 | 98 | 97 | 97.5 |
| UX | 10 | 76 | 94 | 97 | 99 | 99 |
| Performance | 10 | 76 | 93 | 96 | 94 | 96 |
| Reliability | 10 | 79 | 96 | 98 | 98.5 | 98.5 |
| Accessibility | 5 | 78 | 96 | 99 | 99 | 99 |
| Product | 5 | 70 | 93 | 94 | 95 | 95 |
| Support | 5 | 78 | 91 | 95 | 97 | 98 |
| **Weighted score** | **100** | **76.85** | **93.70** | **96.70** | **97.45** | **97.78** |
| Chief (scored separately) | None | 63 | Not scored | Not scored | Not scored | 97.0 |

- **How the total is made:** (10 × 95 + 15 × 99 + 15 × 99 + 15 × 97.5 + 10 × 99 + 10 × 96 + 10 × 98.5 + 5 × 99 + 5 × 95 + 5 × 98) ÷ 100 = 97.775.
- **The weighted score leaves out the Chief,** who scores separately with the criteria of Round 1.
- **The other scores are not guesses about later work.** UX said 100 after a passing run on macOS 27.0.1. The Principal Engineer, UX, Reliability, Accessibility, Product and the CTO have not scored since Round 4. Corrections for the last deductions of the Principal Engineer (SS-117), Accessibility (SS-118) and Product (SS-120) came later and are verified by others. Those points were not given back here. Support gave its point for SS-121 back itself.
- **Scores are judgments.** Each reviewer kept the same criteria and weights in all rounds.

### Against the gate

The conditions are the Chief's, from `20-FINAL-RELEASE-DECISION.md`. So are the results. One row still fails: SS-025.

| Condition | State | Result |
|---|---|---|
| Every reviewer at least 95 | The lowest are the CTO and Product, at 95 | Met |
| Weighted score at least 97 | 97.78 | Met |
| Chief at least 97 | 97.0 | Met, with no margin |
| No open P0, P1 or confirmed P2 | SS-025 is open. It is both a confirmed P2 and an owner's decision | **Not met** |
| All builds and tests pass | Every step passed on this Mac, for e2528bf, and in both GitHub jobs, for da980fc. a46d52a changes one line of the workflow and has not run on GitHub | Met. A release needs a pass on its own exact commit |
| Corrections checked by someone else | Yes. SS-071 was checked by reading only | Met with a gap |
| Remaining P3s documented and justified | SS-062, SS-113, SS-114, SS-125 and SS-127, in `19-REMAINING-IMPROVEMENTS.md` | Met |

### Where the Chief's points are

| Area | Points | Round 1 | Draft | Final | Why points are missing |
|---|---:|---:|---:|---:|---|
| The core workflow | 25 | 16 | 24.5 | 24.5 | SS-125 |
| Rooms agree with each other | 20 | 13 | 20 | 20 | None |
| Tests would catch a real failure | 20 | 12 | 19 | 19 | 0.5 for 49 skipped tests and no test of Edit on a full disk. 0.5 for SS-127 |
| Documents match behaviour | 10 | 6 | 9.5 | 9.5 | The security page is not there until the merge |
| What ships is what was tested | 10 | 4 | 9 | 9.5 | No real signature yet, and the release package was never opened |
| Measured performance | 10 | 9 | 9.5 | 9.5 | The return to Capture was not timed again, and O-20 |
| Pictures of the real interface | 5 | 3 | 5 | 5 | None |
| **Total** | **100** | **63** | **96.5** | **97.0** | |

## 2. Measured improvements

Each row was measured or counted. "Before" is the baseline, unless the row names a round. The reviewer or run is named.

| Area | Before | After | Source |
|---|---|---|---|
| Return to Edit, median | 540 to 554 ms, Round 1 app | 89 to 100 ms at 41acb81; 93 ms at cc615d0 and 96 ms at e2528bf | Performance, Round 2; complete check |
| Edit, first visit, median of 5 | 694 ms, Round 1 app | 147 ms | Performance, Round 2 |
| Start to usable in Edit, median of 9 | 1,795 ms, Round 1 app | 789 ms | Performance, Round 2 |
| Return to Capture | 358 ms, Round 1 app | 168 ms | Performance, Round 2 |
| Installed test app | 652,180 KB | 610,032 KB | Performance, Rounds 2 and 4 |
| Problem text in orange, light mode | 2.31:1 | At least 4.5:1, by the shared ink test | SS-009; UX, Round 2 |
| Small text in Capture | 3.77:1 to 3.80:1, Round 1 | 5.09:1 and 5.48:1 | SS-030; Performance, Round 2 |
| Quick Preview detail line, worst case | 1.41:1, Round 3 | 6.85:1 or better | SS-076; UX, Round 4 |
| Hostile feed in Wire, processor time | 95 s, Round 3 | About 2 s, and refused | SS-095; Principal Engineer, Round 4 |
| Hostile lines that leak an address in Import's report | 4,722 of 205,095, Round 3 | 60 of 205,095 | SS-023; CISO, Round 4 |
| Slowest reply with a hostile title of 64,000 characters | 7.1 s, Round 4 | 0.001 s | SS-116; Performance, after Round 4 |
| Quick resume of a background download | 6 of 6 cancelled, Round 4 | 6 of 6 wait | SS-117; Performance, after Round 4 |
| Swift tests counted, with skipped ones | 936 | 1,169 | Test matrix; complete check of e2528bf |

**Read these with care.** Stream did not get faster: its first visit took 218 ms in the Round 1 app and 271 ms after. Performance later found no slowdown at the default setting. SS-116 repairs a fault that the review had caused. All times are from test builds on one Mac, under different loads.

## 3. Verified by running, without a number

- Wire notices can be delivered. A photo's details no longer replace a story's headline (SS-001, SS-003).
- A restored Import library opens (SS-004). An unfinished erase can be finished later (SS-086). A damaged library is named and can be restored (SS-090).
- Pause Queue stays paused after a quit, a crash and a relaunch (SS-093).
- Download Now starts scheduled, failed and cancelled items (SS-120).
- Test copies have their own folders, settings and saved keys (SS-100, SS-101, SS-085).

## 4. Recommendations, not measured improvements

Nobody has built or measured these. They must not be read as results.

- Find out why StudioKit's tests hung once on GitHub (SS-127). QA and the Chief each hold half a point.
- Correct the open path of SS-125.
- Test Import's page in macOS 27's design before the version stamp of the app is raised (SS-114).
- Settle the x264, x265 and FFmpeg licences (SS-025, an open P2 and an owner's decision). The CTO holds 3 points for that and Product 2.
- Offer setup without Terminal. Product and Support each hold 2 points.
- Time the return to Capture again, and repeat the long soak on a quiet Mac. Performance holds 1 point for each.
- Test Edit on a real full disk. QA holds 1 point.
- The enhancements in section 4 of `13-DEFECT-REGISTER.md`.

The full list, with reasons, is in `19-REMAINING-IMPROVEMENTS.md`.
