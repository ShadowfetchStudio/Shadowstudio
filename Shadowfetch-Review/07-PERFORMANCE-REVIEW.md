# Performance review · Shadow Studio

Reviewer 06, Marcus Chen, Performance Engineering Lead. Round 1, 22 December 2026, commit 7e8ded5, build 24.

## 1. Executive summary

**Score: 76/100.** Launch is excellent at 0.16 seconds, idle work is close to zero and memory is bounded where I checked. One P2 needs fixing before release: **switching to Edit freezes the app for about half a second, every time.**

The cause is known. The editor's inspector sliders make macOS calculate a position for every possible step, over 1,200 of them on one page. That work took 84% of the time spent opening Edit. Leaving Edit pays for it too, because the hidden editor is still laid out.

Is the hardware used as efficiently as reasonably possible? In the background, mostly. In the room every transfer returns to, no.

## 2. Criteria and initial score

These criteria are locked for later rounds.

| Criterion | Weight | Score | Why |
|---|---:|---:|---|
| Launch and idle cost | 15 | 14 | Ready in 0.156 to 0.165 s, five launches. The idle Import engine uses 0.02% CPU |
| Main-thread responsiveness | 25 | 14 | PERF-S1. Capture and Voice also take about 0.3 s |
| Media pipeline under load | 20 | 16 | Drops are bounded and most cycles had none, but a loaded run lost 565 frames |
| Memory and long sessions | 10 | 9 | No growth trend found. The replay buffer has a fixed limit |
| Background, network and database work | 10 | 9 | Indexed paged reads, cached feeds, background project saves |
| Download and installed size | 10 | 6 | 616 MB installed and 243 MB to download. PERF-S2 |
| Repeatable performance evidence | 10 | 8 | Good latency and soak tools. Room switching has no limit that fails a build |

Scope note: live-broadcast and real-device parts were left out of the media criterion. Its weight stays on synthetic streaming and recording.

## 3. Areas inspected

Launch, room switching, the editor and its saves, Stream encoding and recording, the replay buffer, the Import engine, Wire storage and feeds, Capture history, Voice library saves and everything in the release bundle.

## 4. Evidence collected

All runs were on one Apple silicon Mac mini with 24 GB, macOS 27.3. Other reviewers were using it, with load averages of 4 to 9.

**Room switching** (`quit-stress.py --scenario latency --times 5`, a project with one clip):

| Room | First visit, ms | Return visit, ms |
|---|---:|---:|
| Edit | 509–591 | 503–535 |
| Capture | 309–380 | 283–337 |
| Voice | 262–300 | 287–352 |
| Stream | 160–200 | 91–126 |
| Import | 100–141 | 75–92 |
| Wire | 34–58 | 26–50 |

**Returning to Edit** (`--scenario editloop:20 --times 2`): median 517 and 567 ms, worst 707 ms.

These figures come from the debug test build, because the release build has no such probe. The profile shows almost all the time inside Apple's frameworks, with app functions barely visible. I therefore expect a similar release result, but have not measured one.

**Other checks**

- Release launch, five times: ready in 0.156 to 0.165 s, and quit in 0.080 to 0.140 s.
- Slider comparison, same ranges, three runs: 28 to 38 ms with steps, 5 to 14 ms without.
- Import engine idle, three 20-second runs: 0.01 to 0.02% CPU and 18 to 39 MiB.
- Existing mixed-media soak log: 229 cycles, 565 dropped frames, 199 cycles with none.
- Voice library save, equivalent data: 5 ms for 1,000 clips and 22 to 24 ms for 5,000.
- Release bundle: every large file measured, and the suspect library tested by removing it from a copy.

## 5. Confirmed deficiencies

| ID | Severity | Defect |
|---|---|---|
| PERF-S1 | P2 | Opening Edit blocks the main thread for about 0.5 s on every visit |
| PERF-S2 | P3 | The bundle ships a 35 MB library that nothing uses |

### PERF-S1 · Half-second freeze when opening Edit

