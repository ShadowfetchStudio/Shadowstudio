# Shadow Studio · 25 December 2026 · CISO · Evelyn Morgan

The second pass appears first. A reviewer’s checkpoint may predate final reruns. Record 16 contains the final execution results. The central disposition in 13 resolves duplicate reports and supersedes interim statuses.

## Evelyn Morgan · Round 2 · Shadow Studio

**83/100, up from 66. VERIFICATION INCOMPLETE.** Same five criteria, each scored for implementation and disclosure (15) plus execution (5).

| Criterion | Before | Now | Evidence |
|---|---:|---:|---|
| Credential lifecycle | 10 | 14 + 3 | Policy corrected, identity tests passed in ss-suite1. Independent simulated Wire writes and private token tests passed |
| Permission and network boundaries | 14 | 14 + 2 | ss-sre-second checks offline transcription. ss-verify1 exercised local browser and speech fixtures only |
| Storage and retention | 14 | 14 + 2 | Credential file preservation and bounded media staging tests passed. Whole backup exclusion remains open |
| Diagnostic privacy | 13 | 15 + 3 | Corrected warning and three passing support report cases |
| Release configuration | 15 | 13 + 3 | ss-package passed ad hoc debug packaging. ss-scripts1 passed 80 tests. Independently ran codesign --verify --deep --strict and checked the actual test bundle. Only camera and audio-input grants on main executable |

