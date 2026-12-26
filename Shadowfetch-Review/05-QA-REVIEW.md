# Shadow Studio · 25 December 2026 · QA · Rebecca Lawson

The second pass appears first. A reviewer’s checkpoint may predate final reruns. Record 16 contains the final execution results. The central disposition in 13 resolves duplicate reports and supersedes interim statuses.

## Rebecca Lawson · QA verification · working diff on 6d3c8c9

**88/100, up from 70. VERIFICATION INCOMPLETE.** Regression design 29/30 (+3 for executable ownership and audio fixtures), workflow coverage 24/25 (+3 for five transfers and the six-room probe), failure handling 18/20 (+1 for cancellation and disk guards, hosted crash unresolved), delivery validation 12/15 (+6 for working packaged checks and suites), current customer journeys 5/10 (+5 for new and returning synthetic handoffs). No credit for pending hardware or hosted results.

- **SS25-03 partially verified.** Sources/ClipShadows/SampleReads.swift:14–17,38–46,62–66 retains the successfully started reader on the serial queue until the worker returns, even after stop resumes the caller. AudioAnalysis.swift:42–43,77 and HardwareExporter.swift:270–288,321,346 share this path. Tests/ClipShadowsTests/PoolTests.swift:202–250 held an output call across cancellation. The old weak owner disappeared prematurely in ss-samples-before2:119–120. The new test verifies retention and eventual release. ss-samples:54,73–94 reports 11 and 13 successful tests across two summaries, including stall timeout and cancellation. This proves the lifetime correction locally. A simulated held read cannot establish the cause or elimination of the native copyNextSampleBuffer SIGSEGV in hosted job 160097552935. Repeat that job and stress cancellation with real AVFoundation reads before closing it.
- **SS25-01 verified locally.** scripts/verify-engine.py:20–42,68–75,93–99 now gives the packaged checker finite mono float PCM. ss-verify1 found speech in a 97.2-second recording and none in silence, and exercised the browser. ss-engine2 passed 199 tests with Playwright pointed at bundled Chromium, ss-frozen1 passed one local inspect/download/clip/verify workflow through the unmodified frozen bridge, ss-scripts2 passed 81 tests. No full model transcription claimed.
- **SS25-15 verified for diagnostics.** scripts/bundle.py:190–209,241–250 returned readable errors for seven synthetic malformed records through both package and notice paths in my independent scratch/board25/second/ss-04-metadata.log. The valid debug bundle passed ss-bundle2. A matching source hash and executable still let malformed package arrays pass the cache freshness check alone, though final package validation rejects them. Keep the distinction explicit.
- **Challenge to reliability.** ss-sre-probe establishes sampled free-space checks with mocks. It cannot prove a hard reserve between polls, process-death cleanup, or successful real transcription under memory pressure at media_tools.py:390–398. ss-probe and ss-workflows passed synthetic room and transfer checks. The complete Swift run was unfinished at this checkpoint. Physical inputs, independent receiver continuity, signed upgrade and hosted rerun remain open.

## Independent intake

# 04 · Rebecca Lawson · Quality assurance · Shadow Studio

1. **Summary.** Studio has meaningful synthetic coverage across six rooms. Its packaged speech and browser verifier stops before either assertion can establish readiness.
2. **Initial score 70/100.** Fixed rubric for both rounds. Regression design 26/30 for media safety and accessibility assertions with a fixture mismatch, workflow coverage 21/25 for six-room probes with live paths open, failure handling 17/20 for index obstruction and recovery checks with physical interruption unverified, delivery validation 6/15 for completed debug compilation and a broken packaged check, current customer journey evidence 0/10 pending. This judgment is separate from test counts.
3. **Areas inspected.** Main `6d3c8c9`, user guide, room contracts, Swift and Python suite inventory, probes, engine packaging and media fixture.
4. **Evidence.** `scripts/probe.sh:22–28,69–111` exercises a blocked Voice library, transfer, timecode, help, compact layouts and room shortcuts. Coordinator retry `ss-baseline:225` completed the debug build in 93.47 s. `ss-engbase:525–527` reports 197 tests, 29 errors and 14 skips. `ss-pybase:19–164` has 76 tests, five process-inspection errors and one missing load value. Resolve sandbox allowances before attribution.
5. **Confirmed deficiency, P2, packaged QA.** Invoke `scripts/verify-engine.py` with the packaged engine and an empty scratch directory. Expect speech detected in the fixture, none in silence, and a successful local browser title check. Coordinator log `ss-verifybase:1–5` on the pre-existing engine stops at missing wave. Independently, `scripts/verify-engine.py:20,27–45,88–91` passes an MP3 to a WAV reader. File identification confirms MPEG layer III, 44.1 kHz mono. Adding wave alone cannot decode it. The verifier blocks release evidence even if the customer runtime works.
6. **Concern to verify.** Rebuild on the reviewed revision to exclude stale engine effects. A failed verifier alone establishes no customer speech or browser malfunction.
7. **Correction.** Decode the compressed fixture on the host to 16 kHz mono PCM in scratch, validate successful nonempty output and feed samples into the isolated packaged test. Keep all dependency, silence, speech and browser assertions.
8. **Required tests.** Exercise actual MP3 conversion, missing decoder, truncated input, empty audio and both positive and silent samples. Rerun against a fresh packaged engine, check browser exit and original engine integrity, then repeat all suites and debug probes.
9. **Unverified.** End-to-end completion, sensor permissions, physical recording, private receiver continuity, signed upgrade, OS range and live assistive workflows. No live broadcast or credential use.
10. **Recommendation.** Reject pending correction and independent verification. VERIFICATION INCOMPLETE.

