# Shadow Studio · What remains

Compiled by the records officer on 23 December 2026, for a46d52a. The reasons come from the reviewers' and the engineers' records. The Chief has ruled on what may stay, in `20-FINAL-RELEASE-DECISION.md`.

**Open P0 and P1:** none. **Open P2:** one, SS-025. It is both a confirmed open P2 and an owner's decision. No other fault above P3 is known.

## 1. The verdict and its conditions

The Chief's final verdict is **CONDITIONALLY APPROVED**, with a score of 97.0. It covers the owner's own use, on the owner's own Mac. It does not cover giving the app to anyone else, free or paid. It does not authorise publishing, merging, submitting to Apple or installing. One row of the gate fails: no open P2 (SS-025).

**Conditions for the owner's own use:**

1. Before replacing the installed app, keep a copy of it, of its libraries and of its settings. The release package was checked but never opened, and no run used the owner's real library.
2. Do not open the review's leftover test copies.
3. Make a test recording before an important one, as the Guide advises.
4. If the app hangs or loses anything, stop using it and report it. The approval is then suspended.

A failure on GitHub that the product caused also suspends the approval.

**Conditions for "approved for release", in addition:**

| | Condition | State |
|---|---|---|
| 1 | SS-025 closes. Either a qualified person confirms in writing how the app may be distributed and the app follows those terms, or the affected parts are removed or replaced and the full check passes again | Open |
| 2 | Both GitHub jobs pass on the exact commit that is released | Open. da980fc passed, but a release comes from a later commit |
| 3 | The final package has the real signing identity and Apple's approval. Its signature, permissions and first start are then checked | Open |
| 4 | The security page that Help opens is available, and so is the Guide with its known issues | Open until the merge. The known issues are written (e08f952, e2528bf), and Support and QA read them. The app opens the Guide on `main` |
| 5 | SS-127 has not returned, or its cause is known and is not in the product | Not seen again in one run |
| 6 | Files 00, 13, 16, 17, 19 and 21 carry the Chief's rulings | Written in this update |
| 7 | The Chief confirms the verdict again. The score has no margin, so one new fault can take it below the gate | Open |

If the product code changes, the full local check must also pass again.

## 2. Decisions that belong to the owner

| Decision | Why it matters |
|---|---|
| **The x264, x265 and FFmpeg licences (SS-025, O-1).** A qualified person must review them | This is also a confirmed open P2. It blocks giving the app to anyone else, free or paid. It holds back 3 points from the CTO and 2 from Product. It does not block the owner's own use |
| **Private vulnerability reporting on GitHub (SS-039, O-26)** | It is switched off. It is optional, because the security page gives a route that works either way |
| **Merging this branch into main** | Help opens the security page on main, and that page is not there yet. The CISO holds 1 point for this, and the Chief half a point. The approval of 22 December covers pushing the review branch only |
| The release: a build number above 24, the release tool's own branch, a remote copy of that tool, and one rehearsal (O-8, O-9, O-11) | The CTO holds 1 point for the missing remote copy. No app has a real signature from the new script yet |
| Voice: "Move Original to Trash" for a recovered take (O-4) | Reliability holds half a point |
| The two release copies of build 24 in the review's folders (SS-113) | They must not be deleted without a decision, because they may be the only copies |
| Who hosts the `xcode-27` runner (O-62) | On a private Mac, pull requests from strangers would run code there |

## 3. Open P3 defects

| Defect | What is open | The Chief's ruling, and why |
|---|---|---|
| **SS-125** | Widen Import's inspector in a large window, hide it, shrink the window and show it again. The page ends about 100 points outside | **May stay.** It is in the Guide's known issues. It needs four steps in this order. Choosing another page or widening the window fully puts it right, and nothing is lost. It is the same before and after the correction. By the coordinator's record, two attempts to correct it failed and were reverted |
| **SS-114** | The page still fails in macOS 27's design on 27.0.1, in a small window. Why it never settles is not known. The test runner in the app's design is also signed again and reduced to one processor type | **May stay while the app keeps design version 15.0.** In that design the page settles on 27.0.1, and QA has checked the last test setup. The page tests must pass in the new design before the number is raised. A comment beside `STAMP` in `scripts/bundle.py` says so |
| **SS-127** | StudioKit's tests hung once on GitHub, for 28 minutes, until the time limit. The cause is unknown, and a cause in the product is not excluded | **May stay, open.** P3, confirmed. It does not block, because a hang fails the job and cannot pass unseen. It becomes P2, and blocks, if a sample shows Studio's own code waiting, or if the app itself hangs when it opens a file panel. If it happens again, read the sample before starting another run. It closes when the cause is found and corrected. After ten passing runs in a row it may be closed as "not reproduced". GitHub now samples a stuck test |
| **SS-113** | Copies of the app from the review's builds remain in review folders | **May stay, as housekeeping.** Nobody should open the test copies. Remove them after the last check. The two copies of build 24 stay until the owner decides |
| **SS-062** | The engine keeps unused Linux and Windows code | **May stay.** It is harmless and kept on purpose |

SS-071 is corrected, but reviewers checked it only by reading. The Chief ruled that SS-098 and SS-123 no longer count as that, and closed SS-126 and SS-128.

