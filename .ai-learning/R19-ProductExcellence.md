# Shadowstudio · ShadowCode Product Excellence Score

**Hypothesis** — Can creators mark and find a frame reliably while a long edit scrolls, and keep a clean local recording if an output stalls?

19 December 2026 · Shadow Studio 0.1.0, build 16 (`39dcfb0`) to build 17 on `crucible/r19`. Mac mini M6, 24 GB, macOS 27.3. See the [Crucible report](CRUCIBLE_2026-12-19_R19.md) for the engineering score, test boundaries and real-time media evidence.

## Five workflows

The same five cross-room jobs as R18 ran in three alternating pairs using `scripts/workflows.sh`. Both debug builds used the same packaged Import engine and fresh synthetic data per pair. Each cell reports median preparation + median transfer time in milliseconds. Preparation includes the fixture's recovery checks. The transfer timer ends on automatic return to Edit. R19 additionally checks that the project is already saved at that point. Each transfer kept the project ID. A fresh store verified the media bytes or caption.

From Edit, select the source room and send its prepared selection. Each successful job takes two actions and two room changes including the automatic return, with zero switches to another app. The first run in each test also sends an empty selection before retrying. A returning user reopens the same project with new material. The harness tries a missing capture on return and makes an extra Edit–Wire round trip to check reader identity. Those checks are outside the normal two actions. No human decision time is included.

| Task | New before | New after | Returning before | Returning after |
| --- | --- | --- | --- | --- |
| Add a still capture | 0.71 + 13.90 | 0.52 + 14.37 | 0.41 + 13.03 | 0.37 + 12.10 |
| Send a voice clip | 5.38 + 23.45 | 2.71 + 24.56 | 4.69 + 25.90 | 3.33 + 23.81 |
| Add the latest recording | 239.32 + 4.93 | 233.85 + 4.31 | 228.20 + 6.21 | 234.04 + 4.47 |
| Send an item from Import | 263.49 + 8.89 | 269.56 + 4.44 | 288.08 + 4.94 | 244.31 + 6.72 |
| Turn a headline into a caption | 480.76 + 1.49 | 433.97 + 1.82 | 399.46 + 1.58 | 414.77 + 2.42 |

Median total time per five jobs fell from 1,086.71 to 981.07 ms on first use and from 1,004.79 to 962.52 ms on reopening. The five transfers alone took 53.74 to 47.08 ms and 49.86 to 53.19 ms respectively. These totals come from individual runs. They can differ from summing per-job medians. Three trials on a shared Mac give directional evidence. Returning transfers did not consistently speed up.

### Inside Edit

The separate optimized `CS_WORKFLOW_BENCH=1` test ran three alternating pairs on one ten-second video. Each task stays in Edit. The counts model user actions, including every repeated choice. Medians in ms measure controller work with playback disabled. Times displayed as zero rounded to less than 0.05 ms.

| Task | Actions new / returning | New R18 → R19 | Returning R18 → R19 |
| --- | ---: | ---: | ---: |
| Import onto the timeline or reopen | 3 / 0 | 10.2 → 13.4 | 0.7 → 0.6 |
| Name a marker | 4 / 4 | 0.1 → 0.1 | <0.05 → <0.05 |
| Find it again | 3 / 3 | 0.2 → 0.2 | 0.1 → 0.1 |
| Split, trim and undo | 5 / 5 | 0.1 → 0.1 | <0.05 → 0.1 |
| Export the chosen range | 9 / 7 | 1.5 → 3.5 | 0.1 → 0.1 |
| Render those two seconds of ProRes 422 HQ | 0 / 0 | 495.4 → 452.1 | 279.3 → 273.9 |

