# Session continuity · Shadow Studio

- Branch `review/board-1`, from 7e8ded5. The newest records were committed on `review/ss-shell`, on top of a46d52a, and must be brought over to `review/board-1`. It is a git worktree on the internal disk. If that folder is gone, the branch still holds every commit: `git worktree prune`, then `git worktree add <path> review/board-1`. The branch is also on GitHub. The main branch there is untouched, and there is no pull request.
- The owner authorized review, corrections, tests and documentation. On 22 December the owner also approved pushing the review branch after the local checks pass ("Push after checks"). That does not cover the main branch, a tag, a release or a pull request. Not authorized: publishing, deployment, Apple submission or installation.
- Tests need an isolated HOME and data folders. Studio also needs `STUDIO_PYTHON` set to a Python environment that has the engine requirements. One build or test at a time, because media tests are timing-sensitive.
- An isolated HOME is not enough. macOS keeps settings and saved keys for each user, whatever HOME says. That is how a test replaced settings of the installed app (SS-085). Tests now get their own folders and settings from the shared helper in `Tests/StudioTestSupport/StudioTestSpace.swift`. `TestCleanupTests` fails a test file that goes around it. It covers every room, but some unusual forms escape it (O-52).
- Test copies now have their own folders, settings and saved keys (SS-100, SS-101). Copies built before 9358ea8 do not. Never open one. An app built with the README's release steps still has the installed app's identity (SS-102).
- The internal disk is the small one: about 19 GB were free on the evening of 22 December, and about 349 GB on the workspace drive. Put large build products on the workspace drive, and remove them after each check.
- Eleven reviewers work independently and do not edit the product. The coordinator merges findings into `13-DEFECT-REGISTER.md`, and no one verifies their own correction.

## Status

The review started on 22 December 2026. This status was written on 23 December, for a46d52a.

- **Phase:** the Chief's final decision is in `20-FINAL-RELEASE-DECISION.md`: **CONDITIONALLY APPROVED**, for the owner's own use on the owner's own Mac. It does not cover giving the app to anyone else, and does not authorise publishing, merging, submitting to Apple or installing. One row of the gate fails: no open P2 (SS-025).
- **Rounds:** Round 4 checked 0ac90d2. After it, the CISO, QA and Performance checked later corrections. QA and the Chief did a final review. The CISO, QA and Support then checked the last changes. The weighted score is 97.78 (97.775), and the Chief's own is 97.0, with no margin.
- **Defects:** 127, by severity 5 P1, 33 P2, 78 P3 and 11 P4. 120 are verified by running. SS-071 was checked by reading only. One P2 is open: SS-025, which is both a confirmed P2 and an owner's decision. No other fault above P3 is known.
- **Not finished:** SS-127 (a test hung once on GitHub, cause unknown), SS-125 (one path open), SS-114 (macOS 27's design) and SS-113 (copies of the app in review folders). The Chief ruled that all four may stay, with conditions. SS-127 stays open.
- **Last complete local check:** e2528bf, the product's last version. Every step passed. da980fc and a46d52a change only the GitHub workflow.
- **GitHub:** the runs are in `16-REGRESSION-REPORT.md`, section 15. The newest is 51295954091, on da980fc. Both jobs passed in every step, for the first time. a46d52a is not on GitHub yet. **A push to the branch cancels a running check.** Look at the run first.
- **SS-114:** Import's page fails on macOS 27.0.1 only in macOS 27's interface design. The app is stamped 15.0 and is not affected. Do not raise `STAMP` in `scripts/bundle.py` before the page tests pass in the new design on macOS 27.0.1.

## What remains

1. Keep to the conditions for the owner's own use, in `19-REMAINING-IMPROVEMENTS.md`, section 1. If the app hangs or loses anything, the approval is suspended.
2. Push a46d52a and the records, as the owner's approval allows ("Push after checks"). The push starts a new run, and somebody must read it. A failure that the product caused suspends the approval.
3. If StudioKit's tests hang again, read the sample in GitHub's log before starting another run (SS-127). Count the passing runs: after ten in a row it may be closed as "not reproduced". da980fc is the first. It becomes P2, and blocks, if Studio's own code was waiting or the app itself hangs when it opens a file panel.
4. Remove the leftover test copies of the app (SS-113). The two copies of build 24 stay until the owner decides.
5. Before a release to other people: SS-025 closes, both GitHub jobs pass on the exact released commit, the final package is really signed, approved by Apple and checked, and the security page and the Guide are available. SS-127 must not have returned, or its cause must be known and not in the product. Then the Chief confirms the verdict again.
6. If the product code changes, run the full local check again.

These decisions belong to the owner: the licences of x264, x265 and FFmpeg (SS-025, also an open P2), with a qualified person; private vulnerability reports on GitHub (SS-039); and merging into main.

**Owner's scope change:** checks that cannot be run here are removed from scoring and from the release gate. The list is in `01-PROJECT-OVERVIEW.md`. Everything else keeps the original standard.