---

## Earlier board record

# Shadow Studio: quality assurance review

Reviewer 04: Rebecca Lawson, Director of QA. Round 1.

## 1. Executive summary

Shadow Studio protects recordings, exports and projects very well. Interrupted saves, competing writers, engine crashes and reconnects are tested, and the packaged app passed its six-room probe. The weak area is information that arrives from elsewhere: news feeds, subtitle files, and numbers or dates written the way another region writes them.

I confirmed seven issues: one P1, three P2 and three P3. The most serious can replace a news story's headline and summary with a photo's file name and caption. The feed reader has no parsing tests, so nothing would catch it.

**Initial score: 76 / 100. Recommendation: reject for release until QA-S1 is fixed.**

## 2. Scoring criteria and initial score

These criteria are locked for later rounds. Checks the owner removed carry no weight. None of my criteria depended on them, so no weight moved.

| Criterion | Weight | Score | Justification |
| --- | ---: | ---: | --- |
| Core workflow correctness | 25 | 20 | Capture, Edit, Voice and Stream paths pass. Wire can show the wrong text (QA-S1). |
| Boundaries and unexpected input | 20 | 12 | Media and engine input are guarded. Feeds, dates and subtitles mishandle valid files. |
| State, persistence and recovery | 20 | 19 | Broad coverage of interrupted, conflicting and failed saves. I found no defect here. |
| Automated coverage and regression protection | 15 | 10 | Over 900 tests, but none for feed parsing or feed dates, and the update-replacement tests did not run. |
| Empty, loading and error states | 10 | 9 | The probe covered empty, blocked and recovered states. |
| Localization and window sizes | 10 | 6 | No clipped controls at 1120 points. Comma decimals, other calendars and weather units are not handled. |
| **Total** | **100** | **76** | |

## 3. Areas inspected

Wire feed, date and weather code; Edit subtitles, timecode, value fields and undo; Import options and caption output; Capture file naming; Stream recording names, destinations and storage; test suites, skipped tests and the packaged-app probe.

## 4. Evidence collected

- Read the full-suite log, `studio-package.log` and `studio-probe.log`.
- Compiled the product's own feed, date, subtitle and timecode code into small programs and ran them on made-up input. No network was used.
- Ran the recording-name date format under five region settings.
- Viewed five captured screens at 1120 points: Edit, Import, Wire, Voice and Stream.
- Switched on and ran four gated tests: a large feed refresh with offline reopen, 60 rounds of mutated projects, quitting while recording, and a stalled local uplink. All passed, as did the five subtitle tests.

## 5. Confirmed deficiencies

| ID | Severity | Category | Location | Evidence type |
| --- | --- | --- | --- | --- |
| QA-S1 | P1 | Incorrect result | `WireShadows/RSSClient.swift:220-270` | Executed |
| QA-S2 | P2 | Incorrect result | `WireShadows/Models.swift:301-334` | Executed |
| QA-S3 | P2 | Import failure | `ClipShadows/SubtitleFile.swift:12-35` | Executed |
| QA-S4 | P3 | Localization | `ClipShadows/Models.swift:326-343` | Executed |
| QA-S5 | P3 | Localization | `StreamShadows/Services/LocalRecorder.swift:195-203` | Executed (format only) |
| QA-S6 | P3 | Incorrect result | `WireShadows/WeatherClient.swift:72-73` | Complete trace |
| QA-S7 | P2 | Missing coverage | `Tests/WireShadowsTests` | Search and log |

Paths are relative to `Sources` unless they begin with `Tests`.

### QA-S1: Photo details can replace a story's headline and summary

- **Evidence:** I gave the parser a story with its own title and description, followed by `media:title` and `media:description`. The headline became "photo-1234.jpg" and the summary became "Snow outside the Capitol on Monday."
- **Expected:** the story's own title and description.
- **Actual:** whichever matching element comes last wins.
- **Impact:** the reader shows, stores and searches the wrong text.
- **Limit of evidence:** the input was made up. Five built-in New York Times feeds are likely to use these elements, but I did not fetch them.
- **Root cause:** the parser removes the namespace prefix, so `media:title` is treated as `title`.
- **Smallest complete correction:** keep the prefix. Accept only unprefixed RSS and Atom elements, plus `content:encoded` and `dc:date`.
- **Regression test:** a stored feed with media elements before and after the story's own fields.

