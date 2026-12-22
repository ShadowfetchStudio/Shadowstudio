# Privacy in Shadow Studio

Shadow Studio has no account, subscription, advertising, telemetry or analytics. It does not sync your work to a Shadow Studio server. Files stay on this Mac unless you send them somewhere. Your Mac’s own backup, sync and sharing settings still apply.

Some rooms contact other services to do their job. Those services see your network address and ordinary request details, and their own privacy rules apply.

| Room | What it contacts | When |
| --- | --- | --- |
| Capture | Nothing | |
| Import | Sites you inspect, other sites those pages load content from, media and thumbnail hosts, and Hugging Face if you allow a speech model download | When you inspect, download or transcribe. The optional background queue also checks your watched sources and starts waiting and scheduled downloads, even while Shadow Studio is closed. While the queue is paused it still checks them but downloads nothing |
| Wire | News publishers, Hacker News, Polymarket, Yahoo Finance and Open-Meteo, plus feeds you add | On refresh, which can run by itself every 15 minutes |
| Voice | PyPI, Hugging Face and the Python download used by uv | Only when you run the setup command |
| Edit | Nothing | |
| Stream | The streaming services you set up and any web page you add to a scene | When you test or go live, and while a web page is in a scene |

Help and release links open GitHub in your browser.

## Capture

Captures are saved in `Pictures/Shadowstudio/Captures` unless you choose another folder. macOS controls access to the screen, microphone and system audio.

## Import

- Inspecting a page loads it. The page can load content from other sites, such as video players and advertisements.
- A download can tell the media host which page linked to the file.
- The background queue is off until you turn on **Keep downloading when Shadow Studio is closed** in **Import → Settings → Background Queue**. macOS then starts it about once a minute while you are logged in. It checks each watched source at the interval you chose and starts downloads that are due.
- Cookies are used only if you choose a browser or a cookie file. They are sent to matching sites and are not saved in the library. Protect the cookie file. Anyone who has it may be able to use your account.
- Transcription runs on this Mac. A speech model downloads only if you turn on **Download the model if needed**.
- The library and history are in `~/Library/Application Support/Shadowstudio/Imports`. The history includes the addresses you downloaded from.

## Voice

Recording, transcription and speech generation run on this Mac. Recordings, takes, scripts and transcripts are in `~/Library/Application Support/Shadowstudio/Voice`. Get permission before you copy someone’s voice.

## Edit

Projects and copied media are in `~/Library/Application Support/Shadowstudio/Edit`. Automatic captions use Apple’s speech recognition on this Mac.

## Stream

- Going live sends your picture and sound to every destination that is turned on. Check the preview and mixer first.
- Stream keys and web page addresses are kept in the macOS Keychain. Other settings, such as scene layouts and some server addresses, are in Studio’s preferences.
- Web pages in a scene use a private session that is not kept after you quit.
- Recordings are in `Movies/Shadowstudio/Recordings` unless you choose another folder.

## Wire

Reading stored excerpts, searching, editing and marking a story do not need a network connection.

| Action | Information exchanged |
| --- | --- |
| Refresh news | Enabled publishers and providers receive ordinary requests, the client network address and request metadata. Feed requests can use cached ETags and modification dates. Weather uses the configured city and forecast coordinates. Markets uses the configured symbols. |
| Preview or check a source | The selected source is contacted, even if it is paused. Public custom feeds must use HTTPS. Their client refuses redirects, environment proxies and non-public socket destinations. |
| Open Original | Your default browser opens the selected URL under its own privacy settings. Wire does not mirror full publisher pages or load remote article images into its reader. |
| Copy, share or export | An explicit action writes to the system clipboard, a sharing destination you select, or local files. Destination applications and system clipboard sharing can move the data elsewhere. |
| Optional World Monitor | The configured server receives the edition, language and any key you supplied. Testing contacts the server without ingesting stories. |
| Optional agent discovery | Hermes may receive a model-list request with its configured credential. OpenClaw checks the gateway port. Reply tests send a fixed test prompt and can consume paid resources. |
| Review and send to an agent | You see the exact source-based prompt before sending it to the selected CLI or API. CLI arguments may be visible to other local processes. Agents and their providers can log prompts, use remote services or have tool access. |
| Optional local HTTP bridge | The app accepts IPv4 loopback connections on the chosen port. Health reports liveness without credentials. The token grants broad read/write access, including private editorial data and fetch requests. |

On a fresh Wire setup, automatic refresh is visible and on by default every 15 minutes while running. You can turn it off before starting. Closing the window can leave the app running. Quit to stop the in-app schedule. The bridge, World Monitor and agent discovery start off. They remain off after backup import. No agent receives an automatic story handoff.

### Local records

- `stories.sqlite` stores source evidence, links and excerpts, revisions, search indexes, editorial state, bookmarks, read and follow state, group repairs, saved queries and alerts, storage settings and consumer positions. Reading a story does not approve a draft, acknowledge an event or mark an alert seen.
- `seen.sqlite` stores recent identities, short feed documents, URLs, validators and quote caches. The 30-day cleanup of the seen ledger does not expire the durable story journal. `source-health.sqlite` stores bounded check results and retry state.
- `Exports` contains `latest.json` and up to 50 recognized timestamped Wire snapshot exports after successful cleanup. Other historical files and manual research packages can remain. Imported export roots can appear under `Imported Exports`.
- Mac preferences include enabled desks, refresh options, custom public feed addresses and optional service configuration. Use only public, credential-free feed URLs. Never put tokens in paths, queries, labels, notes or source names.
- A new library gets a random local identifier to match its preferences and Keychain accounts. It is never sent to news sources or included in agent prompts. A backup import receives a new identifier.
- Local notifications are off by default. If enabled in Settings → Alerts, Notification Center can show counts of new matches and followed story updates, including on the lock screen. Shadow Studio never registers for remote push notifications. It stores a local journal position so routine refreshes do not keep announcing the same matches.
- Headlines in the menu bar are optional. When enabled, the menu can display up to five titles from Today even with the window closed. It does not display your search terms, saved list, notes or drafts.
- OPML exports contain your custom source names, addresses and desk assignments. A reading digest can reveal your interests through selected headlines, links and optional excerpts. Review these files before sharing.
- Optional provider secrets use the macOS Keychain. The separate `bridge.token` is a private file in the library folder. Treat the token as a password. Rotation requires clients to reload it. Agent descriptors are installed only when requested.
- Importing an OPML list is local. New subscriptions start paused. OPML export includes all custom names and URLs, even those you paused. Keep the exported file private.
- The reader keeps ordinary search input in memory. Saving a search persists its filters. Marking on selection is optional. Clear read marks in **Settings → Privacy & Storage**. This preserves bookmarks, follows, evidence, alerts and agent checkpoints.

The library is in `~/Library/Application Support/Shadowstudio/Wire`. The app does not encrypt these SQLite files or exported archives. Backups can contain private notes, feed URLs, configuration, lease records and exported files. A full application backup also includes the preferences of every room. Keep backups in protected storage. Rejected or interrupted restores may leave private staging folders. Read the [recovery guide](APPLICATION_RECOVERY.md) before changing any library. The [retention process](HISTORY_RETENTION.md) is manual, previewed and backup-gated.