## 4. Open P4s and small points

The Chief ruled that all of these may stay. O-55, in section 5, must stay in the known issues.

The Chief ruled that all P4s in this file may stay. O-55 must stay in the known limits. Each row has its full text in `13-DEFECT-REGISTER.md`, section 9.

| Area | Items | Why they may stay |
|---|---|---|
| Import, layout | Column widths go back to 210 and 300 on each change of page (O-58). The sidebar stops at 217 points in the smallest window (O-59). On GitHub's low display, the Inspector button is in the overflow menu (O-61) | The first is older than the review. QA accepts the second. The View menu and the shortcut work for the third |
| Import, reports | Two written forms still show a name and password (O-55). Unusual shapes keep an address (O-36, O-42). Two shapes are slow in a very long line (O-71). The message after saving promises a little more than the Guide (O-78) | No reviewer knows of an Import message that writes them. Import shows its own report before it is saved |
| Import, downloads and messages | A character can reverse a file name (O-56). The crash message leaves out the paused queue (O-60). A stopped item can look busy on a stalled link (O-63). A paused queue has no note beside automatic start (O-69). A public name can lead to a private address (O-24). The save panel offers Replace and Import refuses it (O-3) | Nothing is lost. The file's real ending is always right, and Import never overwrites a backup |
| Wire | Feed dates with zone names stay undated, and a subtitle cue with an empty line inside it is refused (O-27, the second in Edit). One hostile feed element takes 24 seconds in the Mac's own reader (O-65). Two Terminal commands leave an empty folder (O-50) | Rare input. No points were taken |
| Voice | One previous version of the index (O-5). Two copies of the app can collide (O-25, O-34, O-35). A reason disappears from the conflict banner (O-45) | Reliability holds half a point for the first. The others need two open copies, and the edits are kept |
| Stream | No button to bring back unreadable scenes and profiles (O-6). Short dropouts with a slow microphone clock (O-20) | The Guide explains the first. Reliability holds half a point, and Performance 1 point for the second, which the Chief rates P4 |
| Edit | A subtitle time without decimals can become text (O-39). A failed Move to Trash gives a short reason (O-49) | Rare. Nothing is lost |
| Two copies, long jobs | Media held only by Undo in a second open copy can be offered for the Trash (O-29). One 30-minute limit in Import still counts sleep (O-46) | The media can be put back. The second needs half an hour asleep during one of two jobs |
| Shortcuts | Command-K has three meanings (P-5, O-2) | The Chief rates it P4. UX sees P3 but took no point |
| Look and words | Faint counts in inactive windows (O-43). "Theme" and "Appearance" (O-30). The release notes do not mention the new pause (O-70) | macOS draws the first. The others are wording |
| Support and removal | The app-wide report keeps an unquoted name if every word in it is an ordinary word (O-28). The removal steps leave out the downloader's cache (O-40). A backup with an unfinished journal is refused (O-32) | The CISO took no points for O-28, and found nothing private in the cache. The refusal keeps the data safe |
| Tests and tools | The scan of the test files can be avoided (O-52). `AGENTS.md` lacks one sentence about settings (O-53). The release tool accepts "24.0" (O-54). One contrast test depends on the accent colour (O-57). Old test settings files remain (O-64). Two probe runs share a file (O-67). Others: O-31, O-41, O-47, O-51, O-66, O-68, O-72, O-73, O-74 | They affect developers and the review, not the app that people use |

## 5. Limits of the product and of the evidence

- **Reports (O-55):** Import's own support report can still show a name and password in two written forms: with the colon after `https` written as `\u003a`, and in an address that starts with `//`. The person sees that report before saving it. The app-wide report from the Help menu is not shown before it is saved (O-30). The Guide and the save panel ask the person to read it before sharing it.
- **Setup:** Import and Stream need FFmpeg installed separately. Voice generation needs uv and Terminal. This is documented. Product and Support each hold 2 points (O-23).
- **Size:** the test app is about 600 MB installed. Performance holds 1 point (O-22).
- **Speed:** the return to Capture was not timed again under the same conditions (O-19), and no soak ran on a quiet Mac (O-21). Performance holds 1 point for each.
- **Full disk:** Edit was not tested on a real full disk, because the review allows no small disk images. QA holds 1 point (O-13).
- **Signing:** no package had a real signing identity or Apple's ticket (O-9).
- **Two Macs:** the complete checks ran on one Mac with macOS 27.3. GitHub's Mac covers 27.0.1, as far as its jobs have run. macOS 15 was not run.
- **Speech:** announcements were counted with a recorder. Nobody listened to them.
- **Skipped tests:** 49 tests are skipped in the full Swift run of e2528bf. Two of them run in the interface step instead. The Chief holds half a point for this and for the full disk.
- **Not checked again:** the CTO, the Principal Engineer, UX, Reliability, Accessibility and Product have not scored since 0ac90d2.

**Removed from scope by the owner:** real microphones and cameras, live broadcasts, paid providers and agent accounts, a clean second Mac, older Macs, physical drive removal, power loss, spoken VoiceOver review by a person, and first-time human users. They are not covered. The Chief notes that this matters most for Stream and Voice.