### QA-S2: Valid feed dates are rejected or read as the year 26

- **Evidence:** these returned no date: "Tue, 22 Dec 2026 10:00 GMT", "22 Dec 2026 10:00:00 +0000", "2026-12-22T10:00Z" and "2026-12-22T10:00:00". A two-digit "26" became the year 0026.
- **Expected:** the first three are valid in their standards and should be read. The two-digit year should mean 2026.
- **Actual:** undated stories are judged by when they were first seen. Stories dated to the year 26 are discarded as old.
- **Impact:** old stories can appear new, and current stories can disappear without explanation.
- **Smallest complete correction:** make seconds and weekday optional, accept W3C dates without seconds, and expand two-digit years. Treat a missing time zone as UTC.
- **Regression test:** a table of every accepted form, plus invalid forms that must stay undated.

### QA-S3: Ordinary subtitle files are refused or imported with visible code

- **Evidence:** a caption file shaped like YouTube's automatic captions, where a cue contains a line holding one space, failed with "Check the timing and text in subtitle block 2. No captions were added." An SRT file with one empty cue was refused completely. `<i>`, `<v Ana>` and `&amp;` appeared as literal caption text.
- **Expected:** a cue ends only at a truly empty line, empty cues are skipped, and markup is removed or decoded.
- **Impact:** Import saves automatic captions in their original format, so a file downloaded in one room can fail in another.
- **Smallest complete correction:** separate cues only on empty lines, skip and report empty cues, strip tags and decode standard entities.
- **Regression test:** an automatic-caption file, an SRT with an empty cue, and a file with tags and entities.

### QA-S4: Go to Timecode rejects a comma decimal

- **Evidence:** "4,5" was rejected, although Edit displays durations with a comma in those regions. "0x10" was accepted as 16 seconds, and "90:00" was rejected.
- **Impact:** customers in much of Europe and South America cannot type a time the way the app shows it. An error is shown, so they can recover.
- **Smallest complete correction:** read seconds with the current region's decimal separator, also accept a period, and allow only digits and one separator.
- **Regression test:** "4,5" and "4.5" under English and German settings; reject "0x10" and "1e3".

### QA-S5: Recording names use the region's calendar and digits

- **Evidence:** for the same moment, the format gave 2026 in English, 2569 in Thai, and non-Latin digits with a different year in Arabic and Persian. I ran the same format separately, not a full recording. The dated name in `ResearchPackage.swift:9-14` has the same omission.
- **Impact:** recordings sort incorrectly and names differ between Macs. Capture already fixes its calendar.
- **Smallest complete correction:** use the `en_US_POSIX` locale for both formats.
- **Regression test:** create a name under Thai and Arabic settings and require the same result as English.

### QA-S6: Weather cuts off decimals and always uses American units

- **Evidence:** the title and summary convert temperatures to whole numbers by dropping the fraction, so 69.9 shows as 69. The change check beside them rounds the same value to 70. Units are always °F and mph.
- **Impact:** readings are up to one degree off, and most regions see unfamiliar units.
- **Smallest complete correction:** round the displayed values, and format them for the region.
- **Regression test:** 69.9, -0.6 and a metric region.

### QA-S7: News parsing has no automated tests

- **Evidence:** no test file mentions the feed client, the date parser or the weather client. The Wire suite covers storage, credentials and appearance.
- **Impact:** QA-S1, QA-S2 and QA-S6 reached this build unnoticed.
- **Smallest complete correction:** add stored sample feeds for RSS, Atom, media elements, damaged input and each date form.
- **Regression test:** the new suite itself, run without network access.

## 6. Concerns needing verification

- **Wire in light mode:** the compact image shows a dark reader beside a light inspector with nearly invisible white text. The probe takes the picture as soon as the window reports its new appearance, so this may be a transition frame. Capture it again after the change settles.
- Typing slowly in a caption or photo duration field may create several undo steps for one change.
- The update that replaces an installed copy was not exercised in this evidence.

## 7. Preferences and P4 enhancements

- Accept minutes and decimal seconds together, such as "1:30.5", in Go to Timecode.

## 8. Required tests

1. A regression test for each of QA-S1 to QA-S6, delivered with the suite in QA-S7.
2. The two signed-update replacement tests, run on scratch copies.
3. The disk-image tests for a full disk and a detached volume.
4. The Edit crash-recovery test and the Voice import fuzz test.
5. A settled light and dark capture of every room, including inspectors.

## 9. Unverified areas

Update replacement, uninstall, downloads from public sites, real speech generation, long sessions and behavior in non-English regions beyond the cases above. QA-S6 is a complete code trace.

Out of scope: real microphones and cameras, live broadcasts, paid providers, a second or older Mac, physical drive removal, power loss, a spoken VoiceOver review and first-time users.

## 10. Initial release recommendation

