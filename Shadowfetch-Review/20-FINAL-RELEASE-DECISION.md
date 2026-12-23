# Final release decision · Shadow Studio

Catherine Blackwood, Chief Adversarial Review Officer. 23 December 2026. Final, for the product as it is in `e2528bf`. `da980fc`, `a46d52a` and the later commits change only GitHub's workflow and the review records. This replaces the provisional decision for `9c7859a`.

## Verdict

**CONDITIONALLY APPROVED**

- **Approved for:** the owner's own use, on the owner's own Mac, under the conditions below.
- **Not approved for:** giving the app to anyone else, free or paid, in any form.

One condition of the gate is not met. SS-025, the licence question for x264, x265 and FFmpeg, is a confirmed open P2. While it is open, the verdict can't be "approved for release", whatever the scores are.

This decision does not authorise publishing, merging, submitting to Apple or installing. Those need the owner's own go-ahead.

## The gate

| Condition | State | Result |
|---|---|---|
| Every reviewer at least 95 | The lowest are 95 (CTO, Product) | Met |
| Weighted score at least 97 | 97.775 | Met |
| Chief at least 97 | 97.0 | Met, with no margin |
| No open P0, P1 or confirmed P2 | SS-025 is open | **Not met** |
| All builds and tests pass | Every step passed on this Mac for `e2528bf`, and in both GitHub jobs for `da980fc` | Met |
| Corrections evidenced and verified by someone else | Yes. SS-071 was checked by reading only | Met with a gap |
| Remaining P3s documented and justified | SS-062, SS-113, SS-114, SS-125 and SS-127 | Met |

I calculated the weighted score with the weights in file 17: CTO 95, Principal Engineer 99, CISO 99, QA 97.5, UX 99, Performance 96, Reliability 98.5, Accessibility 99, Product 95, Support 98.

## My score

The criteria are those of Round 1, unchanged.

| Area | Points | Round 1 | Draft | Final | Why points are missing |
|---|---:|---:|---:|---:|---|
| The core workflow tells the truth, completes and recovers | 25 | 16 | 24.5 | 24.5 | 0.5: SS-125 can still push Import's inspector out of the window |
| Rooms agree with each other | 20 | 13 | 20 | 20 | None |
| Tests would catch a real failure | 20 | 12 | 19 | 19 | 0.5: the full run skips 49 tests, and Edit was not tested on a full disk. 0.5: SS-127, a hang that nobody has explained |
| Documents match behaviour | 10 | 6 | 9.5 | 9.5 | 0.5: Help opens a security page that is not there until the branch is merged. I checked again, and it is still missing |
| What ships is what was tested | 10 | 4 | 9 | 9.5 | 0.5: no package has had a real signature from the new script, and the release package has never been opened |
| Measured performance | 10 | 9 | 9.5 | 9.5 | 0.5: the return to Capture was not timed again, and a slow microphone clock can still cause short dropouts |
| Pictures of the real interface | 5 | 3 | 5 | 5 | None |
| **Total** | **100** | **63** | **96.5** | **97.0** | |

My draft said that a passing Mac job would bring 97.5. The pass returned both half points. I then took one half point for SS-127, which happened after the draft. No deduction is for anything the owner removed from scope. The licence question costs no points, because the gate already counts it.

## Rulings on the three newest defects

| Defect | Severity | State | Blocks? |
|---|---|---|---|
| SS-126, a keyboard test that did not wait for its results | P3, confirmed | Closed. I read the change, and it still checks the same results. The test then passed twice in GitHub's run | No |
| SS-127, StudioKit's tests hung once on GitHub | P3, confirmed | **Open, cause unknown** | No, with the limits below |
| SS-128, GitHub's watcher could fail a good run | P4, lowered from P3 | Closed. I ran the old and new lines, with the watcher still waiting and already finished, and with passing and failing tests. The old lines failed a good run. The new ones did not, and they still failed every bad run | No |

**On SS-127.** I agree with QA. The group normally takes about a minute, printed nothing for 28 minutes, and was still running when the job was stopped. The same group passed in GitHub's next run and in this Mac's full check. Nothing points at Studio's own code, but nothing excludes it. One good run does not explain a hang, so nobody may call it corrected.

- It does not block, because a hang fails the job and can't pass unseen.
- It becomes P2, and blocks, if a sample shows Studio's own code waiting, or if the app itself hangs when it opens a file panel.
- If it happens again, read the sample before starting another run.
- It closes when the cause is found and corrected. After ten passing runs in a row it may be closed as "not reproduced".

## SS-025

**It is an owner's decision and a confirmed open P2. The first does not cancel the second.** The gate asks for no open P2 and makes no exception for decisions, so I make none.

The notices are corrected, and the package names each part with its licence. The packaging script itself still prints that the review is open. What remains can't be settled by engineering or by this board. SS-025 closes in one of two ways:

- A qualified person confirms in writing how the app may be distributed, and the app follows those terms.
- The affected parts are removed or replaced, and the full check passes again.

It does not limit the owner's own use.

