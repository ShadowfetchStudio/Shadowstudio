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