**Reject.** QA-S1 must be fixed first, because it can publish the wrong headline in the reader. QA-S2 and QA-S3 should ship with it, along with the parsing tests. The corrections are local, and the save and recovery work needs no redesign. I will rescore against the same criteria once the tests run.

## Round 2

Checked at 41acb81 with the Round 1 criteria and weights unchanged.

**Score: 98 / 100. Recommendation: approve from QA.**

All seven of my Round 1 defects are fixed. I also verified the 15 corrections assigned to me and reopened none. Release signing was checked by reading and by tests of its commands, because no release identity was used.

### Score

| Criterion | Weight | Round 1 | Round 2 | Reason |
| --- | ---: | ---: | ---: | --- |
| Core workflow correctness | 25 | 20 | 25 | Wire keeps each story's own words. Followed-story notices are posted, and packages opened from Finder show Edit. |
| Boundaries and unexpected input | 20 | 12 | 20 | Feed, date and subtitle inputs that failed before now pass, along with extra forms I tried. |
| State, persistence and recovery | 20 | 19 | 19 | Edit survived being killed during an export, a save and a copy. Its behavior on a full disk is still unproven. |
| Automated coverage and regression protection | 15 | 10 | 14 | Wire and the Import engine now have tests. Edit's disk tests cannot run in the normal temporary folder. |
| Empty, loading and error states | 10 | 9 | 10 | Damaged packages, a busy editor and a newer library each give a plain message. |
| Localization and window sizes | 10 | 6 | 10 | Comma decimals, weather units and file dates are corrected. The settled light Wire image is readable at 1120 points. |
| **Total** | **100** | **76** | **98** | |

### Evidence

- All 29 script tests passed when I ran them. The coordinator's full run shows the Swift suites and all 131 engine tests passing.
- I ran the targeted Swift tests for my defects. All passed.
- I ran the printed recovery commands in two shells against a synthetic library, with a second library beside it as a decoy.
- I killed Edit during an export, repeated saves and repeated copies. The earlier movie survived, and all 405 copied projects were readable.
- I imported 31 good and damaged audio files into Voice. Each imported or was refused cleanly. Mutated projects and the large feed test also passed.
- I viewed Wire, Voice, Stream and Import at 1120 points.

### Remaining deductions

| Points | Reason | What closes it |
| ---: | --- | --- |
| 1 | Edit's full-disk behavior has not been shown on a real small volume. | Fix QA-S8, then run the two full-disk tests. |
| 1 | QA-S8: the disk tests fail for a reason unrelated to the app. | Compare real paths and eject the volume on failure. |

### New defect

**QA-S8 (P3): Edit's disk-image tests fail in the normal temporary folder.**

- **Location:** `Tests/ClipShadowsTests/DiskImage.swift:52-55`, and the failure path in `attach()`.
- **Evidence:** both full-disk tests stopped with "The test image did not mount at the requested location." The volumes had mounted there and stayed mounted until I ejected them.
- **Cause:** the test shortens `/private/var` to `/var`, but the system reports the full path.
- **Impact:** customers are not affected. These tests are off by default, so the gap is easy to miss.
- **Regression test:** the two full-disk tests, run from the normal temporary folder.

### P4 observations, with no points deducted

- Feed dates with a named European time zone, such as "CET" or "BST", stay undated. The mail date standard does not define those names.
- An SRT cue with an empty line inside its text is refused with a clear message. The format does not allow it, but some players accept it.
- The opt-in crash test for saves rejects a hidden temporary file that the app removes later by design.

### Correction to Round 1

Round 1 listed two update-replacement tests as not run. Shadow Studio has no in-app updater, so they do not apply here.

### Not verified

Release signing with a real identity, the hosted checks on GitHub, and menu shortcuts pressed in a running app.

## Round 3

Checked at e4dfff0 with the Round 1 criteria and weights unchanged.

**Score: 98 / 100. Recommendation: approve from QA.**

QA-S8 is fixed, and I verified SS-061, SS-071, SS-083 and R2-2. I reopened SS-048, because new Import folders still use an old product name. The total is the same as in Round 2: one deduction closed and another opened.

### Score

| Criterion | Weight | Round 1 | Round 2 | Round 3 | Reason |
| --- | ---: | ---: | ---: | ---: | --- |
| Core workflow correctness | 25 | 20 | 25 | 25 | The packaged app passed its launch check in my own run. Its Import engine downloaded a file, cut a clip, and saved and restored a backup. |
| Boundaries and unexpected input | 20 | 12 | 20 | 20 | My damaged subtitles and feeds were read correctly or refused. |
| State, persistence and recovery | 20 | 19 | 19 | 19 | A failed Import backup leaves nothing behind. Edit's behavior on a full disk is still unproven. |
| Automated coverage and regression protection | 15 | 10 | 14 | 14 | QA-S8 is fixed. The old-name scan does not see the folder names that Import creates. |
| Empty, loading and error states | 10 | 9 | 10 | 10 | Edit's errors now say what happened and what to do next. |
| Localization and window sizes | 10 | 6 | 10 | 10 | Recording names do not change with the region. The rooms I viewed at 1120 points are readable. |
| **Total** | **100** | **76** | **98** | **98** | |