## Is GitHub's pass on `da980fc` enough?

**Yes, for this conditional approval.** I compared the commits. After `da980fc`, `a46d52a` changes one line that stops the watcher, and everything else is review records. The app, its tests and its scripts are the same. I tested the changed line myself.

**No, for a release to other people.** A release is built from a later commit, with a new build number. Both jobs must pass on that exact commit. If `a46d52a` is pushed, its run must be read too. A failure caused by the product suspends this approval.

**What the pass does not prove:** the timing of the live encoders, because GitHub's Mac supplied too few pictures, and the tests that were skipped there. This Mac's check covers the encoder timing. A skipped test is not a pass.

## Conditions

**For the owner's own use:**

1. Before replacing the installed app, keep a copy of it, of its libraries and of its settings. The release package was checked but never opened, and no run used the owner's real library.
2. Do not open the review's leftover test copies.
3. Make a test recording before an important one, as the Guide advises.
4. If the app hangs or loses anything, stop using it and report it. This approval is then suspended.

**For APPROVED FOR RELEASE, in addition:**

1. SS-025 closes in one of the two ways above.
2. Both GitHub jobs pass on the exact commit that is released.
3. The final package has the real signing identity and Apple's approval. Its signature, permissions and first start are then checked.
4. The security page that Help opens is available, and so is the Guide with its known issues.
5. SS-127 has not returned, or its cause is known and is not in the product.
6. Files 00, 13, 16, 17, 19 and 21 carry these rulings.
7. I confirm the verdict again. My score has no margin, so one new fault can take it below the gate.

If the product code changes, the full local check must also pass again.

## Severities settled earlier

| Defect | Ruling | Reason |
|---|---|---|
| SS-005 | P2 | Sound could fall behind and stay behind. The remaining slow-clock case, O-20, is P4 |
| SS-085 | P2 | A test run did replace the owner's settings. Customers were not affected |
| SS-099 | P2 | It stopped GitHub's checks |
| SS-100 | P2 | Test copies could change real work in every room |
| SS-116 | P2 | One web page could stop Import from answering |
| SS-098, 101, 102, 103, 105, 110, 113, 114, 115, 117, 118, 119, 120, 121, 123, 124, 125 | P3 | Limited, recoverable, or only for development |
| SS-104, 106, 107, 108, 109, 111, 112, 122 | P4 | Small, and only for development or rare use |

These rest on the register and, where file 12 lists them, on my own tests. SS-098 and SS-123 are no longer checked by reading only: in GitHub's run the script tests passed, and so did the check of the finished app package.

## May the open items stay?

| Item | Ruling |
|---|---|
| SS-125 | **Yes.** It needs four steps in order, there is a way out, and nothing is lost. The Guide now lists it |
| SS-114 | **Yes, while the app keeps design version 15.0.** The page tests must pass in the new design on macOS 27.0.1 before that number is raised. The packaging script now says so |
| SS-127 | **Yes, open,** with the limits above |
| SS-113 | **Yes, as housekeeping.** Remove the test copies after the last check. The two copies of build 24 stay until the owner decides |
| SS-062 | **Yes.** The unused code is harmless and kept on purpose |
| P-5 and O-2, three meanings of Command-K | **Yes, as P4** |
| The other P4s in file 19 | **Yes.** O-55 must stay in the known issues: Import's own report can still show a sign-in name and password in two unusual written forms. The app and the Guide now tell people to read a report before sharing it |

## What this decision covers

It covers only what was checked: one Mac with macOS 27.3, GitHub's Mac with 27.0.1, and test media and test libraries. The owner removed these from scope, so they are **not** covered and cost no points: real microphones and cameras, live broadcasts, paid providers and agent accounts, a clean second Mac, older Macs, removing a drive, power loss, a spoken VoiceOver review by a person, and first-time human users. This matters most for Stream and Voice.

I ran no builds for this final decision. I read this Mac's summary, GitHub's log, the changes and QA's report, and tested the watcher's lines. My earlier tests of the product are in file 12.

## Statement

In Round 1 this was the weaker of the two products. Rooms changed each other's settings, sound drifted, a damaged library had no way back, and the tests did not describe the app that would ship. I tested those faults again, and they were gone. The release check I was waiting for has now passed in every step.

I approve this app for the person who owns it. I do not approve it for anyone else, because nobody qualified has said that it may be distributed. That is the only fault above P3 that I know of. No score can answer it, and I will not let a good score hide it.

One hang is still unexplained. I accept that it stays open. I do not accept that it be forgotten.

## History

| Date | Commit | Score | Verdict |
|---|---|---:|---|
| 22 December 2026 | `7e8ded5` | 63 | Blocked |
| 23 December 2026, provisional | `9c7859a` | 96.5 | VERIFICATION INCOMPLETE. GitHub's Mac job was still running. It later stopped at its time limit (SS-127) |
| 23 December 2026, final | `e2528bf`, with GitHub's pass on `da980fc` | 97.0 | CONDITIONALLY APPROVED, for the owner's own use only |
