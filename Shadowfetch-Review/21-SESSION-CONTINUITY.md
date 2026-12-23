# Session continuity · Shadow Studio

- Branch `review/board-1`, from 7e8ded5. The newest records were committed on `review/ss-shell`, on top of bcfc1a0, and must be brought over to `review/board-1`. It is a git worktree on the internal disk. If that folder is gone, the branch still holds every commit: `git worktree prune`, then `git worktree add <path> review/board-1`. The branch is also on GitHub. The main branch there is untouched, and there is no pull request.
- The owner authorized review, corrections, tests and documentation. On 22 December the owner also approved pushing the review branch after the local checks pass ("Push after checks"). That does not cover the main branch, a tag, a release or a pull request. Not authorized: publishing, deployment, Apple submission or installation.
- Tests need an isolated HOME and data folders. Studio also needs `STUDIO_PYTHON` set to a Python environment that has the engine requirements. One build or test at a time, because media tests are timing-sensitive.
- An isolated HOME is not enough. macOS keeps settings and saved keys for each user, whatever HOME says. That is how a test replaced settings of the installed app (SS-085). Tests now get their own folders and settings from the shared helper in `Tests/StudioTestSupport/StudioTestSpace.swift`. `TestCleanupTests` fails a test file that goes around it. It covers every room, but some unusual forms escape it (O-52).
- Test copies now have their own folders, settings and saved keys (SS-100, SS-101). Copies built before 9358ea8 do not. Never open one. An app built with the README's release steps still has the installed app's identity (SS-102).
- The internal disk is the small one: about 19 GB were free on the evening of 22 December, and about 349 GB on the workspace drive. Put large build products on the workspace drive, and remove them after each check.
- Eleven reviewers work independently and do not edit the product. The coordinator merges findings into `13-DEFECT-REGISTER.md`, and no one verifies their own correction.

## Status

The review started on 22 December 2026. This status was written on 23 December, for bcfc1a0.

- **Phase:** the corrections after Round 4 are done. The Chief's final review is next. File 20 and the verdict do not exist yet.
- **Rounds:** Round 4 checked 0ac90d2. After it, the CISO, QA and Performance checked later corrections. The weighted score so far is 97.65, or 97.80 when GitHub's checks pass.
- **Defects:** 124, by severity 5 P1, 33 P2, 76 P3 and 10 P4. 116 are verified by running. No engineering P0, P1 or P2 is open. SS-025 waits for a licence decision.
- **Not finished:** SS-125 (one path open), SS-114 (the last test setup has no reviewer) and SS-113 (copies of the app in review folders).
- **Last complete local check:** cc615d0, every step passed. bcfc1a0 changes only tests, `scripts/test-interface.sh`, the GitHub workflow and debug code after it.
- **GitHub:** run 51276526469 checks bcfc1a0. The rooms job passed. The mac job was still running. **A push to the branch cancels a running check.** Wait for the result first.
- **SS-114:** Import's page fails on macOS 27.0.1 only in macOS 27's interface design. The app is stamped 15.0 and is not affected. Do not raise that stamp in `scripts/bundle.py` before the page tests pass in the new design.

## What remains

1. Read the result of GitHub's mac job. Update `00`, `14`, `16` and `17` with it. QA's score becomes 98 if it passes.
2. The Chief rules on the provisional severities, scores and gives the verdict.
3. Push the records after the running check has ended.
4. Remove the leftover test copies of the app (SS-113).

These decisions belong to the owner: the licences of x264, x265 and FFmpeg (SS-025), with a qualified person; private vulnerability reports on GitHub (SS-039); and merging into main.

**Owner's scope change:** checks that cannot be run here are removed from scoring and from the release gate. The list is in `01-PROJECT-OVERVIEW.md`. Everything else keeps the original standard.