### Remaining deductions

| Points | Reason | What closes it |
| ---: | --- | --- |
| 1 | Edit's full-disk behavior has not been shown on a real small volume. The two tests were not run, because the Round 3 rules do not allow small disk images. | Run them where a small volume may be filled. |
| 1 | SS-048 (P3) is incomplete, and no test noticed. | Give new download and clip folders a Shadow Studio name, keep finding the old ones, and test both. |

### Reopened: SS-048 (P3)

- **Reproduction:** download a file or export a clip in Import, then choose Show in Finder.
- **Expected:** a folder with a Shadow Studio name.
- **Actual:** a folder named `VideoShadows-` followed by a long code. I saw this with the packaged engine, for a download and for a clip.
- **Location:** `Engine/videoshadows/runtime.py:17` and `Engine/videoshadows/media_tools.py:143`.
- **Note:** `Engine/videoshadows/library.py:59` already looks for two prefixes, so existing folders can still be found after a change.
- The recording and replay names are fixed, and files with the old names are still recognized.

### Evidence

- My targeted Swift tests, all 49 script tests and the 21 engine download tests passed. The coordinator's full run shows no failures.
- For QA-S8, I ran the old and new path comparison on a real temporary folder. Only the new one matched. I checked the eject step by reading.
- I tested Import backups with a simulated full disk, a failed check, an interruption and a second writer.
- I tried 17 subtitle files and 24 feeds of my own. A web page in place of a feed is refused without a crash.
- I found no regression in other rooms.

### P4 observations, with no points deducted

- When Import can't write a backup, the message is the raw system error and names a hidden temporary file.
- Hiding private addresses is slow after a very long run of backslashes: 3 seconds for 64,000.
- A direct link to `Harbor.mp4` is saved as `harbor.mp4.mp4`.
- After a missing blank line, a subtitle time without decimals still becomes caption text.

### New defects

None at P0 to P3.

### Not verified

Edit on a real full disk, release signing with a real identity, and the hosted checks on GitHub. Return to Edit took 290 ms in my run against a limit of 300 ms, but the Mac was too busy for a fair timing.

## Round 4

Checked at 0ac90d2 with the Round 1 criteria and weights unchanged.

**Score: 97 / 100. Recommendation: approve from QA, once GitHub's checks pass on this version.**

All nine corrections assigned to me hold. SS-071 is checked by reading only. The score is one point lower than in Round 3. SS-048 is closed, but I now count a wrong file name as a defect, and I hold one point for GitHub's checks. If that run passes, the score is 98.

### Score

| Criterion | Weight | Round 1 | Round 2 | Round 3 | Round 4 | Reason |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| Core workflow correctness | 25 | 20 | 25 | 25 | 24 | A paused queue stays paused. Direct links get a wrong file name (QA-S9). |
| Boundaries and unexpected input | 20 | 12 | 20 | 20 | 20 | The limit on feed prefixes is far above what real feeds use. I found no new fault. |
| State, persistence and recovery | 20 | 19 | 19 | 19 | 19 | The pause survives a quit and a killed engine. Edit on a full disk is still unproven. |
| Automated coverage and regression protection | 15 | 10 | 14 | 14 | 14 | SS-048 now has tests. No completed GitHub run has passed on this branch. |
| Empty, loading and error states | 10 | 9 | 10 | 10 | 10 | Backup failures now say what happened and what to do. |
| Localization and window sizes | 10 | 6 | 10 | 10 | 10 | Import (dark) and Wire (light) are readable at 1120 points. |
| **Total** | **100** | **76** | **98** | **98** | **97** | |

### Remaining deductions

| Points | Reason | What closes it |
| ---: | --- | --- |
| 1 | QA-S9 (P3): direct links are saved with a doubled ending and in lowercase. | Correct the name and test it. |
| 1 | Edit's full-disk behavior has not been shown on a real small volume. The two tests were not run, because the review does not allow small disk images. | Run them where a small volume may be filled. |
| 1 | The last completed GitHub run, on an earlier version, failed on two tests. The result for this version is unknown. | A passing run on this version. |

### Results

| ID | Result | Evidence |
| --- | --- | --- |
| SS-048 | Verified | A new download and a new clip went into folders named `Shadow Studio` and a code. Older folders are still found. |
| SS-071 | Verified by reading | Nothing changed since Round 3. |
| SS-085 | Verified | The scan of the test files reported the usual ways around the test helper. The complete run left the installed app's settings unchanged. |
| SS-093 | Verified | I ran every case with the real engine: pause, add, a scheduled item coming due, a killed engine, relaunch, a chosen item and resume. |
| SS-099 | Verified | The tests build and run in release mode, here and on GitHub for the earlier version. |
| SS-106 | Verified | Tests use their own captures folder, and the scan covers Capture and Stream. |
| SS-107 | Verified | The fault was real. With the old rules, the test's browser contacted a second address once. With the new rules it did not. |
| SS-109 | Verified | The test no longer counts files, and its new question finds a value that was really saved. |
| SS-114 | Verified, test only | Import settles in 16 layout passes for 332 views at the smallest window size. The cause of the stop on macOS 27.0.1 is not proven. |

