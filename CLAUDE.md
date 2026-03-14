# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**lazy.ko** is a lazy.nvim-inspired plugin manager for KOReader, built as a `.koplugin`. It targets e-ink devices with slow CPUs, limited memory, and no shell access. Currently at v0.1.0 (early development).

## Architecture

This is a KOReader plugin following the standard `.koplugin` structure:

- **`lazyko.koplugin/`** — the installable plugin directory
  - `_meta.lua` — plugin metadata (name, description) used by KOReader's plugin loader
  - `main.lua` — entry point; extends `WidgetContainer`, registers into KOReader's main menu

KOReader plugins use an OOP pattern via `WidgetContainer:extend{}`. The plugin hooks into KOReader through `self.ui.menu:registerToMainMenu(self)` and implements `addToMainMenu()` to define menu entries.

Key KOReader framework modules:
- `ui/widget/container/widgetcontainer` — base class for plugins
- `ui/uimanager` — manages UI lifecycle and widget display
- `ui/widget/infomessage` — simple dialog widget
- `gettext` — i18n support (wrap user-visible strings with `_()`)

## Language & Runtime

- **Lua** (KOReader's embedded LuaJIT)
- No external build system, package manager, or test framework configured yet
- No linting or formatting tools configured yet

## Constraints

- All user-visible strings must be wrapped with `_()` from `gettext` for translation
- Code must be efficient for e-ink hardware: minimize memory allocations, avoid unnecessary `require()` calls
- `is_doc_only = false` means the plugin loads globally, not per-document

## Commit Messages

- Use [Conventional Commits](https://www.conventionalcommits.org/): `type(scope): description` (e.g., `feat(loader): add lockfile support`, `fix(menu): handle nil plugin spec`)
- Common types: `feat`, `fix`, `refactor`, `docs`, `chore`, `test`
- Keep the subject line under 72 characters; use the body for context/motivation
- Do not add a Co-Authored-By line for Claude
