# Shadow Studio · 25 December 2026 · resumption

**VERIFICATION INCOMPLETE** · Final board review of `caae47c`, branch `review/board-dec25` in `projects/shadowstudio-board25`. Original main at `6d3c8c9` was used as the checkpoint. Review-only updates follow the source commit. Check `git status --short --branch` and compare `git diff --stat 6d3c8c9..HEAD` before editing. Do not apply this diff over unrelated edits. No publish or release was performed.

The last [written Crucible report](../.ai-learning/CRUCIBLE_R31.md) is R31, 90/100 conditional on a separate rubric. R32 left an executable probe record in `scratch/crucible-r32/shadowstudio/probe/probe.8N5RIc/log` and release build 24 at ac2999f. Main is one verifier change later. In [GitHub Actions](https://github.com/ShadowfetchStudio/Shadowstudio/actions/runs/51786439165) rooms passed. The [Mac job](https://github.com/ShadowfetchStudio/Shadowstudio/actions/runs/51786439165/job/160097552935) failed with signal 11 during a ClipShadows sample read and the packaged checker could not import wave. The hosted environment ran macOS 27.0.1.

The published archive `Shadowstudio-0.1.0-24.zip` matched both the posted SHA-256 and GitHub asset digest `fd3f18aa2d5b227aa02d1d1cf339fcb47d945f876d572101a8d03bc44493e8a7`. Deep strict code-signature verification passed for team MJ53Q33F9P. These checks identify the downloaded original only. The candidate is local. No update, installation over a user copy, external submission or publication took place.

**15 newly confirmed** (P0 0, P1 3, P2 7, P3 5). Corrections implemented for 15. Independent verification supports 14 completed corrections within the scope in [record 13](13-DEFECT-REGISTER.md). One additional implementation change passed locally while the associated hosted crash remains open. Reader lifetime and the hosted crash count once. New open P0 0, P1 1 (SS25-03), P2 0, P3 0. No P4 proposal counted as a defect.

| Check | Baseline | Candidate |
|---|---|---|
| Source | `6d3c8c9` | `caae47c` |
| Weighted | 75.30 | 88.80 |
| Chair | 51 | 80 |
| Primary Mac tests | 1,191 listed, 1,141 passed, 49 skipped, 1 failed | 1,199 listed, 1,150 passed, 49 skipped, 0 failed |
| Packaged verifier | Missing wave | Browser, speech and silence passed |
| Additional suites | See record 16 | 199 engine and 82 script tests passed |

Carry forward SS-025 P2 for intended distribution. A clean ad hoc binary-name scan is supporting evidence only. The previous board also retained five P3 dispositions covering SS-127, SS-125, SS-114, SS-113 and SS-062, including the last by design. See [record 19](19-REMAINING-IMPROVEMENTS.md). Historical counts stay separate from new findings.

## Next evidence

1. Keep SS25-03 open. Repeat the failing hosted Mac job on the candidate. Stress concurrent native readers, timeouts and cancellation on the hosted configuration. Preserve crash diagnostics if it recurs. The local owner-retention fixture tests a mechanism, not the identity of the hosted crash.
2. Recheck SS-025 on the exact distribution artifact. Inventory actual shipped libraries, notices, dependencies and external tools. Confirm the distribution decision, signed upgrade and first use with no tool installed. Do not redistribute the ad hoc debug copy.
3. Run a permitted full transcription offline with a locally available model and forced low disk space. Check process death and cleanup. Exercise physical microphone, camera, screen permission changes and capture continuity through a separately monitored private receiver.
4. Repeat the five handoffs with first-time and returning users, keyboard and VoiceOver across supported OS versions. Verify wire action context, filter recovery, unavailable source help, high contrast, reduced motion and localized labels.
5. Revisit prior hung-run and remaining P3 evidence. Repeat the full Crucible cycle and seek a new board decision for the exact candidate.

## Reproduction

Use the AI-Workspace root as WORKSPACE. The scratch wrapper at `scratch/board25/run` chose a disposable home, test data root, temp paths and tool caches, cleared live credentials and set offline mode. Review its settings before any new job. Use fresh paths and log names, keep the originals, and rebuild matching products before any skip-build command. The entries below describe completed commands in the repository root. They depend on the recorded scratch inputs. No need to repeat successful exercises until the candidate changes or a gate requires a repeat.

- `suite1` — `swift test --scratch-path $WORKSPACE/scratch/board25/ss/verify -j 4 --no-parallel`
- `scripts4` — `python3 -B -m unittest discover -s scripts/tests -t .`
- `engine2` — `bash -c app=$(tail -1 ../../scratch/board25/logs/ss-package); cd Engine; export PLAYWRIGHT_BROWSERS_PATH="$app/Contents/Resources/engine/_internal/playwright/driver/package/.local-browsers"; "$STUDIO_PYTHON" -B -m unittest discover -s tests -t .`
- `package` — `bash scripts/build.sh`
- `verify1` — `bash -c mkdir "$CS_TEST_ROOT/recheck"; "$STUDIO_PYTHON" -B scripts/verify-engine.py "$STUDIO_BUILD/dist/engine" "$CS_TEST_ROOT/recheck"`
- `workflows` — `bash -c bash scripts/workflows.sh "$CS_TEST_ROOT"`
- `live-reads-1` — `swift test --skip-build --scratch-path $WORKSPACE/scratch/board25/ss/verify --no-parallel --filter ClipShadowsTests\.(PoolTests|.*(cancellationPreservesAnExistingMovie|stalledReaderEndsByWatchdogOrCancel|cancelledReadKeepsReaderAliveUntilWorkerReturns|waveformScansAreBoundedAndSurviveWaiterCancellation))`
- `receiver120` — `env STREAMSHADOWS_FAULT_SOAK_SECONDS=120 STREAMSHADOWS_FAULT_SOAK_OUTPUTS=2 STREAMSHADOWS_MEASURE_RECEIVER_IO=1 swift test --skip-build -c release --scratch-path $WORKSPACE/scratch/board25/ss/release --no-parallel --filter FaultSoakTests.testStreamSurvivesInjectedNetworkFaults`

Raw command, output and status triples are under `scratch/board25/logs/ss-*`. Intake and follow-up reviews and the exact measured results are preserved in the numbered records. External assets in `scratch/board25/assets/ss` identify the original release only. Follow [the defect register](13-DEFECT-REGISTER.md), [results](16-REGRESSION-REPORT.md) and [final ruling](20-FINAL-RELEASE-DECISION.md). Keep earlier worktrees, user data and the production pause intact. A new release or remote change requires separate authorization.

---

## Earlier board record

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