- **Category:** Main-thread responsiveness.
- **Place:** `Sources/ClipShadows/InspectorPane.swift:390-393`, with the step defaulting to 0.01 at lines 373 and 376. `Sources/Shadowstudio/StudioSurface.swift:48-53` keeps the hidden editor in the layout.
- **Reproduce:** Build the debug test app and run the two scenarios above.
- **Expected:** A room already in memory appears within about 100 ms.
- **Actual:** About 500 to 590 ms, no faster on return. Clicks and keys wait.
- **Evidence:** Of 1,988 profile samples opening Edit, 1,677 (84%) were in AppKit rebuilding slider tick marks. Of 902 samples switching from Edit to Wire, 679 (75%) were the same work.
- **Impact:** Edit is where every transfer lands, so people meet this pause many times in a session.
- **Root cause:** Giving a macOS slider a `step` creates one tick mark per step. The Clip page alone has 1,231. macOS rebuilds them all whenever the editor's appearance changes, which happens on every switch in or out.
- **Refutation attempted:** I suspected the debug build, but app code barely appears in the profile. I also tested the sliders alone. Removing steps cut their cost by half to four fifths, but saved only about 15 to 30 ms per change. The app rebuilds them under heavier conditions, so the full gain must be measured in the app.
- **Smallest correction:** Remove `step: step` from this slider. Its setter already rounds to the step. Check that arrow keys and VoiceOver adjustments still move by a sensible amount, and add an explicit adjustment if not.
- **Regression test:** Run `editloop:20` and fail above an agreed limit. I suggest a 150 ms median. Add a test for the arrow-key and accessibility step.

### PERF-S2 · Unused 35 MB library in the bundle

- **Category and place:** Installed size. `Engine/packaging/engine.spec`, in the `needed()` filter.
- **Reproduce:** Look for `libonnxruntime.1.32.0.dylib` in the bundled engine.
- **Expected:** Only files the engine loads are shipped.
- **Actual:** The file is 35.1 MB, or 9.6 MB compressed. The Python module that does the work does not link to it, and no other bundled file mentions it. Speech detection ran correctly on a copy with it removed.
- **Impact:** Extra download and disk use for every customer, about 4% of the download.
- **Root cause:** The packaging step collects everything in the package.
- **Smallest correction:** Exclude that file in `needed()`.
- **Regression test:** The packaged-engine check fails if the file is present, and speech detection still runs.

## 6. Concerns needing verification

- **Dropped frames in long mixed sessions.** This is the known item and my top concern. 342 of the 565 drops fell in three of 229 cycles, with no upward trend. Other heavy tests ran at the same time, and the test uses software encoding. That suggests load rather than a leak, but I have not proved it. The app drops the oldest waiting frame by design.
- **Capture and Voice take about 0.3 s to open.** I measured the delay but did not profile the cause. Leaving Edit for Capture includes some PERF-S1 work, so measure both again after that fix.

## 7. Preferences and P4 enhancements

- Strip local symbols from the main program and keep a separate symbol file for crash reports. It would shrink from 40.9 to 14.5 MB, or 3.3 MB compressed.
- Leave out the browser package's small unused extras, a 3 MB video tool and a 4 MB viewer, if a test confirms they are unused.
- Considered and rejected:
  - Changing the Import engine's half-second check. It costs 0.02% CPU.
  - Moving Voice library saves off the main thread. They take 5 ms at 1,000 clips.

## 8. Required tests

1. Room-switch timing after PERF-S1, for all six rooms, at least five launches.
2. The mixed-media soak repeated with nothing else running, with load recorded per cycle.
3. Speech detection from a package without the unused library.

## 9. Unverified areas

- Room switching in a release build.
- Battery use and hardware-encoder behaviour over long sessions.
- Edit with hundreds of clips, and Wire with a very large library.
- The separate release packaging scripts, which are not in this repository.

Out of scope: microphones and cameras, live broadcasts, paid providers and accounts, a clean second Mac, older Macs, drive removal, power loss, spoken VoiceOver review and first-time users.

## 10. Initial release recommendation

**Reject this round.** PERF-S1 is an open P2 in the app's central room. The code change is small, but it must be measured in the app and checked for keyboard and VoiceOver use. PERF-S2 is a one-line exclusion.
