# Shadow Studio · What remains

Compiled by the records officer on 23 December 2026, for bcfc1a0. The reasons come from the reviewers' records and the engineers' records. The Chief has not ruled on them. "May stay" gives the recorded reason, not a verdict.

**Open P0, P1 and P2:** no engineering fault. SS-025 is a P2 that waits for the owner's licence decision.

## 1. Before the next step

- **GitHub's mac job on bcfc1a0 must pass.** The rooms job has passed. The mac job was still running when this was written.
- **The Chief's final ruling.** It covers the provisional severities, the final score and the verdict.

## 2. Decisions that belong to the owner

| Decision | Why it matters |
|---|---|
| **The x264, x265 and FFmpeg licences (SS-025, O-1).** A qualified person must review them | It blocks giving the app to anyone else. It holds back 3 points from the CTO and 2 from Product. It does not block the owner's own use |
| **Private vulnerability reporting on GitHub (SS-039, O-26)** | It is switched off. It is optional, because the security page gives a route that works either way |
| **Merging this branch into main** | Help opens the security page on main, and that page is not there yet. The CISO holds 1 point for this. The approval of 22 December covers pushing the review branch only |
| The release: a build number above 24, the release tool's own branch, a remote copy of that tool, and one rehearsal (O-8, O-9, O-11) | The CTO holds 1 point for the missing remote copy. No app has a real signature from the new script yet |
| Voice: "Move Original to Trash" for a recovered take (O-4) | Reliability holds half a point |
| The two release copies of build 24 in the review's folders (SS-113) | They must not be deleted without a decision, because they may be the only copies |
| Who hosts the `xcode-27` runner (O-62) | On a private Mac, pull requests from strangers would run code there |

## 3. Open P3 defects

| Defect | What is open | Why it may stay |
|---|---|---|
| **SS-125** | Widen Import's inspector in a large window, hide it, shrink the window and show it again. The page ends about 100 points outside | It needs four steps in this order. Changing the page or widening the window puts it right, and nothing is lost. It is the same before and after the correction. By the coordinator's record, two attempts to correct it failed and were reverted |
| **SS-114** | No reviewer has checked the last test setup (27c3c80, bcfc1a0). The page still fails in macOS 27's design on 27.0.1 | The shipped app uses the older design, in which the page settles on 27.0.1. **It may not stay when the app's version stamp is raised.** The page tests must pass in the new design first |
| **SS-113** | Copies of the app from the review's builds remain in review folders | It is housekeeping, not a fault in the product. The copies should be removed after the last check. Until then nobody should open them |
| **SS-062** | The engine keeps unused Linux and Windows code | Kept by design. It is used if the engine runs there |
| **P-5, O-2** | Command-K has three meanings | The board majority rated it P4. UX sees P3 but took no point |

SS-071, SS-098 and SS-123 are corrected, but reviewers checked them only by reading.

## 4. Open P4s and small points

Each row has its full text in `13-DEFECT-REGISTER.md`, section 9.

| Area | Items | Why they may stay |
|---|---|---|
| Import, layout | Column widths go back to 210 and 300 on each change of page (O-58). The sidebar stops at 217 points in the smallest window (O-59). On GitHub's low display, the Inspector button is in the overflow menu (O-61) | The first is older than the review. QA accepts the second. The View menu and the shortcut work for the third |
| Import, reports | Two written forms still show a name and password (O-55). Unusual shapes keep an address (O-36, O-42). Two shapes are slow in a very long line (O-71) | No reviewer knows of an Import message that writes them. The app shows the report before it is saved |
| Import, downloads and messages | A character can reverse a file name (O-56). The crash message leaves out the paused queue (O-60). A stopped item can look busy on a stalled link (O-63). A paused queue has no note beside automatic start (O-69). A public name can lead to a private address (O-24). The save panel offers Replace and Import refuses it (O-3) | Nothing is lost. The file's real ending is always right, and Import never overwrites a backup |
| Wire | Feed dates with zone names stay undated, and a subtitle cue with an empty line inside it is refused (O-27, the second in Edit). One hostile feed element takes 24 seconds in the Mac's own reader (O-65). Two Terminal commands leave an empty folder (O-50) | Rare input. No points were taken |
| Voice | One previous version of the index (O-5). Two copies of the app can collide (O-25, O-34, O-35). A reason disappears from the conflict banner (O-45) | Reliability holds half a point for the first. The others need two open copies, and the edits are kept |
| Stream | No button to bring back unreadable scenes and profiles (O-6). Short dropouts with a slow microphone clock (O-20) | The Guide explains the first. Reliability holds half a point, and Performance 1 point for the second |
| Edit | A subtitle time without decimals can become text (O-39). A failed Move to Trash gives a short reason (O-49) | Rare. Nothing is lost |
| Two copies, long jobs | Media held only by Undo in a second open copy can be offered for the Trash (O-29). One 30-minute limit in Import still counts sleep (O-46) | The media can be put back. The second needs half an hour asleep during one of two jobs |
| Look and words | Faint counts in inactive windows (O-43). "Theme" and "Appearance" (O-30). The release notes do not mention the new pause (O-70) | macOS draws the first. The others are wording |
| Support and removal | The app-wide report keeps an unquoted name if every word in it is an ordinary word (O-28). The removal steps leave out the downloader's cache (O-40). A backup with an unfinished journal is refused (O-32) | The CISO took no points for O-28, and found nothing private in the cache. The refusal keeps the data safe |
| Tests and tools | The scan of the test files can be avoided (O-52). `AGENTS.md` lacks one sentence about settings (O-53). The release tool accepts "24.0" (O-54). One contrast test depends on the accent colour (O-57). Old test settings files remain (O-64). Two probe runs share a file (O-67). Others: O-31, O-41, O-47, O-51, O-66, O-68, O-72, O-73, O-74 | They affect developers and the review, not the app that people use |

## 5. Limits of the product and of the evidence

- **Setup:** Import and Stream need FFmpeg installed separately. Voice generation needs uv and Terminal. This is documented. Product and Support each hold 2 points (O-23).
- **Size:** the test app is about 600 MB installed. Performance holds 1 point (O-22).
- **Speed:** the return to Capture was not timed again under the same conditions (O-19), and no soak ran on a quiet Mac (O-21). Performance holds 1 point for each.
- **Full disk:** Edit was not tested on a real full disk, because the review allows no small disk images. QA holds 1 point (O-13).
- **Signing:** no package had a real signing identity or Apple's ticket (O-9).
- **One Mac:** the complete checks ran on macOS 27.3. GitHub covers 27.0.1. macOS 15 was not run.
- **Speech:** announcements were counted with a recorder. Nobody listened to them.
- **Not checked again:** the reviewers other than the CISO, QA and Performance have not scored since 0ac90d2.

**Removed from scope by the owner:** real microphones and cameras, live broadcasts, paid providers and agent accounts, a clean second Mac, older Macs, physical drive removal, power loss, spoken VoiceOver review by a person, and first-time human users.