The two bitrate tests passed when run alone.

### New defect

**QA-S9 (P3): A direct link is saved with a doubled, lowercase name.**

- **Reproduction:** use Quick Download on a direct link that ends in `Harbor.mp4`.
- **Expected:** `Harbor.mp4`.
- **Actual:** `harbor.mp4.mp4`. The library also shows the title in lowercase, with its ending.
- **Location:** `Engine/videoshadows/discovery.py:178-180` takes the title from the lowercase path. `Engine/videoshadows/downloader.py:184-187` then adds the ending again.
- **Impact:** the file plays, but every direct link gets a wrong name.
- **Smallest correction:** take the title from the original path, decoded and without its ending.
- **Regression test:** download `Harbor.mp4` and check the title and the file name.
- **Note:** this is older than the corrections. I listed it as P4 in Round 3. It is a wrong result, not an idea for later, so P3 is the correct severity.

### P4 observations, with no points deducted

- The scan of the test files still misses some unusual forms, such as a settings name on the next line or `UserDefaults.init`. It also accepts an Edit store that uses the test runner's shared settings. I found no existing test that causes harm this way.
- If Import's engine is killed while a server sends almost nothing, the item can stay marked as downloading for a while.

### Not verified

GitHub's result for this version, Edit on a real full disk, Import on macOS 27.0.1, release signing with a real identity, and menu shortcuts pressed in a running app. I read the complete run's results for the packaged app and did not start it myself. I did not check SS-093 through the installed background task.

## After Round 4

I checked the last corrections at 3885cc6 and 2812744, with the Round 1 criteria and weights unchanged.

**Score: 97 / 100. Recommendation: approve from QA, once GitHub's checks pass on the merged version.** If they pass, the score is 98.

The total is the same as in Round 4. QA-S9 is closed, but the correction for SS-120 brought a new fault, QA-S10.

### Score

| Criterion | Weight | Round 4 | Now | Reason |
| --- | ---: | ---: | ---: | --- |
| Core workflow correctness | 25 | 24 | 24 | Direct links keep their names. An item scheduled during a chosen download starts too early (QA-S10). |
| Boundaries and unexpected input | 20 | 20 | 20 | 33 unusual file names were saved safely. |
| State, persistence and recovery | 20 | 19 | 19 | Pause and resume work in every order I tried. Edit on a full disk is still unproven. |
| Automated coverage and regression protection | 15 | 14 | 14 | The new tests fail on the old code. I have seen no passing GitHub run. |
| Empty, loading and error states | 10 | 10 | 10 | A damaged library is spoken once, and the message after a crash is true. |
| Localization and window sizes | 10 | 10 | 10 | Import settles at the smallest window size. |
| **Total** | **100** | **97** | **97** | |

### Remaining deductions

| Points | Reason | What closes it |
| ---: | --- | --- |
| 1 | QA-S10 (P3): a new schedule is ignored while chosen items download. | Respect a time that is set after the run began, and test it. |
| 1 | Edit's full-disk behavior has not been shown on a real small volume. The two tests were not run, because the review does not allow small disk images. | Run them where a small volume may be filled. |
| 1 | I have seen no passing GitHub run for these corrections. | A passing run on the merged version. |

### Results

| ID | Result | Evidence |
| --- | --- | --- |
| SS-115 | Verified | The old rule failed with five of seven accent colors, and the new one passed with all. One companion test still fails with some light accent colors (P4). |
| SS-117 | Verified | Real downloads went back to waiting after a pause and resume. In the old code they ended as cancelled. |
| SS-118 | Verified | Ten orders of events each spoke the problem once. The old code was silent in nine. VoiceOver was not used. |
| SS-119 | Verified | `Harbor.mp4` keeps its name. Hostile names stayed inside their folder. |
| SS-120 | Verified, with a new fault | Failed, cancelled and scheduled items start when chosen. See QA-S10. |
| SS-121 | Verified | A killed download is cancelled, as the message now says. |
| SS-122 | Verified | The clean-up keeps folders that only look like its own. |
| SS-123 | Verified by reading | GitHub's log shows the fault. The new setup was tried only in part on this Mac, and I saw no GitHub run of it. |

### New defect

**QA-S10 (P3): An item scheduled while chosen items download starts at once.**

- **Reproduction:** choose two items and Download Now. While the first downloads, schedule the second for tomorrow.
- **Expected:** the second waits until tomorrow, as it did before SS-120.
- **Actual:** it starts right after the first, and its scheduled time is erased.
- **Location:** `Engine/videoshadows/storage.py:467` ignores the start time of every chosen item throughout the run.
- **Regression test:** schedule the second chosen item while the first downloads. It must wait and keep its time.