**SS25-07, independently verified as a documentation correction.** Stripping comments produced exact line matches against 6d3c8c9 for Sources/StreamShadows/Services/KeychainStore.swift and Sources/WireShadows/SettingsStore.swift. Lines 25–27 and 282–284 respectively plus SECURITY.md line 28 explain file-based semantics. Existing account, service and deletion paths remain intact. [Apple TN3137](https://developer.apple.com/documentation/technotes/tn3137-on-mac-keychains) and [attribute requirements](https://developer.apple.com/documentation/security/ksecattraccessible) support retaining compatibility. The existing mock checks the requested dictionary attribute only. No device-only class or migration was demonstrated.

**SS25-13 independently verified.** Sources/Shadowstudio/SupportReport.swift lines 57–59 warns users ordinary words may remain and asks them to inspect exports. In scratch/board25/logs/ss-ciso-check two writes were blocked by sandbox permissions. Isolated retry ss-ciso-check2 passed all seven tests, including three ShellTests, three CredentialFileTests and one mock Wire case. The saved report retained New Project, hid the quoted sentinel and included both warnings.

**Limits.** No live credentials, signed user upgrade, real permission prompts, full archive exclusion or production signature tested. Debug signing does not prove distribution readiness. No full-suite claim.

## Independent intake

# Evelyn Morgan · 03 · Shadow Studio · 6d3c8c9

1. **Executive summary.** The six rooms document data movement, with concrete controls for local captions, web sessions, backup exclusions and redacted stream messages. Keychain tests overstate what is established for storage classes.
2. **Initial score 66/100.** Five equal 20-point criteria, up to 15 for consistent implementation and disclosure and 5 for direct execution per criterion. Credential lifecycle 10/20, permission and network boundaries 14/20, storage and retention 14/20, diagnostic privacy 13/20 and release configuration 15/20 including two points for plist checks. No other runtime credit.
3. **Areas inspected.** Mac permission declarations, executable entitlements, Stream and Wire credential paths, logs, backup guidance, caption and web settings, package targets and engine dependency inventory (Package.swift lines 6–22, Engine/requirements-lock.txt).
4. **Evidence.** Ran plutil -lint successfully on Info.plist and Resources/{Shadowstudio,Engine}.entitlements. Info.plist lines 46–61 describes media access. Main app requests camera and audio input. Engine declares JIT and unsigned executable memory separately. scripts/bundle.py lines 334–336 checks grants. Resources/PRIVACY.md lines 9–16, 41–44, 52–77 records network contacts, automatic refresh and local retention. Resources/APPLICATION_RECOVERY.md lines 27–39 distinguishes excluded credentials from sensitive preferences. Under Sources, ClipShadows/SmartAutoTools.swift lines 43, 93 and VoiceShadows/AudioServices.swift lines 617, 683 require local recognition. StreamShadows/Services/StudioLayers.swift line 196 uses private web storage. RTMPStreamer.swift lines 401–406, 1374 and StreamShadows/ViewModels/StreamViewModel.swift lines 1461–1463 filter secrets. DestinationChanges.swift lines 56–83 handles deletion and retry. WireShadows/BridgeCredential.swift lines 16–47 locks and rotates private tokens.
5. **Confirmed deficiency SS-CISO-01 · P2 · Keychain configuration.** Compare Sources/StreamShadows/Services/KeychainStore.swift lines 61–77, 86–96 and Sources/WireShadows/SettingsStore.swift lines 306–340 with [Apple’s attribute requirements](https://developer.apple.com/documentation/security/ksecattraccessible) and [TN3137](https://developer.apple.com/documentation/technotes/tn3137-on-mac-keychains). Both paths request device-only accessibility classes using the default file-based Mac Keychain. The classes cannot establish the intended unlock controls there. Tests/WireShadowsTests/CrucibleR26Tests.swift lines 7–40 inspects dictionary values through a mock, leaving backend behavior unproven. This mismatch can lead maintainers to depend on an unsupported guarantee. No lost or exposed credentials observed.
6. **Potential concerns.** Confirm the engine’s runtime exceptions are still required for each signed binary. Check that denied reads and genuinely empty credentials remain distinguishable to customers.
7. **Correction.** Preserve service names, per-library identities, existing credentials and retry behavior. Align queries, code comments and tests with the actual login Keychain model. Require tested migration and matching signing entitlements before moving to a different backend. Open pending independent verification.
8. **Required tests.** Exercise injected operations for updates, add, failure preservation and deletion across both stores. Verify prior synthetic records survive an isolated signed upgrade. Run KeychainNameTests, CredentialFileTests, CrucibleR26Tests, ImportPrivacyTests, bundle tests, denial/retry and offline restore with synthetic data. Check redaction in saved diagnostics.
9. **Unverified.** Three plist syntax checks. No live Keychain, capture permission flows, signed release inspection, runtime dependency maintenance review or backup round trip in this pass.
10. **Recommendation.** VERIFICATION INCOMPLETE pending configuration correction and independent runtime evidence.

---

## Earlier board record

# Shadow Studio: Chief Information Security Officer review

Reviewer 03, Evelyn Morgan. Round 1. Scope: the app, Import engine, bundled resources and scripts.

## 1. Executive summary

**Can customers reasonably trust this company with their information?** The engineering supports trust more than the paperwork does. Stream keys stay in Keychain and out of the encoder's command line. Speech recognition is required to run on the device. Wire's local service is off by default and authenticated. Browser widgets cannot use the camera or microphone.

The main problems are statements that are not true. Import's Privacy page says Shadow Studio contacts only sites you inspect, but Wire contacts news, market and weather services. Import says support reports contain no full web addresses, but a test report did. The privacy document in the app covers one of six rooms. The committed build script also omits the hardened runtime and device entitlements used by the signed preview.

I found no stream key exposure or unauthenticated access to private data.

**Score: 76/100. Recommendation: do not release until SEC-S1 to SEC-S3 are fixed and verified.**

## 2. Scoring criteria (locked) and initial score

| Criterion | Weight | Score | Why |
| --- | ---: | ---: | --- |
| Access control and user consent | 20 | 18 | Clear purpose strings, explicit handoffs, optional services off by default and widget capture denied. |
| Credential storage and handling | 15 | 14 | Keychain, failed-save handling and masked encoder arguments. SEC-S4 weakens browser cookies. |
| Local service authentication and network boundaries | 15 | 14 | Loopback, random token, host check and limits. Custom feeds refuse private addresses. |
| Platform hardening and supply chain | 15 | 10 | The finished build 24 is signed, notarized and hardened. That result is not reproducible from the repository (SEC-S3), and hashing is uneven (SEC-S7). |
| Privacy disclosures and security documentation | 15 | 8 | Wire's policy is detailed. The app-wide picture is false or missing (SEC-S1, S5, S8). |
| Retention, deletion and data at rest | 10 | 7 | Private files are created carefully. Import history has no permanent erase (SEC-S6). |
| Diagnostic and logging privacy | 10 | 5 | Stream logs remove known secrets. Import reports break their promise (SEC-S2). |
| **Total** | **100** | **76** | |

No criterion includes the checks the owner removed from scope, so no weight was moved.

## 3. Areas inspected

Stream key storage, encoder launch, TLS and logging; browser widgets; Wire's local bridge, token, settings, agent handoff and network clients; Import's protocol, cookies, discovery, downloads, database, background queue and reports; Voice setup, engine launch and transcription; Capture storage; Edit transcription; Info.plist, entitlements, build scripts, CI, bundled privacy text, README and Guide.

## 4. Evidence collected

- Ran the engine's real support-report function on made-up text. The saved file kept `https://media.example.invalid/private/album-7f3a/video.mp4` and `access_token=demo-value-only`. Its mode was 0644 under the test's default settings. The `psutil` import, unused by this function, was stubbed if absent.
- Ran the real redaction function. Quoted JSON and dictionary credentials were also unchanged. URL queries and plain `Authorization:` lines were removed correctly.
- Ran the real cookie conversion with a made-up HttpOnly cookie. The result had no HttpOnly flag.
- Traced the stream key from Keychain to the outgoing connection. The encoder receives placeholders and connects through a loopback connection whose owning process is checked.
- Read the release test. It checks the entitlement source file, not a signed app.
- Inspected the finished 0.1.0 build 24 without launching it. Strict signature verification passed, it uses a Developer ID certificate, and its notarization ticket validates. All 146 native files I found have the hardened runtime. The app has only the microphone and camera entitlements. The Import engine, Node and the headless browser also allow JIT and unsigned executable memory.
- Inspected the test app made by the committed build script. It is ad hoc signed with no hardened runtime and no entitlements, which confirms SEC-S3.
- Read the shared baseline summary: every Studio result line shows zero failures, with one test skipped. I did not run Studio's Swift tests myself.
- I did not view the rendered images, so I claim no visual check.

## 5. Confirmed deficiencies

| ID | Severity | Category | Defect |
| --- | --- | --- | --- |
| SEC-S1 | P2 | Privacy disclosure | The app states a false network boundary, and its privacy document covers only Wire |
| SEC-S2 | P2 | Diagnostic privacy | Support reports can contain full addresses and credentials |
| SEC-S3 | P2 | Production configuration | The committed build omits hardened runtime and entitlements |
| SEC-S4 | P3 | Credential handling | Import drops the HttpOnly flag from cookies |
| SEC-S5 | P3 | Security process | There is no security policy or private reporting route |
| SEC-S6 | P3 | Retention | Removed Import history cannot be permanently erased |
| SEC-S7 | P3 | Supply chain | Voice packages and the packaging tool are not hash-checked |
| SEC-S8 | P3 | Documentation | Two links in the bundled privacy document point to missing files |

### SEC-S1. False and incomplete privacy statement

- **Files:** `Sources/VideoShadowsUI/SettingsView.swift:322-323`; `Sources/WireShadows/MarketsClient.swift:24`; `HNClient.swift:19-20`; `WeatherClient.swift:19,41`; `Engine/videoshadows/discovery.py:179-207`; `scripts/build.sh:28`.
- **Evidence:** Import says "Shadow Studio contacts only the sites you inspect, plus thumbnail hosts for previews." Wire contacts Yahoo Finance, Hacker News, Open-Meteo and other services, with refresh on by default after setup. An inspected page also loads its own third-party content in a headless browser.
- **Reproduction:** read Import, Settings, Privacy; then start Wire with its default refresh choice.
- **Expected:** accurate statements for the whole app and each room.
- **Actual:** the sentence names the whole product and is wrong. The bundled `PRIVACY.md` is a copy of Wire's policy, with nothing about Stream, Voice setup, Import cookies or recordings.
- **Impact:** customers make privacy choices on incorrect information.
- **Root cause:** text from a separate app was carried into the merged one.
- **Smallest complete correction:** limit the sentence to Import and mention embedded page content. Ship one Studio privacy document covering all six rooms.
- **Regression test:** require a section per room and reject the old sentence.

### SEC-S2. Support reports do not match their promise

- **Files:** `Sources/VideoShadowsUI/SettingsView.swift:375`; `AppModel.swift:871-874`; `Engine/videoshadows/runtime.py:104-125`; `Engine/videoshadows/bridge.py:949-959`.
- **Evidence:** executed, as described in section 4. The log includes inspected addresses.
- **Expected:** "Reports never include cookies, passwords or full web addresses."
- **Actual:** an address without a query is kept whole. Names such as `access_token` and quoted credential fields escape the pattern. The app then says addresses were removed.
- **Impact:** a customer may attach private links or credentials to a public issue. The credential case needs such text to reach the log, which I did not observe in normal use.
- **Root cause:** a display filter is presented as complete removal, and there is no preview.
- **Correction:** reduce addresses to the host in reports, handle prefixed and quoted credential names, create the file as private, and show the exact report before saving.
- **Regression test:** export the examples above and require that none survives.

### SEC-S3. The release security configuration is not reproducible

- **Files:** `scripts/build.sh:33-34`; `Resources/Shadowstudio.entitlements`; `Tests/ClipShadowsTests/ReleaseTests.swift:28-31`.
- **Evidence:** the only signing command in the scripts is ad hoc. It does not enable the hardened runtime or apply the entitlements. Project records say signed build 23 lacked microphone and camera entitlements, which build 24 added.
- **Expected:** a committed release path that signs nested code, applies the reviewed entitlements and checks the result.
- **Actual:** release signing happens elsewhere. The test checks only the source file. The README does say ad hoc signing is for local development.
- **Impact:** a release can again differ from the reviewed configuration without a failed check.
- **Correction:** commit the release signing step that produced build 24, and add an automatic check of the finished bundle's runtime flag, entitlements and nested signatures. It needs no credentials in the repository.
- **Regression test:** run the check on a correct bundle and on one without entitlements.

### SEC-S4. HttpOnly is lost

- **File:** `Engine/videoshadows/runtime.py:366-381`; used by `discovery.py` and `downloader.py`.
- **Evidence:** executed. Domain, path and Secure are kept, so cookies do not go to unrelated sites.
- **Impact:** scripts on a site can read its session cookie during inspection, although the site prohibited that.
- **Correction:** copy the HttpOnly flag. **Test:** convert cookies with and without it.

### SEC-S5. No private way to report a vulnerability

- **Files:** repository root; `Sources/StudioKit/StudioSupport.swift:11`.
- **Evidence:** there is no SECURITY.md, and the app's support constant points to public issues.
- **Impact:** a reporter may have to disclose a problem publicly.
- **Correction:** add supported versions, private advisory instructions and response expectations. **Test:** check the file and Help link.

### SEC-S6. Import history cannot be erased

- **Files:** `Engine/videoshadows/storage.py:409-416`; `Sources/VideoShadowsUI/ContentView.swift:81-88`.
- **Trace:** Remove marks a row as removed and keeps its address and title. The dialog honestly says this can be undone. The only job-row delete in the engine belongs to recovery, and the app offers no permanent erase.
- **Impact:** viewing and download history remains in the library and its backups.
- **Correction:** add a confirmed "Erase Removed Items" action that also removes transcripts. **Test:** erase and search the database for a marker address.

### SEC-S7. Dependency checks are uneven

- **Files:** `Resources/runtime/setup.sh:84`; `Resources/runtime/requirements.txt`; `README.md` build steps.
- **Trace:** Engine packages require hashes. Voice packages have exact versions without hashes, and `pyinstaller` is installed with no fixed version. Voice models use fixed revisions.
- **Correction:** use hash-locked files for both. **Test:** setup must fail when a hash is missing or wrong.

### SEC-S8. Broken privacy links

- **Files:** `Resources/WirePrivacy.md:34`; `scripts/build.sh:27-28`.
- **Trace:** the document links to `docs/APPLICATION_RECOVERY.md` and `docs/HISTORY_RETENTION.md`. The build copies those files beside it, with no `docs` folder.
- **Correction:** use sibling links. **Test:** resolve every relative link in the finished bundle.

## 6. Concerns needing verification

1. **Top concern:** direct downloads send the full containing-page address as the referrer, which can reveal a private query to another host. I read this in source and did not capture a request.
2. Public pages can list media links to local-network addresses. Import does not filter them, but the user must queue the item. Decide whether to warn.
3. The engine's unsigned executable memory entitlement may be wider than it needs. Test each nested program with JIT alone.
4. Keychain items request device-only protection but do not select the data protection keychain, so that attribute may not apply.

## 7. Preferences and P4 enhancements

- Hide all of Wire's bridge token by default. It currently shows the last six characters.
- Delete clipboard-only screenshots when the preview closes. Settings already discloses the temporary files.
- Pass agent prompts through standard input where supported. The current command-line exposure is disclosed.
- Pin CI actions to commit hashes.

## 8. Required tests

The regression tests above, a finished-bundle security check and a scan of real exported reports using marker data.

## 9. Unverified areas

- Build 24's running behavior and rendered privacy screens. I inspected its files only.
- Current vulnerability status of third-party packages. I made no network checks.
- Out of scope: real microphones and cameras, live broadcasts, paid providers and agent accounts, a clean second Mac, older Macs, physical drive removal, power loss, spoken VoiceOver review and first-time human users.

## 10. Initial release recommendation

**Reject for now.** The core data handling is sound. Correct the false statements, make reports match their promise and make the release configuration verifiable. Then rescore with the same criteria.

## Round 2

Merged branch at 41acb81, same criteria and weights. I wrote none of the fixes.

**Score: 92/100 (Round 1: 76). Recommendation: conditional. Fix SS-023 before release. The x264, x265 and FFmpeg license decision still blocks giving the app to anyone else.**

| Criterion | Weight | Round 1 | Round 2 | Why |
| --- | ---: | ---: | ---: | --- |
| Access control and user consent | 20 | 18 | 20 | Round 1 named no defect for these two points, only a preference about the bridge token, so the deduction cannot stand. A concern that the app touches Contacts was checked: more than 100 logged launches show no such request. |
| Credential storage and handling | 15 | 14 | 15 | HttpOnly is kept (SS-037). Tests pass for browser cookies and cookie files. |
| Local service authentication and network boundaries | 15 | 14 | 14 | Media hosts now get only the site's origin (SS-038). A public page can still list media on the local network without a warning. |
| Platform hardening and supply chain | 15 | 10 | 13 | Signing, entitlements, notices and file checks are committed and tested. The engine and its build tools require hashes. |
| Privacy disclosures and security documentation | 15 | 8 | 14 | All six rooms are covered, the links resolve and there is a private reporting route. One statement is still untrue (SS-022). |
| Retention, deletion and data at rest | 10 | 7 | 9 | Removed Import items can be erased, and the tests pass. |
| Diagnostic and logging privacy | 10 | 5 | 7 | The app-wide report hides private text. Import's report still leaks some addresses (SS-023). |
| **Total** | **100** | **76** | **92** | |

### Remaining deductions

| Points | Reason | What closes it |
| ---: | --- | --- |
| 3 | SS-023: an apostrophe in an address leaves the rest of the path and the query in Import's report | Continue through apostrophes and add that test |
| 1 | SS-022: the privacy document omits watched sources and the background queue, which can run while the app is closed | One phrase in the Import row and a test |
| 1 | SS-041: Voice packages install without hash checks | A hash-locked requirements file |
| 1 | CTO-S8: a stale engine can be packaged. SEC2-S1: two libraries lack license texts and a release check allows it | Compare the engine with its source, add both texts and fail a release without them |
| 1 | Local-network media links from public pages are queued without a warning | Warn, or refuse them for public pages |
| 1 | CX2-S2: the removal guide omits some private leftovers | Complete the list |

### New defect

**SEC2-S1 (P3).** SVT-AV1 and CTranslate2 ship without their license texts. The bundle check reports this as a note and passes. By reading, it does the same for a release.

### What I ran

Selected Swift tests, all 29 script tests, and the engine's network, report, erase and storage tests: all passed. I ran the bundle check on the packaged test app and compiled the report filter alone with my own inputs. I also searched the macOS log for Contacts requests.

### Not verified

Whether GitHub private reporting is switched on, a signed release from the new script, and the save panel. I viewed no images, so I claim no visual check.

### To reach 95

Fixing SS-023 fully reaches 95. Fixing SS-022 as well gives 96.

## Round 3

Product at e4dfff0, same criteria and weights. I wrote none of the fixes.

**Score: 97/100 (Round 1: 76, Round 2: 92). Recommendation: engineering is ready for release from a security and privacy view. Two owner actions remain: the x264, x265 and FFmpeg license decision, which still blocks giving the app to anyone else, and private vulnerability reporting, which is switched off.**

| Criterion | Weight | Round 1 | Round 2 | Round 3 | Why |
| --- | ---: | ---: | ---: | ---: | --- |
| Access control and user consent | 20 | 18 | 20 | 20 | No change found. |
| Credential storage and handling | 15 | 14 | 15 | 15 | Cookie and setup tests pass. |
| Local service authentication and network boundaries | 15 | 14 | 14 | 15 | A public page can no longer add media on the local network (R2-1). I tried eight disguised forms in the real browser. |
| Platform hardening and supply chain | 15 | 10 | 13 | 14 | Voice packages need matching hashes (SS-041), every component has its license text (SEC2-S1), and the builder's folders are gone from the engine (SS-084). |
| Privacy disclosures and security documentation | 15 | 8 | 14 | 14 | The privacy document is now correct (SS-022). The private reporting route does not work today (SS-039). |
| Retention, deletion and data at rest | 10 | 7 | 9 | 10 | The removal steps name the private leftovers (SS-081). |
| Diagnostic and logging privacy | 10 | 5 | 7 | 9 | Import's report held up against 205,095 hostile lines, apart from forms I don't expect in practice. One typed form still leaves a path (SS-023). |
| **Total** | **100** | **76** | **92** | **97** | |

### Remaining deductions

| Points | Reason | What closes it |
| ---: | --- | --- |
| 1 | SS-023, P3: an address typed with a name or password but without `https://` leaves its site and path in Import's report. The name, password and query are removed. | Keep `https://` in the refusal message and add the test |
| 1 | SS-039, P3, reopened: private vulnerability reporting is off. `SECURITY.md` still gives a safe fallback, but its first instruction and the Help item lead to a page that cannot take a report. | The owner turns the setting on, or Help opens `SECURITY.md` |
| 1 | The separate release tool does not run the new bundle check after signing, and can still fall back to another project's Python environment. | The changes already listed by the build engineer, then one rehearsal |

The license decision costs no points here, because it is an open owner decision and not an engineering failure. It still blocks distribution.

### New defect

**SEC3-S1 (P3).** In Import, one link that contains a name and password stops the reading of the whole page, so later media is not found. Reproduced in the real browser. It is a reliability fault, so it does not change this score.

### What I ran

Selected Swift tests, 33 bundle, document and engine-reuse tests, and 39 engine tests: all passed. I also ran my own redaction attack, a hostile page, the real package installer offline with altered hashes, the bundle check on the packaged app and on damaged copies, and an independent search of the app for the builder's folders. The macOS log since 14:30 shows no Contacts request from the app.

### Not verified

A signed release from the new script, a release bundle without debug information, what GitHub shows a customer on the disabled page, and a full Voice setup. I viewed no images, so I claim no visual check.

## Round 4

Product at 0ac90d2, same criteria and weights. I wrote none of the corrections.

**Score: 99/100 (Round 1: 76, Round 2: 92, Round 3: 97). With the owner's step for security reports settled: 100. Recommendation: ready from a security and privacy view. The x264, x265 and FFmpeg license decision still blocks giving the app to anyone else.**

| Criterion | Weight | Round 1 | Round 2 | Round 3 | Round 4 | Why |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| Access control and user consent | 20 | 18 | 20 | 20 | 20 | Only the shipped app manages the background queue, posts notices as itself and installs agent skills. |
| Credential storage and handling | 15 | 14 | 15 | 15 | 15 | The shipped app keeps its three Keychain names. Every other copy has its own. |
| Local service authentication and network boundaries | 15 | 14 | 14 | 15 | 15 | My hostile page is still refused in the real browser. |
| Platform hardening and supply chain | 15 | 10 | 13 | 14 | 15 | The release tool now runs the bundle check after signing, after Apple's ticket and on the unzipped app. It no longer falls back to another project's environment. One rehearsal passed. |
| Privacy disclosures and security documentation | 15 | 8 | 14 | 14 | 14 | The security page now gives a route that works (SS-039). It is not published yet. |
| Retention, deletion and data at rest | 10 | 7 | 9 | 10 | 10 | An unfinished erase can now be finished later. I read this change and did not test it. |
| Diagnostic and logging privacy | 10 | 5 | 7 | 9 | 10 | The typed address that leaked in Round 3 is now cut to its site (SS-023, SS-088). |
| **Total** | **100** | **76** | **92** | **97** | **99** | |

### Remaining deductions

| Points | Reason | What closes it |
| ---: | --- | --- |
| 1 | Help opens the security page on the `main` branch, and `main` does not have that page yet. The correction itself is complete. | The owner merges this branch before the app is given out. Turning on private reporting is optional, because the page is correct either way. |

The license decision costs no points here.

### Results

| ID | Result | Evidence |
| --- | --- | --- |
| SS-023, SS-088 | VERIFIED | One fault, reported twice. 205,095 earlier and 77,280 new hostile lines, and 10,780 typed addresses. None of the typed addresses reached the report through the app's own path. |
| SS-089 | VERIFIED | Real browser, nine bad links before a good one. The good one was found, and no password was shown. |
| SS-039 | VERIFIED | Page and test read, test run. See the deduction above. |
| SS-085 | VERIFIED | Rule, helper and scripts read. Tests passed, and the owner's settings were unchanged. |
| SS-100 | VERIFIED | Folder tests passed. I searched the whole source for other folder, settings and Keychain names. |
| SS-101 | VERIFIED | Keychain name tests passed. |
| SS-103 | VERIFIED | I built the check with a made-up identifier. It stopped in three cases of mine. |
| SS-110 | VERIFIED | The fault was real: the old code stopped the job and deleted its file. The new code refuses. `launchctl` was a stub. |

### New defects

None. Two notes, both P4 and without points. Import's report can still keep an address in contrived shapes, such as a digit joined to `rtmp://`. A report filled with one contrived line takes 19 seconds to prepare, while 500 ordinary lines take 0.01 seconds.

### What I did not check

- A real Developer ID signature and Apple's ticket from the new release path. The rehearsal used an ad hoc signature, which leaves the hardened runtime off. The release tool must pass its own check at that point.
- GitHub's result for this commit, and whether private reporting is now on.
- The app on screen. I viewed no pictures, so I claim no visual check.
- The full-size erase, pause and damaged-library changes, beyond reading their effect on privacy.

### Recommendation

Release from a security and privacy view once the license decision is made and this branch is on `main`. Confirm that the bundle check passes on the first app with the real signature.

## After Round 4

I checked the engine at 9bb0544 and the GitHub workflow at c33d50c, with the same criteria and weights. I wrote none of the corrections.

**Score: 99/100, unchanged. Recommendation: ready from a security and privacy view. The x264, x265 and FFmpeg license decision still blocks giving the app to anyone else.**

| ID | Result | Evidence |
| --- | --- | --- |
| SS-116, redaction (PERF-S6) | VERIFIED | 970,000 hostile texts, compared with 0ac90d2. Nothing new is visible in any text under 300 characters. In longer ones the new version hides far more. 74 showed a password that the old version had removed by accident with a long address before it. |
| SS-116, speed | REOPENED, P3 | SEC5-S1 below. |
| SS-119 | VERIFIED | Of 25 hostile file names, 22 were saved, all inside their own folder. My test server refused the other three. |
| New GitHub action | Acceptable | Pinned by commit, a token that can only read, and no secrets. |

### Remaining deduction

| Points | Reason | What closes it |
| ---: | --- | --- |
| 1 | Help opens the security page on the `main` branch. When I last checked, in Round 4, that page was not there yet. | The owner merges this branch before the app is given out. |

### New defects

- **SEC5-S1 (P3).** A page title of 256,000 characters, made of repeated quoted addresses without spaces, makes a look take 3 seconds for one link and 33 seconds for 12. Before SS-116 the same time was spent at every reading of the list, so this is better but not finished. It is a speed fault and costs no points in my criteria. Remembering the position of the next space removed it in my trial.
- **SEC5-S2 (P4, older than SS-116).** The support report still shows a name and password when the colon after `https` is written as `\u003a`, or when the address starts with `//`. I know of no Import message that does this.

### Advice for the workflow, all P4

- Give `setup-uv` a fixed `uv` version. The commit pin covers the action and not the program it downloads.
- Add `persist-credentials: false` to both checkouts. The token needs no fewer rights.
- The owner should confirm that GitHub hosts the `xcode-27` runner. On a private Mac, pull requests from strangers would run code there.

### Not checked

The app on screen, the workflow on GitHub, whether the pinned commit matches its version label, and Stop during a slow look.

## Final review: `9c7859a..da980fc`, and a46d52a

**Score: 99/100, unchanged. Ready from a security and privacy view.** It is 100 once the security page is on `main`. No product test suite was run by me on these commits.

- Both corrected promises are now true: Studio "removes the private details it recognizes", and Import's text says the same of cookies, passwords and addresses. The Guide's known issues state the remaining gaps plainly, including a sign-in name and password in an unusual address.
- P4: after saving, Import says "Addresses are shortened to the site name", which is a little stronger than the Guide. The same message tells the person to read the report first.

**SS-CI1, P3, regression in da980fc, only in the GitHub workflow.** The exit trap can fail a run whose tests passed. If the step still runs 35 minutes after the tests start, the watcher has ended, `pkill` finds nothing, and under `bash -e` the step exits 1. Reproduced with the same lines and a short wait, in bash 3.2 and 5.3. It can never hide a failed test. A run that finishes sooner is not affected.
- Correction, tested: `trap '{ pkill -P $watcher || true; kill $watcher || true; } 2>/dev/null' EXIT`
- The rest of the workflow change adds no permission and no secret. The samples go to the run's log.
- **a46d52a: right.** I read it. I had tested the same logic in bash 3.2 and 5.3. It was not run on GitHub.

The license decision for x264, x265 and FFmpeg still blocks giving the app to anyone else.
