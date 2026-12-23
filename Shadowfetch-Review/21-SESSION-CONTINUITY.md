# Session continuity · Shadow Studio

- Branch `review/board-1`, from 7e8ded5. It is a git worktree on the internal disk. If that folder is gone, the branch still holds every commit: `git worktree prune`, then `git worktree add <path> review/board-1`. The branch is also on GitHub. The main branch there is untouched, and there is no pull request.
- The owner authorized review, corrections, tests and documentation. On 22 December the owner also approved pushing the review branch after the local checks pass ("Push after checks"). That does not cover the main branch, a tag, a release or a pull request. Not authorized: publishing, deployment, Apple submission or installation.
- Tests need an isolated HOME and data folders. Studio also needs `STUDIO_PYTHON` set to a Python environment that has the engine requirements. One build or test at a time, because media tests are timing-sensitive.
- An isolated HOME is not enough. macOS keeps settings and saved keys for each user, whatever HOME says. That is how a test replaced settings of the installed app (SS-085). Tests now get their own folders and settings from the shared helper in `Tests/StudioTestSupport/StudioTestSpace.swift`. `TestCleanupTests` fails a test file that goes around it, but it does not cover Capture or Stream (SS-106).
- Until SS-100 to SS-103 are corrected, a test copy or a development copy of the app can use the owner's real folders, settings or saved keys.
- The internal disk is the small one: about 19 GB were free on the evening of 22 December, and about 349 GB on the workspace drive. Put large build products on the workspace drive, and remove them after each check.
- Eleven reviewers work independently and do not edit the product. The coordinator merges findings into `13-DEFECT-REGISTER.md`, and no one verifies their own correction.

## Status

The review started on 22 December 2026. This status was written on the same day, for `review/board-1` at 22352c6.

- **Phase:** Phase 5, corrections after the isolation audit. The Round 4 review is next and has not started.
- **Rounds:** Round 3 was the last one scored. The reviewers checked e4dfff0 in it. Nothing after it has been checked by a reviewer. No reviewer has scored since Round 3, and the scores in `00-MASTER-DASHBOARD.md` have not been changed.
- **Defects:** 112, by severity 5 P1, 32 P2, 66 P3 and 9 P4. 15 are open with a correction in progress: 2 P2 (SS-099 and SS-100), 6 P3 and 7 P4. 97 have a merged correction, and 75 of these are verified by running. 17 corrections wait for a reviewer.
- **Work in progress:** two engineers are correcting SS-099 to SS-112 in separate working copies. Nothing of that is merged.
- **Last complete local check:** 96ec9c0. 181 engine tests, 50 script tests, 1,094 Swift tests, the two bitrate tests and 102 interface tests passed. None failed. 47 Swift tests and 4 interface tests were skipped. No test was recorded as blocked.
- **No complete check exists yet for 22352c6 or later.**
- **GitHub:** two runs, both failed. At 96ec9c0 two script tests failed (SS-098, corrected since). At 22352c6 a Capture test did not compile in release mode (SS-099, open). The later steps have never passed for this branch.

## What remains

1. The corrections of SS-099 to SS-113 must be finished and merged.
2. The merged commit needs a complete check. The board's check script now repeats GitHub's steps and compares the owner's folders. Neither has a result on record yet. `14-TEST-MATRIX.md`, section 9, lists the rows.
3. GitHub's checks must pass in every step.
4. The Round 4 review must check every pending correction. Nobody may approve their own. The plan names nobody yet for SS-098. The Chief must rule on the provisional severities.

Two decisions belong to the owner: the licences of x264, x265 and FFmpeg (SS-025), with a qualified person, and private vulnerability reports on GitHub (SS-039).

**Owner's scope change:** checks that cannot be run here are removed from scoring and from the release gate. The list is in `01-PROJECT-OVERVIEW.md`. Everything else keeps the original standard.
