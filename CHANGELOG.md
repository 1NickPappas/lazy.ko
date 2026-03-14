# Changelog

All notable changes to lazy.ko will be documented here.
Format follows [Keep a Changelog](https://keepachangelog.com).
Versions follow [Semantic Versioning](https://semver.org).

---

## [Unreleased]

---

## [0.1.0] — Bootstrap
> Build the infrastructure bottom-up: skeleton, spec format, network,
> install pipeline, lockfile, updates, and adoption of existing plugins.

### [0.1.1] — Skeleton
- [ ] Plugin boots and appears in KOReader menu
- [ ] About screen showing current version
- [ ] Basic file structure established
      (`_meta.lua`, `main.lua`, `version.lua`)
- [ ] Settings persistence via `LuaSettings`
      at standard KOReader config path

### [0.1.2] — Plugin Spec Format
- [ ] Define `lazyko.lua` user config file format —
      declarative plugin specifications in Lua
- [ ] Plugin identified by `"owner/repo"` string
      (GitHub-centric, like lazy.nvim)
- [ ] Spec supports fields: `repo`, `branch`, `tag`,
      `commit`, `pin`, `lazy`, `enabled`, `priority`,
      `event`, `cond`, `config`, `dependencies`
- [ ] Spec parser with validation and clear error messages
- [ ] Example `lazyko.lua` included in docs

### [0.1.3] — Network Client
- [ ] HTTP/HTTPS client layer using LuaSocket + LuaSec
- [ ] GitHub API integration: fetch repo metadata,
      list tags/branches, resolve HEAD SHA
- [ ] GitHub ZIP archive downloads
      (`/archive/{ref}.zip`) — no git binary needed
- [ ] Rate limiting and retry logic
- [ ] Optional GitHub token auth for higher rate limits
- [ ] Connection error handling with user-friendly messages

### [0.1.4] — Install Pipeline
- [ ] Download plugin ZIP from GitHub archive URL
- [ ] Extract ZIP to `plugins/` directory
- [ ] Validate extracted plugin has `_meta.lua`
- [ ] Rename extracted directory to `.koplugin` convention
- [ ] Clean up temporary ZIP files after extraction
- [ ] Install confirmation dialog showing plugin name,
      repo, and version
- [ ] Install result screen (success/failure with details)

### [0.1.5] — Lockfile
- [ ] Write `lazyko-lock.json` after every install/update:
      plugin name, source repo, installed SHA,
      install timestamp, spec hash
- [ ] Parse existing lockfile on startup
- [ ] "Restore" action: re-download each plugin
      to its locked SHA from GitHub
- [ ] UI confirmation before restore ("This will revert
      X plugins to their last known state. Continue?")
- [ ] Restore result screen showing what was reverted
      and what failed
- [ ] Lockfile path and last-written timestamp
      visible in About screen

### [0.1.6] — Update Operation
- [ ] Compare installed SHAs against GitHub HEAD
      for all non-pinned plugins
- [ ] "Check for updates" action in menu
- [ ] "X updates available" count shown as subtitle
      in the lazy.ko menu entry
- [ ] Bulk update and per-plugin update actions
- [ ] Clear status distinction in UI:
      up to date / update available / pinned / unknown

### [0.1.7] — Scan Existing Plugins
- [ ] On first run, scan `plugins/` and detect
      installed `.koplugin` directories
- [ ] Match known plugins to GitHub repos
      (by `_meta.lua` fields or directory name conventions)
- [ ] Adopt manually-installed or AppStore plugins
      into lazy.ko management
- [ ] Adopted plugins added to lockfile with
      current state recorded
- [ ] UI showing discovered plugins with
      adopt/ignore options

---

## [0.2.0] — Make It Safe
> Reproducibility and recovery: snapshots, pinning,
> uninstall, offline mode, and error recovery.

### [0.2.1] — Pre-Update Snapshots
- [ ] Before any install or update operation begins,
      automatically write a backup snapshot:
      `lazyko-lock.backup.json`
- [ ] "Restore from backup" action in menu — uses
      the backup snapshot, not the current lockfile
- [ ] Snapshot timestamp shown in menu so user knows
      when the backup is from

### [0.2.2] — Version Pinning
- [ ] Respect `pin = true` in plugin spec
- [ ] Support pinning to: SHA, branch, tag,
      or semver range
- [ ] Pinned plugins skipped during update operations
- [ ] Pinned plugins visually marked in plugin list
- [ ] Manual "force update" action for pinned plugins

### [0.2.3] — Clean Uninstall
- [ ] Full plugin removal: delete `.koplugin` folder,
      remove from lockfile, clear cached metadata
- [ ] Block uninstall if other plugins depend on this one
      (with override option)
- [ ] Uninstall confirmation dialog showing exactly
      what will be removed

### [0.2.4] — Offline Mode
- [ ] Cache plugin metadata locally for offline browsing
- [ ] Graceful UI when network is unavailable —
      show cached data with "offline" indicator
- [ ] Queue install/update operations for when
      connectivity returns
- [ ] Offline restore from lockfile using
      locally cached ZIPs (if available)

### [0.2.5] — Error Recovery
- [ ] Atomic installs: write to temp directory,
      move to final location only on success
- [ ] Rollback on failure: restore previous plugin
      version if update fails mid-operation
- [ ] Disk space check before download/extract
- [ ] Corrupt ZIP detection and retry
- [ ] Clear error reporting with suggested actions

---

## [0.3.0] — Don't Load What You Don't Need
> The lazy loading engine. Most impactful release for
> e-ink hardware performance.

### [0.3.1] — Trigger Declaration
- [ ] `event` field in plugin spec accepting
      KOReader event names
      (e.g. `"DocumentOpened"`, `"NetworkConnected"`)
- [ ] `lazy = true/false` field (default: false,
      fully backwards compatible)
- [ ] `cond` function field for arbitrary load conditions
      (e.g. `cond = function() return Device:isKindle() end`)
- [ ] `enabled = true/false` field — disabled plugins
      are not loaded at all (different from `pin`)
- [ ] `priority` number field — controls load ordering
      among eager plugins

### [0.3.2] — Stub Loader
- [ ] On startup, register lightweight event stubs
      instead of calling `init()` for lazy plugins
- [ ] Stub listens for declared trigger event
- [ ] On first trigger: load and initialize the real plugin,
      replace stub
- [ ] Eager plugins (`lazy = false` or no trigger declared)
      load exactly as before — fully backwards compatible

### [0.3.3] — Load-on-Demand API
- [ ] Public `LazyKo:require("plugin_name")` function
      any module can call to load a specific plugin
      programmatically if not yet loaded
- [ ] Used internally for dependency chain resolution
- [ ] Safe to call on already-loaded plugins (no-op)

### [0.3.4] — Startup Timing Log
- [ ] On each boot, write a JSON timing log:
      which plugins loaded eagerly, which lazily,
      what event triggered each, milliseconds per plugin
- [ ] Log stored at `data/cache/lazyko-startup.json`
- [ ] Accessible from the lazy.ko menu for manual inspection

---

## [0.4.0] — Know What You Have
> Extended metadata, dependencies, conflicts,
> and a dedicated plugin detail view.

### [0.4.1] — Extended Metadata Parsing
- [ ] Parse optional fields from `_meta.lua`:
      `version`, `author`, `homepage`,
      `min_koreader_version`, `license`
- [ ] Version compatibility check on install:
      block with clear message if `min_koreader_version`
      is not met

### [0.4.2] — Dependency Declaration
- [ ] `dependencies` field in plugin spec
- [ ] On install: detect missing dependencies and
      queue them automatically
- [ ] On uninstall: warn if other installed plugins
      depend on this one
- [ ] Dependency tree visible in plugin detail screen

### [0.4.3] — Conflict Detection
- [ ] `conflicts` field in plugin spec
- [ ] Warn before installing a plugin that conflicts
      with an already-installed one
- [ ] Conflicts shown in plugin detail screen

### [0.4.4] — Plugin Detail View
- [ ] Dedicated screen per plugin showing:
      name, version, author, homepage, description,
      installed SHA, latest SHA, dependencies,
      conflicts, install date, last updated
- [ ] "View README" action: fetch README.md from GitHub
      and open in KOReader's document viewer
- [ ] Changelog entry per plugin (from GitHub releases
      if available)

---

## [0.5.0] — See What's Happening
> Observability: profiler, health checks, traces,
> background updates, and dependency visualization.

### [0.5.1] — Startup Profiler UI
- [ ] Profiler screen in plugin manager:
      list of all plugins with load type
      (eager/lazy), trigger event, and init time in ms
- [ ] Sortable by load time (slowest first)
- [ ] Visual separation between eager and lazy plugins
- [ ] Total startup cost summarized at the top

### [0.5.2] — Plugin Health Checks
- [ ] Plugins can optionally export a `health()` function
      returning:
      `{ status = "ok" | "warn" | "error", message = "..." }`
- [ ] Health tab in plugin manager aggregating all results
- [ ] Persistent but dismissable banner in file manager
      if any plugin reports `error`

### [0.5.3] — "Why Is This Loaded?" Trace
- [ ] Tap any plugin in the profiler to see:
      the exact event chain that caused it to load,
      which plugin triggered its dependency load
      (if applicable), and wall-clock time from boot

### [0.5.4] — Background Update Checker
- [ ] Scheduled task via `UIManager:scheduleIn` that runs
      after boot on WiFi (configurable delay, default 30 min)
- [ ] Compares installed SHAs against GitHub HEAD
      for all non-pinned plugins
- [ ] Sets badge count on lazy.ko menu entry
- [ ] No auto-install — awareness only
- [ ] Respects a "check for updates" toggle in settings
      (for users who want full manual control)

### [0.5.5] — Dependency Graph View
- [ ] Text-tree view of the full dependency graph:
      which plugins depend on which others
- [ ] Orphaned installs highlighted
      (installed but nothing depends on them
      and they have no trigger — safe to remove)
- [ ] Circular dependency detection with clear error message

---

## [0.6.0] — The Full Stack
> Config profiles, export/import, user patches,
> dev mode, self-update, and the complete management UI.

### [0.6.1] — Config Profiles
- [ ] Named sets of enabled/disabled plugins
      (e.g. "Reading", "Minimal", "Full")
- [ ] Switch profiles from the menu
- [ ] Each profile has its own lockfile snapshot
- [ ] Profile import/export as JSON

### [0.6.2] — Export / Import Config
- [ ] Export full plugin setup as a single JSON file:
      spec + lockfile + enabled states + profile
- [ ] Import on a new device to reproduce
      the exact environment
- [ ] The KOReader equivalent of dotfiles +
      `lazy-lock.json` in a git repo

### [0.6.3] — User Patch Unification
- [ ] User patches declared as `type = "patch"`
      managed through the same install/lock/update/restore
      pipeline as plugins
- [ ] Numbered ordering preserved
- [ ] Patches tracked in the same lockfile
- [ ] Patch tab in plugin manager UI
- [ ] Detect when two patches touch the same
      module function
- [ ] Warn before applying conflicting patches

### [0.6.4] — Local Dev Mode
- [ ] `dev = true` flag in plugin spec loads plugin
      from a local directory instead of installed copy
- [ ] Dev plugins excluded from lockfile
- [ ] Dev plugins visually marked in plugin list
- [ ] Global dev paths config in lazy.ko settings

### [0.6.5] — OTA Self-Update
- [ ] lazy.ko manages its own updates through
      the same pipeline it uses for other plugins
- [ ] Own lockfile entry and restore path
- [ ] Version shown in About screen always reflects
      installed SHA, not just hardcoded constant

### [0.6.6] — Full Management UI
- [ ] Unified screen with tabs:
      Installed / Updates / Health / Profiler /
      Patches / Settings
- [ ] All operations accessible with minimal taps
- [ ] Designed explicitly for e-ink:
      large tap targets, minimal redraws,
      no hover states

---

## Released

Nothing yet.
