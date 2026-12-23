# Final release decision · Shadow Studio

Catherine Blackwood, Chief Adversarial Review Officer. 23 December 2026. Provisional, for commit `9c7859a`.

## Verdict

**VERIFICATION INCOMPLETE**

I know of no open engineering fault above P3. But the gate is not met, for three reasons:

1. GitHub's Mac job for `9c7859a` is still running. The last one that finished, on `bcfc1a0`, failed.
2. SS-025, the licence question for x264, x265 and FFmpeg, is an open P2.
3. My own score is 96.5. The gate asks for 97.

This decision does not authorise publishing, or giving the app to anyone else.

## The gate

| Condition | State | Result |
|---|---|---|
| Every reviewer at least 95 | The lowest are 95 (CTO, Product) | Met |
| Weighted score at least 97 | 97.65 | Met |
| Chief at least 97 | 96.5 | **Not met** |
| No open P0, P1 or confirmed P2 | SS-025 is open | **Not met** |
| All builds and tests pass | Every step of the local check passed on `cc615d0`. On GitHub, the rooms job passed and the Mac job is running | **Pending** |
| Corrections evidenced and verified by someone else | Yes. SS-071, SS-098 and SS-123 were checked by reading only | Met with a gap |
| Remaining P3s documented and justified | See below | Met |

The weighted score uses the weights in file 17: CTO 95, Principal 99, CISO 99, QA 97, UX 99, Performance 96, Reliability 98.5, Accessibility 99, Product 95, Support 97.

I read the changes in source, scripts, workflow and tests from `cc615d0` to `9c7859a`. One file in the app's source changed, and all of it is left out of release builds. So the local check still describes the product. It does not replace the GitHub run.

## My score

Round 1 criteria, unchanged. Round 1 total: 63.

| Area | Points | Round 1 | Now | Why points are missing | What returns them |
|---|---:|---:|---:|---|---|
| The core workflow tells the truth, completes and recovers | 25 | 16 | 24.5 | 0.5: SS-125 can still push Import's inspector out of the window | A correction |
| Rooms agree with each other | 20 | 13 | 20 | None | |
| Tests would catch a real failure | 20 | 12 | 19 | 0.5: no complete GitHub pass exists. 0.5: 47 tests are skipped in the full run, and Edit was not tested on a full disk | A passing Mac job returns the first half |
| Documents match behaviour | 10 | 6 | 9.5 | 0.5: Help opens a security page that is not there until the branch is merged | The merge |
| What ships is what was tested | 10 | 4 | 9 | 0.5: the step that builds and checks the app has never run on GitHub. 0.5: no package has had a real signature from the new script | The Mac job, then a rehearsal of the release |
| Measured performance | 10 | 9 | 9.5 | 0.5: the return to Capture was not timed again, and a slow microphone clock can still cause short dropouts | A new measurement |
| Pictures of the real interface | 5 | 3 | 5 | None | |
| **Total** | **100** | **63** | **96.5** | | |

No deduction is for anything the owner removed from scope. The licence question costs no points here, because the gate already counts it.

## What I tested myself

| Correction | What I did | Result |
|---|---|---|
| SS-004 and SS-090, damaged Import library | Damaged the library, started the engine, restored a backup | Pass. The message was clear, the backup's item came back, and the damaged file was kept |
| SS-005, growing sound delay | Ran the real mixer with a late delivery, and with a fast clock for one and three hours | Pass. After a late delivery it ends at 60 ms, where it was 220. With a fast clock it ends at 80 ms, where it was 240 and 500 |
| SS-001, saved keys and app identity | Offered the wrong identity, a private home and an unnamed program | Pass. All were refused. I did not read a release package |
| SS-007, one room changing another's appearance | Set Voice dark, then saved Wire light, and the reverse | Pass. Each kept its own |
| SS-002, the guide's removal commands | Ran them without a library, and ran the project's eight guide tests | Pass. They stop with a clear message |
| SS-006, Wire in light mode | Viewed the picture of a small light window | Pass. Fully light and readable |
| **The two I doubted: SS-116 and SS-023** | A 66,000-character hostile title, and seven lines containing secrets | Pass. Import finished in 0.99 seconds and kept answering. No secret was in the report |

I also read the test that failed on `bcfc1a0`, and its change. It now waits for the finished search and still checks the same results. I accept it.

## Severities I was asked to settle