Reopening and retaining export choices already removed five actions on return in R18. The new timecode entry offers a separate three-action route from a known frame address. Press ⌘J, type the address and press Return. It does not change the modeled counts for marker search. See the [timing and interface review](CRUCIBLE_2026-12-19_R19.md#4--refinement) for native field entry and error recovery.

## Evidence and points

Feature count earns 0 points. Give each score a reason and a reproducible reference.

| Category | Cap | Before | Before evidence | After | After evidence |
| --- | ---: | ---: | --- | ---: | --- |
| Workflow efficiency | 25 | 23 | Ten handoffs and asynchronous Save. Import onboarding interrupts Edit. | 24 | Direct frame entry takes three actions. All five handoffs keep the editor available. The complete route got faster in both paired medians, though returning transfers alone did not. |
| Usability | 20 | 19 | Persistent selection and search. No timecode entry. | 20 | All five new and returning routes retain context. A bad timecode stays editable with frame-rate guidance. Dismissing setup, retrying a failed take and undoing a linked edit preserve the work. |
| Reliability | 15 | 14 | Save and interruption checks. Sender startup and intermittent restarts unresolved. | 14 | Both encoder startup orders survived ten repetitions. The eight-hour edit test verified the project after every reopen. Recovery preserved the source after a real restart. One receiver missed the continuity target during extreme load, and provider recovery remains untested. |
| Performance | 15 | 13 | Rapid Save submission. Fitted layout medians of 115 and 74 ms on this retest. | 14 | The paired 1,000-cut test went from 1,685 to zero layout updates above 16.67 ms. With drawing included, six of 720 jumps across the larger sets still exceeded a refresh. Normal launch times varied, with slower fresh profiles in both balanced sets. |
| Visual craftsmanship | 10 | 9 | Native dark and compact layouts. Weak light-mode labels. | 10 | Both appearances at both widths in six rooms, a visible edge under overlapping captions, correct clock and needle placement, and greater than 6 to 1 contrast in all three sampled export cues. |
| Distinctive value | 10 | 9 | Five direct sources for the same edit. | 10 | A local take survives a lost destination. Send it to the same edit as a capture, narration, imported footage and a headline. All five return to the project without another app or a manual save barrier. |
| Accessibility | 5 | 4 | Human confirmation of spoken Edit search results. Other rooms checked through AX. | 4 | Keyboard entry, high contrast, motion preferences and native controls were exercised. Human speech confirmation covers the earlier Edit search. Navigation through all six rooms with speech remains open. |

## Review record

- Engineering, failure tests and performance — [Certification](CRUCIBLE_2026-12-19_R19.md#5--certification) separates sender, encoder and receiver counts. The physical Mac delivered all 150 live pictures on both paths in each of three runs. Both sanitizers passed the 143 selected cases. Layout timing excludes the wait for the decoder.
- Product design, native fit and accessibility — [Refinement](CRUCIBLE_2026-12-19_R19.md#4--refinement) records the review of both appearances, compact controls and keyboard recovery. The clock now doubles as a field. Each short cue keeps its own accessible name, Help and menu.
- First use with clean settings and a returning user — Three pairs with new libraries and their reopens are shown above. Inline Import setup allows leaving and returning. Reopening retained export options, markers and the article selection. These were scripted journeys without participant decision time.
- Alternative, comparable task, source and date — [Final Cut Pro timecode entry](https://support.apple.com/guide/final-cut-pro/navigate-using-timecode-ver1632d762/mac) and [OBS local recording](https://obsproject.com/kb/advanced-recording-guide-and-multi-track-audio), reviewed 19 December 2026. The [comparison](CRUCIBLE_2026-12-19_R19.md#workflows-in-other-editors) covers reaching a known frame and recording through a network interruption. No head-to-head timing claim.
- Security or data-loss blockers and distribution checks — No blocker found in the tested paths. Recovery preserved the interrupted recording. The notarized arm64 ZIP passed signature, checksum and Gatekeeper checks. [Distribution evidence](CRUCIBLE_2026-12-19_R19.md#distribution-checks) includes a forward and reverse upgrade rehearsal. Removable media loss and live permission revocation remain untested.
- Biggest remaining friction, discarded approach and next experiment — Decoding the last requested frame can still take much longer than drawing the timeline. Redrawing all clips on each seek also scaled poorly. Measure requests from the field to the displayed pixel on mixed 4K and proxy footage, alternating source formats and controlling disk load. Keep the exact last-frame and zoom checks.
