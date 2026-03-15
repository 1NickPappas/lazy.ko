# Changelog

All notable changes to lazy.ko will be documented here.
Format follows [Keep a Changelog](https://keepachangelog.com).
Versions follow [Semantic Versioning](https://semver.org).

---

## [Unreleased]

---

## [0.1.0] — Prometheus

![Prometheus](assets/images/prometheus.png)

> Prometheus shaped humanity from clay and stole fire from the gods.
> This release forges the essential tools from nothing.

### [0.1.1] — The Clay
> Prometheus shaped the first humans from river clay — the plugin skeleton, raw material given form.

- [x] Plugin boots and appears in KOReader menu
- [x] About screen showing current version
- [x] Basic file structure established
      (`_meta.lua`, `main.lua`, `version.lua`)
- [x] Settings persistence via `LuaSettings`
      at standard KOReader config path

> **Verify:** Open KOReader (emulator or Kindle). Tap the hamburger
> menu — "lazy.ko" appears as a menu entry. Tap it — an About screen
> shows the version string (e.g. "0.1.1"). On the file system, confirm
> `lazyko.koplugin/` exists in `plugins/` and a settings file was
> written to the KOReader config directory.

### [0.1.2] — The Blueprint
> Before stealing fire, he needed a plan — the spec format that declares what to build.

- [x] Define `lazyko.lua` user config file format —
      declarative plugin specifications in Lua
- [x] Plugin identified by `"owner/repo"` string
      (GitHub-centric, like lazy.nvim)
- [x] Spec supports fields: `repo`, `branch`, `tag`,
      `commit`, `pin`, `lazy`, `enabled`, `priority`,
      `event`, `cond`, `init`, `config`, `dependencies`
- [x] Spec parser with validation and clear error messages
- [ ] Example `lazyko.lua` included in docs

> **Verify:** Create a `lazyko.lua` in the KOReader config directory
> with a few sample specs (e.g. `{ "koreader/contrib" }`). Open
> lazy.ko — the parsed spec list is visible in the menu or logs with
> no errors. Edit the file to include an invalid spec (missing repo
> string, unknown field) — a clear error message names the bad entry
> and what's wrong. Remove the bad entry — error clears on next open.

### [0.1.3] — The Ascent
> He climbed to Olympus under cover of night — the network client, reaching GitHub across the wire.

- [x] HTTP/HTTPS client layer using LuaSocket + LuaSec
- [x] GitHub API integration: fetch repo metadata,
      list tags/branches, resolve HEAD SHA
- [x] GitHub ZIP archive downloads
      (`/archive/{ref}.zip`) — no git binary needed
- [x] Rate limiting and retry logic
- [x] Optional GitHub token auth for higher rate limits
- [x] Connection error handling with user-friendly messages

> **Verify:** Connect to WiFi. Open lazy.ko and trigger a connection
> test (e.g. "Check connection" in menu). Confirm it returns repo
> metadata from a known GitHub repo (name, default branch, latest
> SHA). Disconnect WiFi — trigger the same action — a user-friendly
> "No network connection" message appears (not a stack trace). If a
> GitHub token is configured in settings, verify higher rate limits
> are reported.

### [0.1.4] — The Flame
> He seized the fire in a fennel stalk — the install pipeline, carrying plugins down to the device.

- [x] Download plugin ZIP from GitHub archive URL
- [x] Extract ZIP to `plugins/` directory
- [x] Validate extracted plugin has `_meta.lua`
- [x] Rename extracted directory to `.koplugin` convention
- [x] Clean up temporary ZIP files after extraction
- [ ] Progress feedback during download and extraction
- [x] Install confirmation dialog showing plugin name,
      repo, and version
- [x] Install result screen (success/failure with details)

> **Verify:** Add a real plugin spec to `lazyko.lua` (use a small
> plugin like a community `.koplugin` on GitHub). Trigger install
> from the lazy.ko menu. A confirmation dialog appears with the
> plugin name, repo, and version — tap OK. A progress indicator
> is visible during download. After completion, a result screen
> shows success. On the file system, a new `.koplugin/` directory
> exists in `plugins/` containing a valid `_meta.lua`. No `.zip`
> files remain in any temp directory. Restart KOReader — the
> installed plugin loads and appears in the menu.

### [0.1.5] — The Hearth
> Fire must be kept alive to be rekindled — the lockfile preserves the exact state of every install.

- [x] Write `lazyko-lock.json` after every install/update:
      plugin name, source repo, installed SHA,
      install timestamp, spec hash
- [x] Parse existing lockfile on startup
- [x] "Restore" action: re-download each plugin
      to its locked SHA from GitHub
- [x] UI confirmation before restore ("This will revert
      X plugins to their last known state. Continue?")
- [x] Restore result screen showing what was reverted
      and what failed
- [x] Lockfile path and last-written timestamp
      visible in About screen

> **Verify:** After installing a plugin via 0.1.4, check
> `lazyko-lock.json` in the config directory — it contains the
> plugin's name, repo URL, exact SHA, and a recent timestamp.
> Manually delete the installed `.koplugin/` directory. Open lazy.ko
> and tap "Restore" — confirmation dialog shows "1 plugin to
> restore." Confirm — the plugin is re-downloaded at the locked SHA.
> The `.koplugin/` directory is back. Check the About screen — it
> shows the lockfile path and last-written timestamp.

### [0.1.6] — The Forge
> With fire and hearth, he taught humanity to shape the world — sync reconciles spec against reality.

- [x] On startup or manual trigger, reconcile `lazyko.lua`
      against installed state:
      **clean** (remove plugins no longer in spec) →
      **install** (add plugins in spec but not on disk) →
      **update** (pull latest for outdated non-pinned plugins)
- [x] Auto-install missing plugins from spec on startup
      (configurable — `install_missing = true` by default)
- [x] Detect plugins removed from spec — prompt to clean
      (delete directory, remove from lockfile)
- [x] "Check for updates" comparing installed SHAs
      against GitHub HEAD for non-pinned plugins
- [x] "X updates available" count shown as subtitle
      in the lazy.ko menu entry
- [x] Bulk sync and per-plugin update actions
- [x] Clear status distinction in UI:
      up to date / update available / pinned /
      not installed / removed from spec / unknown
- [ ] Progress feedback for multi-plugin operations

> **Verify:** Start with an empty `lazyko.lua` and no plugins
> installed. Add two plugin specs — open lazy.ko or restart
> KOReader — both are auto-installed. Remove one spec entry from
> `lazyko.lua` — open lazy.ko — a prompt offers to clean the
> orphaned plugin. Confirm — its directory and lockfile entry are
> gone. Push a new commit to the remaining plugin's repo (or use a
> test repo you control). Tap "Check for updates" — the subtitle
> shows "1 update available." Tap sync — the plugin updates to the
> new SHA. Lockfile reflects the new SHA and timestamp.

### [0.1.7] — The Gift
> He gave fire to all of humanity, not just those who asked — scanning and adopting existing plugins.

- [x] On first run, scan `plugins/` and detect
      installed `.koplugin` directories not managed
      by lazy.ko
- [x] Match known plugins to GitHub repos
      (by `_meta.lua` fields or directory name conventions)
- [x] Adopt manually-installed or AppStore plugins
      into lazy.ko management
- [x] Adopted plugins added to lockfile with
      current state recorded
- [x] UI showing discovered plugins with
      adopt/ignore options

> **Verify:** Manually copy a `.koplugin/` into `plugins/` (or have
> one pre-installed via the AppStore) without adding it to
> `lazyko.lua`. Open lazy.ko — a "Discovered plugins" list shows the
> unmanaged plugin with its name and directory. Tap "Adopt" — the
> plugin appears in the lockfile with its current state. Tap "Ignore"
> on another — it is not added and won't be shown again. Restart
> KOReader — adopted plugins are tracked; ignored ones are still
> skipped.

---

## [0.2.0] — Aegis

![Aegis](assets/images/aegis.png)

> The divine shield of Zeus and Athena — impenetrable, unyielding.
> This release protects everything Prometheus built.

### [0.2.1] — The Bronze
> Cast from divine bronze before the shield takes shape — pre-update snapshots, the raw backup.

- [ ] Before any install or update operation begins,
      automatically write a backup snapshot:
      `lazyko-lock.backup.json`
- [ ] "Restore from backup" action in menu — uses
      the backup snapshot, not the current lockfile
- [ ] Snapshot timestamp shown in menu so user knows
      when the backup is from

> **Verify:** Note the current lockfile contents. Trigger an update
> or install. Check that `lazyko-lock.backup.json` exists and
> contains the *previous* lockfile state (pre-operation). Tap
> "Restore from backup" in the menu — confirmation dialog shows
> the backup timestamp. Confirm — plugins revert to their
> pre-operation state. The backup file's timestamp is visible in
> the menu entry.

### [0.2.2] — The Rivets
> Hammered tight so nothing slips — version pinning locks plugins to an exact SHA, tag, or branch.

- [ ] Respect `pin = true` in plugin spec
- [ ] Support pinning to: SHA, branch, tag,
      or semver range
- [ ] Pinned plugins skipped during sync/update operations
- [ ] Pinned plugins visually marked in plugin list
- [ ] Manual "force update" action for pinned plugins

> **Verify:** Set `pin = true` on a plugin in `lazyko.lua`. Run
> sync — that plugin is skipped (no network request made), and the
> plugin list shows a pin icon next to it. Push a new commit to
> the plugin's repo — run "Check for updates" — the pinned plugin
> is NOT listed as having an update. Use "Force update" on the
> pinned plugin — it updates despite the pin. Test `pin = "v1.0.0"`
> (tag) and `pin = "abc1234"` (SHA) — plugin stays at that exact
> ref across syncs.

### [0.2.3] — The Edge
> The sharp rim that cuts clean — uninstall removes everything without leaving traces.

- [ ] Full plugin removal: delete `.koplugin` folder,
      remove from lockfile, clear cached metadata
- [ ] Block uninstall if other plugins depend on this one
      (with override option)
- [ ] Uninstall confirmation dialog showing exactly
      what will be removed

> **Verify:** Select an installed plugin and tap "Uninstall."
> Confirmation dialog shows the plugin name, directory path, and
> files to be removed. Confirm — the `.koplugin/` directory is gone,
> lockfile entry is gone, and no cached metadata remains. If another
> plugin declares this one as a dependency, the uninstall is blocked
> with a message naming the dependent plugin and an "Uninstall
> anyway" override option.

### [0.2.4] — The Tortoise
> Shields locked overhead, the testudo holds when surrounded — offline mode, when the network is gone.

- [ ] Cache plugin metadata locally for offline browsing
- [ ] Graceful UI when network is unavailable —
      show cached data with "offline" indicator
- [ ] Queue install/update operations for when
      connectivity returns
- [ ] Offline restore from lockfile using
      locally cached ZIPs (if available)

> **Verify:** With WiFi on, open lazy.ko and browse the plugin list
> (triggers metadata caching). Turn WiFi off. Open lazy.ko again —
> the plugin list still renders with cached data and an "Offline"
> badge is visible. Tap "Check for updates" — instead of an error,
> a message says "Queued — will run when online." Turn WiFi back on
> — the queued operation executes automatically (or on next menu
> open). If a ZIP was previously downloaded and cached, "Restore"
> works fully offline.

### [0.2.5] — The Mend
> After battle, the shield is repaired — error recovery, rollback, atomic installs.

- [ ] Atomic installs: write to temp directory,
      move to final location only on success
- [ ] Rollback on failure: restore previous plugin
      version if update fails mid-operation
- [ ] Disk space check before download/extract
- [ ] Corrupt ZIP detection and retry
- [ ] Clear error reporting with suggested actions

> **Verify:** Simulate a failed install by disconnecting WiFi
> mid-download (or using a test server that sends a truncated ZIP).
> Confirm: the previous plugin version is still intact in `plugins/`,
> no partial directory was left behind, and an error message appears
> with a suggested action ("Retry" or "Check connection"). Fill the
> device storage nearly full — attempt an install — a "Not enough
> disk space" warning appears *before* download starts, showing
> required vs. available space.

---

## [0.3.0] — Morpheus

![Morpheus](assets/images/morpheus.png)

> God of dreams — nothing wakes without purpose. Plugins sleep as
> stubs until an event calls them to life. The lazy loading engine.

### [0.3.1] — The Sandman
> He sprinkles sand to choose who sleeps and what wakes them — trigger declarations, conditions, priorities.

- [ ] `event` field in plugin spec accepting
      KOReader event names
      (e.g. `"DocumentOpened"`, `"NetworkConnected"`)
- [ ] `lazy = true/false` field (default: false,
      fully backwards compatible)
- [ ] `cond` function field for arbitrary load conditions
      (e.g. `cond = function() return Device:isKindle() end`);
      `cond = false` keeps the plugin installed but unloaded
- [ ] `enabled = true/false` field — `enabled = false`
      removes the plugin from the spec entirely
      (triggers clean on next sync, different from `cond`)
- [ ] `priority` number field — controls load ordering
      among eager plugins (lower = earlier)
- [ ] `init` function field — runs at startup for all
      plugins, even lazy ones (for pre-load setup
      like setting global variables)

> **Verify:** In `lazyko.lua`, configure one plugin with
> `lazy = true, event = "DocumentOpened"`. Set another with
> `enabled = false`. Set a third with `cond = false`. Restart
> KOReader. The lazy plugin is NOT loaded yet (check timing log
> or plugin list status). The `enabled = false` plugin was removed
> from the spec (sync prompts to clean it). The `cond = false`
> plugin is still installed but not loaded (no init, no events).
> Open a document — the lazy plugin loads. Set `priority = 1` on
> one eager plugin and `priority = 100` on another — confirm load
> order matches priority (lower first) in the timing log.

### [0.3.2] — The Cocoon
> Wrapped in dreamsilk, weightless until called — the stub loader, dormant until an event fires.

- [ ] On startup, register lightweight event stubs
      instead of calling `init()` for lazy plugins
- [ ] Stub listens for declared trigger event
- [ ] On first trigger: load and initialize the real plugin,
      replace stub, then run the plugin's `config` callback
- [ ] Run `init` callback at startup for all plugins
      (including lazy ones) — for pre-load setup
- [ ] Run `config` callback after plugin load
      (at startup for eager plugins, on trigger for lazy)
- [ ] Eager plugins (`lazy = false` or no trigger declared)
      load exactly as before — fully backwards compatible

> **Verify:** Configure a lazy plugin with both `init` and `config`
> callbacks that write to a log file. Restart KOReader. Check the
> log: `init` ran at startup, but `config` did NOT run yet. Trigger
> the plugin's event (e.g. open a document). Check the log again:
> `config` now ran. The plugin is fully functional — its menu items
> appear, its features work. For an eager plugin with `config`,
> confirm `config` ran during startup (visible in timing log).
> Verify no stub remains — the lazy plugin behaves identically
> to an eager-loaded one after trigger.

### [0.3.3] — The Whisper
> A voice in the dark that wakes exactly the right dreamer — the load-on-demand API.

- [ ] Public `LazyKo:require("plugin_name")` function
      any module can call to load a specific plugin
      programmatically if not yet loaded
- [ ] Used internally for dependency chain resolution
- [ ] Safe to call on already-loaded plugins (no-op)

> **Verify:** From another plugin or the Lua console, call
> `LazyKo:require("some_lazy_plugin")` before its trigger event
> fires. The plugin loads immediately — its features become
> available. Call `LazyKo:require("some_lazy_plugin")` again — no
> error, no double-initialization (no-op). Call it on an
> already-loaded eager plugin — also a no-op with no error.

### [0.3.4] — The Dream Journal
> Every dream remembered, what woke and why — the startup timing log.

- [ ] On each boot, write a JSON timing log:
      which plugins loaded eagerly, which lazily,
      what event triggered each, milliseconds per plugin
- [ ] Log stored at `data/cache/lazyko-startup.json`
- [ ] Accessible from the lazy.ko menu for manual inspection

> **Verify:** Restart KOReader with a mix of eager and lazy plugins.
> Open lazy.ko menu → "Startup timing" — a list shows each plugin
> with its load type (eager/lazy/stub), trigger event, and time in
> milliseconds. Check `data/cache/lazyko-startup.json` — valid JSON
> with matching data. Trigger a lazy plugin, restart, check the log
> again — the previously-lazy plugin may now show its trigger event
> and load time from the prior session.

---

## [0.4.0] — Athena

![Athena](assets/images/athena.png)

> Goddess of wisdom — see the full picture before acting. Extended
> metadata, dependency resolution, conflict detection, and the detail view.

### [0.4.1] — The Scroll
> Knowledge written down before it can be shared — extended metadata parsed from every plugin.

- [ ] Parse optional fields from `_meta.lua`:
      `version`, `author`, `homepage`,
      `min_koreader_version`, `license`
- [ ] Version compatibility check on install:
      block with clear message if `min_koreader_version`
      is not met

> **Verify:** Install a plugin whose `_meta.lua` includes `version`,
> `author`, and `homepage` fields. Open lazy.ko — these fields are
> visible in the plugin list or detail view. Set a plugin's
> `min_koreader_version` to a version higher than your current
> KOReader. Attempt to install — blocked with a message like
> "Requires KOReader 2025.01 or later (you have 2024.11)."

### [0.4.2] — The Web
> Athena at her loom, every thread connected — dependency declaration and auto-resolution.

- [ ] `dependencies` field in plugin spec
- [ ] On install: detect missing dependencies and
      queue them automatically
- [ ] On uninstall: warn if other installed plugins
      depend on this one
- [ ] Dependency tree visible in plugin detail screen

> **Verify:** Create a plugin spec with
> `dependencies = { "owner/dep-plugin" }`. Install the main plugin
> — lazy.ko automatically installs `dep-plugin` first (or prompts
> to). Both appear in the lockfile. Try to uninstall `dep-plugin`
> — a warning names the dependent plugin. Open the main plugin's
> detail screen — its dependency tree is shown.

### [0.4.3] — The Owl
> Her owl spots danger in the dark before it strikes — conflict detection between plugins.

- [ ] `conflicts` field in plugin spec
- [ ] Warn before installing a plugin that conflicts
      with an already-installed one
- [ ] Conflicts shown in plugin detail screen

> **Verify:** Install plugin A. Configure plugin B with
> `conflicts = { "owner/plugin-a" }`. Attempt to install plugin B
> — a warning dialog says "Conflicts with Plugin A (already
> installed). Install anyway?" The conflict is visible in both
> plugins' detail screens.

### [0.4.4] — The Mirror
> Her polished shield showed Perseus the truth — the plugin detail view, reflecting everything.

- [ ] Dedicated screen per plugin showing:
      name, version, author, homepage, description,
      installed SHA, latest SHA, dependencies,
      conflicts, install date, last updated
- [ ] "View README" action: fetch README.md from GitHub
      and open in KOReader's document viewer
- [ ] Changelog entry per plugin (from GitHub releases
      if available)

> **Verify:** Tap any installed plugin in the list — a detail screen
> opens showing all metadata fields (name through last updated). Tap
> "View README" — the plugin's README.md is fetched and opens in
> KOReader's reader view. If the plugin's GitHub repo has releases,
> a changelog section shows recent release notes. Verify this works
> offline for cached plugins (README from cache, or a "Not available
> offline" message).

---

## [0.5.0] — Argus

![Argus](assets/images/argus.png)

> The hundred-eyed giant who saw everything at once. Startup profiler,
> health checks, load traces, background updates, and dependency graph.

### [0.5.1] — The First Eye
> The first of a hundred eyes opens — the startup profiler UI brings load times into focus.

- [ ] Profiler screen in plugin manager:
      list of all plugins with load type
      (eager/lazy), trigger event, and init time in ms
- [ ] Sortable by load time (slowest first)
- [ ] Visual separation between eager and lazy plugins
- [ ] Total startup cost summarized at the top

> **Verify:** Open the profiler screen from the lazy.ko menu. All
> plugins are listed with load type, trigger, and ms timing. Tap
> the sort header — list reorders slowest-first. Eager and lazy
> plugins are visually distinct (different section or icon). The
> top of the screen shows total startup time (e.g. "Total: 342ms,
> 8 eager, 3 lazy").

### [0.5.2] — The Pulse
> Not just seeing, but feeling — health checks monitor each plugin's vital signs.

- [ ] Plugins can optionally export a `health()` function
      returning:
      `{ status = "ok" | "warn" | "error", message = "..." }`
- [ ] Health tab in plugin manager aggregating all results
- [ ] Persistent but dismissable banner in file manager
      if any plugin reports `error`

> **Verify:** Install a plugin that exports a `health()` function
> returning `error` status. Open the Health tab — it lists all
> plugins with their health status; the broken one shows the error
> message. Navigate to the file manager — a banner warns about the
> unhealthy plugin. Dismiss the banner — it stays dismissed until
> the next health check cycle.

### [0.5.3] — The Thread
> Following the thread back through the labyrinth — "why is this loaded?" traces the chain.

- [ ] Tap any plugin in the profiler to see:
      the exact event chain that caused it to load,
      which plugin triggered its dependency load
      (if applicable), and wall-clock time from boot

> **Verify:** In the profiler, tap a lazy-loaded plugin — a trace
> screen shows: "Loaded at 1.2s after boot, triggered by
> DocumentOpened event" (or "loaded as dependency of Plugin X,
> which was triggered by ..."). Tap an eager plugin — trace shows
> "Loaded at startup, priority 50, init time 12ms."

### [0.5.4] — The Sentinel
> The guard who never sleeps, always watching — background update checker, awareness without action.

- [ ] Scheduled task via `UIManager:scheduleIn` that runs
      after boot on WiFi (configurable delay, default 30 min)
- [ ] Compares installed SHAs against GitHub HEAD
      for all non-pinned plugins
- [ ] Sets badge count on lazy.ko menu entry
- [ ] No auto-install — awareness only
- [ ] Respects a "check for updates" toggle in settings
      (for users who want full manual control)

> **Verify:** Enable the background checker in settings. Boot
> KOReader with WiFi on. Wait for the configured delay (set to
> 1 minute for testing). After the check runs, the lazy.ko menu
> entry shows a badge like "(2 updates)". No plugins were modified
> — only awareness. Disable the toggle in settings — reboot —
> no background check runs (no network activity after boot).

### [0.5.5] — The Constellation
> Stars alone are points of light; connected, they tell stories — the dependency graph.

- [ ] Text-tree view of the full dependency graph:
      which plugins depend on which others
- [ ] Orphaned installs highlighted
      (installed but nothing depends on them
      and they have no trigger — safe to remove)
- [ ] Circular dependency detection with clear error message

> **Verify:** With several plugins installed (some with dependencies),
> open the dependency graph view. A tree structure shows which
> plugins depend on which. An orphaned plugin (no dependents, no
> trigger) is highlighted with a "safe to remove" label. Create a
> circular dependency in specs (A depends on B, B depends on A)
> — the graph view shows a clear error: "Circular dependency
> detected: A → B → A."

---

## [0.6.0] — Olympus

![Olympus](assets/images/olympus.png)

> Where all the gods gather — the seat of the complete pantheon.
> Config profiles, export/import, patches, dev mode, and the full UI.

### [0.6.1] — The Thrones
> Every god has their seat, shaped to their nature — config profiles for different use cases.

- [ ] Named sets of enabled/disabled plugins
      (e.g. "Reading", "Minimal", "Full")
- [ ] Switch profiles from the menu
- [ ] Each profile has its own lockfile snapshot
- [ ] Profile import/export as JSON

> **Verify:** Create two profiles: "Full" (all plugins enabled) and
> "Minimal" (only core plugins). Switch from Full to Minimal via
> the menu — disabled plugins unload, KOReader restarts or refreshes.
> Switch back to Full — all plugins reload. Each profile has its
> own lockfile. Export a profile as JSON — file is valid and contains
> the enabled/disabled list. Import it on a fresh setup — same
> profile is restored.

### [0.6.2] — The Envoy
> Hermes carried messages between realms — export/import carries your setup between devices.

- [ ] Export full plugin setup as a single JSON file:
      spec + lockfile + enabled states + profile
- [ ] Import on a new device to reproduce
      the exact environment
- [ ] The KOReader equivalent of dotfiles +
      `lazy-lock.json` in a git repo

> **Verify:** Export your full setup to a JSON file. Copy it to a
> second device (or a fresh emulator instance) via USB. Import it
> on the new device — lazy.ko installs all plugins at the exact
> locked SHAs, applies the same enabled/disabled states, and
> activates the same profile. Both devices end up with identical
> plugin environments.

### [0.6.3] — The Tapestry
> The great weaving that binds Olympus — user patches unified into the plugin pipeline.

- [ ] User patches declared as `type = "patch"`
      managed through the same install/lock/update/restore
      pipeline as plugins
- [ ] Numbered ordering preserved
- [ ] Patches tracked in the same lockfile
- [ ] Patch tab in plugin manager UI
- [ ] Detect when two patches touch the same
      module function
- [ ] Warn before applying conflicting patches

> **Verify:** Declare a user patch in `lazyko.lua` with
> `type = "patch"`. Run sync — the patch is installed and tracked
> in the lockfile alongside plugins. Open the Patches tab — the
> patch is listed with its order number. Add a second patch that
> modifies the same function — a conflict warning appears naming
> both patches and the overlapping function. The patch ordering
> (numbered) is respected during application.

### [0.6.4] — The Workshop
> Hephaestus's forge, where gods come to build — local dev mode for plugin creators.

- [ ] `dev = true` flag in plugin spec loads plugin
      from a local directory instead of installed copy
- [ ] Dev plugins excluded from lockfile
- [ ] Dev plugins visually marked in plugin list
- [ ] Global dev paths config in lazy.ko settings

> **Verify:** Set `dev = true` on a plugin spec and configure a local
> dev path in settings pointing to your working copy. Restart
> KOReader — the plugin loads from the local directory (not
> `plugins/`). Edit a file in the local directory, restart — changes
> take effect immediately. The plugin shows a "DEV" badge in the
> plugin list. Check the lockfile — no entry for the dev plugin.

### [0.6.5] — The Ambrosia
> Food of the gods, granting renewal — OTA self-update keeps lazy.ko immortal.

- [ ] lazy.ko manages its own updates through
      the same pipeline it uses for other plugins
- [ ] Own lockfile entry and restore path
- [ ] Version shown in About screen always reflects
      installed SHA, not just hardcoded constant

> **Verify:** Check the About screen — version shows the installed
> SHA (e.g. "0.6.5 (abc1234)"). Push a new commit to the lazy.ko
> repo. Run "Check for updates" — lazy.ko itself shows as having
> an update. Update it — lazy.ko restarts with the new version.
> The About screen reflects the new SHA. The lockfile has an entry
> for lazy.ko itself.

### [0.6.6] — The Pantheon
> The temple housing every god under one roof — the full tabbed management UI.

- [ ] Unified screen with tabs:
      Installed / Updates / Health / Profiler /
      Patches / Settings
- [ ] All operations accessible with minimal taps
- [ ] Designed explicitly for e-ink:
      large tap targets, minimal redraws,
      no hover states

> **Verify:** Open the lazy.ko management screen. Six tabs are
> visible and tappable: Installed, Updates, Health, Profiler,
> Patches, Settings. Each tab loads its content without full-screen
> redraws (partial e-ink refresh where possible). Tap targets are
> large enough to hit reliably on a touchscreen. Navigate through
> all tabs — every operation from previous milestones is accessible
> from this UI. No hover-dependent interactions exist.

---

## Released

Nothing yet.