| Defect | Ruling | Reason |
|---|---|---|
| SS-005 | P2 | Sound could fall behind and stay behind. The remaining slow-clock case is P4, as O-20 is listed |
| SS-085 | P2 | A test run did replace the owner's settings. Customers were not affected |
| SS-099 | P2 | It stopped GitHub's checks |
| SS-100 | P2 | Test copies could change real work in every room |
| SS-116 | P2 | One web page could stop Import from answering |
| SS-098, 101, 102, 103, 105, 110, 113, 114, 115, 117, 118, 119, 120, 121, 123, 124, 125 | P3 | Limited, recoverable, or only for development |
| SS-104, 106, 107, 108, 109, 111, 112, 122 | P4 | Small, and only for development or rare use |

These confirm the provisional ratings. They rest on the register and, where listed above, on my own tests.

## SS-025: open P2, or an owner's decision?

**Both. Calling it a decision does not close it.**

The missing notices are corrected. The package now names FFmpeg, x264 and x265 and carries their licence texts. It also says, rightly, that this is not a decision that the combination may be distributed.

What remains can't be settled by engineering or by this board. Under the gate it is a confirmed P2, and it blocks giving the app to anyone else, free or paid. It does not block the owner's use of the app on their own Mac.

It closes in one of two ways:
- A qualified person confirms in writing how the app may be distributed, and the app follows those terms.
- The affected parts are removed or replaced, and the full check passes again.

## May the open items stay?

| Item | Ruling |
|---|---|
| SS-125 | **Yes.** It needs four steps in order, widening the window puts it right, and nothing is lost. List it in the known issues for customers |
| SS-114 | **Yes, while the app keeps its present design version, 15.0.** The page tests must pass in the new design before that number is raised. Write this beside the number in the packaging script. QA has now checked the last test setup, so the record saying nobody has is out of date |
| SS-113 | **Yes, as housekeeping.** Nobody should open the leftover test copies. Remove them after the last check. The two copies of build 24 must stay until the owner decides |
| SS-062 | **Yes.** The unused code is harmless and kept on purpose |
| P-5 and O-2, three meanings of Command-K | **Yes, as P4** |
| The other P4s in file 19 | **Yes.** O-55 must stay in the known limits: two written forms can still show a name and password in a report. The person sees the report before saving it |

*Records note, 23 December, at Support's request: in the last row, "a report" means Import's own support report. The person sees that one before saving it. The app-wide report from the Help menu is not shown before it is saved.*

## What the running check would change

| Event | Effect |
|---|---|
| The Mac job passes, including the app package | I return 1 point, to **97.5**. The verdict becomes **CONDITIONALLY APPROVED**: fit for the owner's own use, and not for distribution until SS-025 closes |
| It fails because of the product, or the packaged app crashes or does not start | **RELEASE REJECTED** until it is corrected and checked again |
| It fails because of a test or the runner | The verdict stays as it is. The cause must be shown, and the whole job must pass |

## Conditions for APPROVED FOR RELEASE

1. Both GitHub jobs pass on the final commit.
2. SS-025 closes in one of the two ways above.
3. The security page that Help opens is available before customers get the app.
4. The final package is built from that commit with the real signing identity and Apple's approval. Its signature, permissions and first start are then checked.
5. The known issues list SS-125, the separate FFmpeg installation and the limits of reports.
6. Files 13, 16, 17 and 19 describe the final commit and these rulings.

Condition 1 is needed for the conditional approval. The others are needed before anyone else gets the app.

## What this decision covers

It covers only what was checked: one Mac with macOS 27.3, GitHub's Mac with 27.0.1 as far as its jobs have run, and test media and test libraries. The owner removed these from scope, so they are **not** covered and cost no points: real microphones and cameras, live broadcasts, paid providers and agent accounts, a clean second Mac, older Macs, removing a drive, power loss, a spoken VoiceOver review by a person, and first-time human users. This matters most for Stream and Voice.

## Statement

In Round 1 this was the weaker of the two products. Rooms changed each other's settings, sound drifted, a damaged library had no way back, and the tests did not describe the app that would ship. I tested those faults again, and they are gone. I chose the two corrections I trusted least, and they held.

I still can't approve it today. A release check that failed on its last finished run has to pass, not nearly pass. And a licence question does not become smaller because it is awkward. The first may be settled when the present run ends. The second belongs to the owner and a qualified adviser, and no score from this board can stand in for their answer.