### Not verified

GitHub's result, a new build of the packaged app, the whole Swift suite on the merged version, Edit on a real full disk, and VoiceOver.

**SS-124:** it corrects QA-S10 for every change made after a run begins, but an item chosen during another chosen run and then scheduled still starts at once (P3, seen through the app's model), so QA-S10 stays open and the score stays 97/100, or 98 once GitHub passes.

**Last corrections:** QA-S10 is closed and SS-116's third part is verified, but dragging a column wider in Import's smallest window pushes the inspector up to 192 points past the edge (new, QA-S11, P3, seen in the layout test and not in the running app), and I expect GitHub's rooms visit to fail on the new 1200-point limit, so the score stays 97/100, or 98 once GitHub passes.

**SS-125 (QA-S11), be9f63b:** partly verified. I dragged both columns with mouse events at 1120, 1130, 1200, 1250, 1311 and 1312 points, shrank the window with both columns wide and the inspector shown, returned from another room, and tried the largest text sizes. The page ended inside the window each time. This was the test's copy of Studio's layout on macOS 27.3, not the running app.

- **Still open (P3):** drag the inspector to 420 points in a window of 1500, hide it, shrink the window to 1120 and show it again. The page ends 102 points outside, or 109 with a wide sidebar. It is the same before and after be9f63b. Closing and opening the inspector does not help, nor does widening by 10 points. Choosing another page or widening the window fully does.
- **Regression test:** `resized` misses this, because it shrinks with the inspector shown. Hide it before shrinking, then show it.
- **P4, older:** column widths go back to 210 and 300 on every change of page or return to the room.
- **P4, acceptable:** in the smallest window the sidebar now stops at 217 points, also with the inspector hidden. Long project and tag names are cut sooner.

QA-S11 stays open, so the score stays 97/100, or 98 once GitHub passes.

## Final review

Version `bcfc1a05`, 23 December 2026. Same criteria as before. `9c7859a` came during this review; I read it.

**Score: 97/100 now, 98/100 once GitHub's whole run passes.**

### SS-114: is the cause shown, and is the skip honest?

**The cause is shown well enough to act on.** The clearest evidence is run 51273017321, where one machine with macOS 27.0.1 ran the same commit both ways:

| Runner | Result |
| --- | --- |
| Stamped 15.0, like the app | All 7 arrangements, all 6 ways of hosting and both counting tests pass. At most 15 layout passes for 329 views |
| Plain, with macOS 27's design | Stopped by macOS: more layout passes than views |

- In run 51260806359 the plain runner failed 12 of 13 cases. Only the large window passed. So the fault belongs to small windows, not to the whole page at every size.
- The packaged test app visited every room on 27.0.1 in runs 51273017321 and 51276526469, including the column drags.
- **Limits:** the stamped runner is also re-signed and reduced to one processor type, so the design version is not the only difference. Why macOS 27.0.1 never settles is not known. On macOS 27.3 both runners pass, so only GitHub shows the fault.

**The skip is honest.** It names its reason in the log. The same tests run in the app's design, on GitHub in both jobs. `test-interface.sh` fails when its log holds the skip message, and I confirmed that the runner prints that message. The packaged app is checked separately. The plain runner tested a design that no customer gets.

**Raising the SDK stamp: guarded, with one gap (P4).**
- `test-interface.sh` stops if the app isn't stamped 15.0, and the tests' own check is fixed to 15.0. So nobody can raise the stamp without noticing.
- Someone who changes both would then rely on GitHub still having 27.0.1. The developer's Mac would pass, and customers on 27.0.1 could get a crash in Import's small window.
- Suggested: write "test Import on macOS 27.0.1 first" beside `STAMP` in `scripts/bundle.py`, not only in the test.

### GitHub

- Run 51276526469: `rooms` passed. `mac` **failed**: one of the 21 tests in Edit's `InterfaceTests`, `momentSearchKeyboardCommit`. The step that builds the release app was therefore skipped.
- The test allowed 0.15 s for search results. `9c7859a` waits for the finished result, up to 10 seconds, and still checks the same outcome. That is a fair correction, not a weaker test.
- Its run, 51284123262, had `rooms` passed and `mac` still running when I last looked.

### Findings

| ID | Severity | State |
| --- | --- | --- |
| QA-S10 | P3 | Closed (SS-124) |
| QA-S11 | P3 | **One path open.** Widen the inspector in a large window, hide it, shrink the window, show it: the page ends about 100 points outside. `ContentView.swift` has not changed since I found it |
| Column widths return to their defaults on a change of page | P4 | Open, older |
| SDK stamp note | P4 | New |

### Final score

| Criterion | Weight | Score | Missing |
| --- | ---: | ---: | --- |
| Core workflow correctness | 25 | 24 | QA-S11 |
| State, persistence and recovery | 20 | 19 | Edit on a real full disk is unproven |
| Automated coverage and regression protection | 15 | 14 | No complete GitHub run has passed |
| All other criteria | 40 | 40 | |
| **Total** | **100** | **97** | |

**For the score to hold:** `mac` and `rooms` both pass on the final commit, including the release build that has not run on GitHub yet. A crash of the real app there blocks release.

**Not checked by me:** the packaged app by hand, and the last complete local check on this exact commit. That check ran on `cc615d03`. Since then only tests, scripts and the visit's own code changed.

## Addendum to the final review: `9c7859a..da980fc`

**Score: 97/100. Approve on quality grounds, if both GitHub jobs pass on the final commit.** By reading, plus one small test of the workflow's shell code. I found no new P0 to P2 and no regression.

### The changes

- **Product:** only two sentences about support reports. They now promise less and tell people to read the report first. No test holds this wording, and none is needed.
- **Known issues in the Guide:** the entry on Import's inspector describes QA-S11 as I measured it, with the right way out. QA-S11 stays open (P3).
- **SDK stamp note:** it is now beside `STAMP` in `scripts/bundle.py`. That P4 is closed.
- **Complete local check:** every step in the summary of `e2528bff` passed. `da980fc` changes only the workflow.

### The hang on GitHub: P3, cause unknown

| Question | Answer |
| --- | --- |
| Did it hang, or was it only slow? | It hung. The group took 57 and 63 seconds in the two earlier runs I checked. Here it was silent for 28 minutes, and its test runner was still there when the job was stopped |
| Where? | Not known. Output arrives in blocks of 16 KB. The rest of this group is under 3 KB, so everything after the last visible line would be hidden, up to and including the exit of the runner |
| Best suspect | `newPanelForEachSelection`. File panels depend on another macOS process, and this test takes 2 to 3 seconds there. The other remaining candidates are the last drawing cases and `TestCleanupTests`. This is a guess |
| A fault in the app? | No evidence for it, but not excluded. `StudioPanel` is product code that only creates and sets up Apple's panel |

It doesn't block release by itself. It becomes P2 or higher if a sample shows Studio's own code waiting, or if the packaged app hangs.

**The new sampling step works in principle.** From an earlier run's times it starts about 19 minutes into the job, so it samples at about 54 of 75 minutes. It adds evidence and hides nothing. It doesn't stop the stuck test, so the job still fails.

**One small fault in it (P4).** If the tests pass but take more than 35 minutes, the clean-up at the end finds nothing to stop and the step fails. I confirmed this with both versions of bash. The tests normally need about 22 minutes, so it is unlikely. It can only fail a good run, never pass a bad one. Correction: end the clean-up with `|| true`.

### Score after the addendum

Unchanged at 97: 1 for QA-S11, 1 for Edit on a real full disk, 1 for GitHub.

| GitHub on `da980fc` | Score | Meaning |
| --- | ---: | --- |
| Both jobs pass | 97.5 | Approve. The last half point needs the cause of the hang, or several passing runs in a row. This replaces the 98 I gave before the hang |
| The same group hangs again | 97 | No approval yet. Read the sample first |
| Another test fails | 97 or lower | No approval until it is explained. Severity decides |
| The packaged app crashes or hangs | No score | Release blocked |

## Final: GitHub run 51295954091 on `da980fc`

**Score: 97.5/100. Approve on quality grounds.** I read the whole `mac` log's results and skips, and the steps of both jobs. I built nothing.

- **Both jobs passed on the exact commit**, including the release app's build, signing and engine check, which had not run on GitHub before.
- **No test failed.** Edit's `momentSearchKeyboardCommit`, which failed on GitHub earlier, passed in both runners.
- **The group that hung finished in 61 seconds** (29 tests). `newPanelForEachSelection` took 2.5 seconds. The 121 seconds and 287 tests in the coordinator's message belong to another group.
- **Skipped tests are not hidden gaps in this run.** `sustainedEditing`, `workspaceHandoffs` and the tests of Import's page are skipped in the main run and pass in their own steps. The rest are mostly long, benchmark, full disk, crash and real update tests that need a switch. A skip isn't a pass: this run proves nothing about those.
- **Not proven by this run:** the live encoder's timing. The log says the runner supplied too few frames. The local check passed it.

### Ruling on SS-127

| Question | Answer |
| --- | --- |
| Severity | P3, test reliability |
| State | **Open**: seen once, cause unknown, not reproduced. Not "corrected" or "verified" |
| Blocks approval? | No. No sign of a fault in the app, the same group passed before and after, and a hang fails the job instead of hiding |
| Raise to P2 or higher | A sample shows Studio's own code waiting, or the app hangs when it opens a file panel |
| Close | The cause is found and corrected. After ten passing runs in a row it may be closed as "not reproduced" |

### Score after the GitHub run

| Missing | Points |
| --- | ---: |
| QA-S11, Import's inspector (P3, in Known issues) | 1 |
| Edit on a real full disk | 1 |
| SS-127 has no known cause | 0.5 |
