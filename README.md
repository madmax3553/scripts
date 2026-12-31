# User Scripts Repository

```text
  ▄████  ██▀███   ▒█████   ▒█████  ▄▄▄█████▓
 ██▒ ▀█▒▓██ ▒ ██▒▒██▒  ██▒▒██▒  ██▒▓  ██▒ ▓▒
▒██░▄▄▄░▓██ ░▄█ ▒▒██░  ██▒▒██░  ██▒▒ ▓██░ ▒░
░▓█  ██▓▒██▀▀█▄  ▒██   ██░▒██   ██░░ ▓██▓ ░
░▒▓███▀▒░██▓ ▒██▒░ ████▓▒░░ ████▓▒░  ▒██▒ ░
 ░▒   ▒ ░ ▒▓ ░▒▓░░ ▒░▒░▒░ ░ ▒░▒░▒░   ▒ ░░
  ░   ░   ░▒ ░ ▒░  ░ ▒ ▒░   ░ ▒ ▒░     ░
░ ░   ░   ░░   ░ ░ ░ ░ ▒  ░ ░ ░ ▒    ░
      ░    ░         ░ ░      ░ ░
```

Single source of truth for Groot's custom Linux desktop and system utilities (Arch Linux, Hyprland, Waybar, systemd).

## Quick Start

Browse, inspect usage, and run any script interactively with the `fzf` menu:

```bash
# Interactive fzf menu with live usage & code preview
./scripts-menu.sh

# Filter to a single category
./scripts-menu.sh -c system

# Print a non-interactive catalog of all scripts
./scripts-menu.sh -l

# Inspect a single script's metadata and basic usage
./scripts-menu.sh -p system/charge-rate.sh
```

Scripts are deployed to `~/.local/bin/` via GNU Stow:

```text
~/.local/bin/<script>                    (User accesses here)
  ↓ (GNU Stow symlink)
~/dotfiles/bin/.local/bin/<script>       (Symlink layer)
  ↓ (Relative symlink)
~/projects/scripts/<category>/<script>   (Source of truth)
```

---

## Script Catalog

### Root (`/`)
| Script | Purpose |
|---|---|
| `scripts-menu.sh` | Interactive `fzf` menu to browse scripts, inspect basic usage, and run actions |
| `ask-antigravity.sh` | Start a duplex Antigravity chat from a quick desktop prompt |
| `fuzzy_finder.sh` | Search installed applications and indexed files from a single launcher surface |
| `keybindings.sh` | Show grouped Hyprland keybinds in `fuzzel` and copy a selected entry |
| `launch.sh` | Restart Waybar using the currently selected ML4W theme files |
| `logo-colors.sh` | Print the Groot logo in selectable ANSI color variants |
| `on-ac` | Return success when the system is on AC power and failure when on battery |
| `repostatus` | Git repository manager with TUI and multi-system dotfiles sync |
| `screenshot.sh` | Capture screenshots, save to disk, copy to clipboard, and offer open/edit actions |
| `start-menu.sh` | Dashboard/start menu for Waybar — launches `fuzzel` with quick actions |

### `bin/` — Maintenance & Cleanup
| Script | Purpose |
|---|---|
| `clean-cache.sh` | Reclaim system disk space by cleaning caches and logs on Arch Linux |
| `clean-git-history.sh` | Purge bloated files or folders from a Git repository's history using `git-filter-repo` |

### `clipboard/` — Clipboard Utilities
| Script | Purpose |
|---|---|
| `cliphist-watch.sh` | Start clipboard history watchers |
| `txtcliphist` | Clipboard history actions with `cliphist` (using `fuzzel`) |

### `hypr/` — Hyprland Window Manager
| Script | Purpose |
|---|---|
| `dashboard.sh` | Launch, surface, reload, or menu the desktop dashboard |
| `monitor.sh` | Hyprland monitor configuration |
| `scratchpad.sh` | Quick scratchpad note window |
| `toggle.sh` | Waybar visibility toggle |
| `window-switcher.sh` | Hyprland window switcher using `fuzzel` |

### `journal/` — Notes, TODOs & Media Lists
| Script | Purpose |
|---|---|
| `journal.sh` | Consolidated journal management with daily planning, TODO review, and window control |
| `journal-reminder-daemon.sh` | Background daemon that sends periodic reminders to journal every 2 hours |
| `wiki-daily-plan` | Generate daily summary and plan for vimwiki (wrapper for `journal.sh`) |
| `wiki-helper` | Vimwiki helper menu aggregator (wrapper for `journal.sh`) |
| `wiki-review-todos` | Review outstanding TODOs from vimwiki (wrapper for `journal.sh`) |
| `update_readlist.py` | Sync, import from Audible, archive, and manage entries in the journal readlist |
| `fetch_audible_titles.cjs` | Scrape owned Audible library titles via Playwright for readlist import |
| `update_watchlist.py` | Sync streaming providers via JustWatch, archive watched items, and manage watchlist notes |
| `check_watchlist_streaming.py` | Append streaming availability updates from the watchlist to a target diary Markdown file |

### `launcher/` — Application & Tab Launchers
| Script | Purpose |
|---|---|
| `launcher.sh` | Launch `fuzzel`, the Wayland-native app launcher |
| `iced.sh` | Freeze/thaw browser tabs to a hand-editable Markdown DB without closing the whole browser |
| `passmenu.sh` | `fuzzel` front end for `pass(1)` |
| `scope.sh` | Provide rich file previews for `ranger` across text, archives, media, and documents |
| `stfc-launch.sh` | Star Trek Fleet Command Wine launcher |

### `system/` — System & Desktop Utilities
| Script | Purpose |
|---|---|
| `charge-rate.sh` | Battery charge rate monitor |
| `colorscheme-menu.sh` | Manage colorscheme presets, syncing, and watch mode from a `fuzzel` menu |
| `groot-splash.sh` | Display a standalone IBM-inspired Groot boot splash screen |
| `ibm_logo.sh` | Render the CHIP-8 IBM logo from its original ROM bitmask data |
| `lock.sh` | Blur the current wallpaper and invoke `swaylock` |
| `netmon.sh` | Home Network NOC Terminal Monitor — display all LAN nodes with latency and status |
| `netstatus.sh` | Display local network and Tailscale status in a Groot-styled terminal panel |
| `perf-mode.sh` | Toggle CPU performance profiles for Ryzen 3500U |
| `perf-toggle.sh` | Quick toggle between performance modes via `fuzzel` |
| `power.sh` | Power and session management actions (lock, logout, suspend, reboot, shutdown) |
| `remote` | Remote server connection manager |
| `status-cache-daemon.sh` | Dedicated cache writer for repo status and system updates |
| `sync-colors.sh` | Sync Cyberdream colorscheme across all applications |
| `ts-exit.sh` | Toggle or manage the Tailscale exit node (default: `igarchy`) |
| `tzdata-waybar-fix.sh` | Temporary `tzdata` rollback with auto-expiring hold for Waybar clock regression |
| `update-mirrors.sh` | Arch mirror list updater |
| `update-timezone.sh` | Prompt to update the system timezone from the current public IP location |
| `wallctl` | Wallpaper fetch, triage, live playback, systemd automation, and status manager |
| `wallpaper.sh` | Compatibility wrapper delegating wallpaper rotation to `wallctl rotate daemon` |
| `watch-colors.sh` | Watch colorscheme file and auto-sync on changes |
| `wlogout-custom` | Custom `wlogout` launcher |

### `waybar/` — Waybar Status Modules (JSON output)
| Script | Purpose |
|---|---|
| `battery-combined.sh` | Combined battery, charge rate, and care-band module for Waybar |
| `battery-fullcharge.sh` | Confirm, then temporarily charge the battery to 100% |
| `charge-waybar.sh` | Waybar wrapper for `charge-rate.sh` |
| `cliphist-waybar.sh` | Waybar clipboard indicator with hover preview |
| `perf-waybar.sh` | Waybar module for CPU performance status |
| `repostatus-generate.sh` | Generate `repostatus` JSON output for Waybar cache system |
| `repostatus-waybar.sh` | Waybar repo status indicator (reads from shared cache) |
| `system-resources.sh` | Combined CPU performance and memory module for Waybar |
| `waybar-journal.sh` | Output master TODO count and tooltip for Waybar journal module |
| `yay-waybar.sh` | Waybar `yay` updates indicator (reads from shared cache) |

### `other/` — Miscellaneous Utilities
| Script | Purpose |
|---|---|
| `arch-audit.sh` | Review orphaned packages, pacman cache usage, and large installed packages on Arch |
| `bin-manager.sh` | Central management, tracking, and utilities for script collection |
| `config.sh` | Theme configuration variables |
| `dotfiles-status.sh` | Audit stowed dotfiles links and unmanaged entries in the home directory |
| `install.sh` | Tuigreet neon theme installer |
| `notifications.sh` | Waybar notification indicator (`mako`) |
| `startgp` | Git project initializer |
| `update` | System updater; retries a failed miffe database download over Wi-Fi when available |
| `wifi.sh` | WiFi AP selector using `nmcli` and `fuzzel` |
| `wifistatus.sh` | Waybar WiFi status indicator |

### `lib/` — Shared Libraries
| File | Purpose |
|---|---|
| `colors.sh` | ANSI color codes, text styles, and semantic aliases (`$ERROR`, `$SUCCESS`, `$WARN`, `$INFO`, `$HEADER`, `$SECTION`) |
| `common.sh` | Logging (`~/.cache/bin-logs/`), formatted output helpers, `die`, `require_commands`, prompts, file ops, lock helpers |
| `waybar-cache.sh` | Shared JSON cache + file-locked background updates + `waybar_output` helper |

---

## Style & Code Conventions

All scripts in this repository follow the unified **Groot Bash Standards** (see also `AGENTS.md` and the `groot-bash` skill):

### 1. Required Header
Every Bash entrypoint starts with the shebang, Groot ASCII banner, and metadata block:

```bash
#!/usr/bin/env bash
#  ▄████  ██▀███   ▒█████   ▒█████  ▄▄▄█████▓
# ██▒ ▀█▒▓██ ▒ ██▒▒██▒  ██▒▒██▒  ██▒▓  ██▒ ▓▒
#▒██░▄▄▄░▓██ ░▄█ ▒▒██░  ██▒▒██░  ██▒▒ ▓██░ ▒░
#░▓█  ██▓▒██▀▀█▄  ▒██   ██░▒██   ██░░ ▓██▓ ░
#░▒▓███▀▒░██▓ ▒██▒░ ████▓▒░░ ████▓▒░  ▒██▒ ░
# ░▒   ▒ ░ ▒▓ ░▒▓░░ ▒░▒░▒░ ░ ▒░▒░▒░   ▒ ░░
#  ░   ░   ░▒ ░ ▒░  ░ ▒ ▒░   ░ ▒ ▒░     ░
#░ ░   ░   ░░   ░ ░ ░ ░ ▒  ░ ░ ░ ▒    ░
#      ░    ░         ░ ░      ░ ░
# Script: my-script.sh
# Purpose: Concise one-line description
# Dependencies: cmd1, cmd2
# Author: groot
# Modified: YYYY-MM-DD
```

Non-Bash helpers (Python / Node `.cjs`) use the same metadata fields (`# Script:` / `// Script:`, `Purpose:`, `Dependencies:`, optional `Usage:`, `Author: groot`, `Modified:`) so `scripts-menu.sh` can index and preview them uniformly.

### 2. Strict Mode (`set -euo pipefail`)
- Use `set -euo pipefail` by default in new scripts.
- **Intentional exceptions** where omitting `-e` is acceptable: Waybar JSON modules that must degrade gracefully and exit `0`, exit-code predicates (e.g., `on-ac`), `ranger` previewers (`scope.sh`), and thin one-line wrappers.

### 3. Library Sourcing
- Always source shared libraries by **absolute path** — never relative `dirname` paths, because GNU Stow symlinks break relative sourcing:
  ```bash
  source "/home/groot/projects/scripts/lib/colors.sh"
  source "/home/groot/projects/scripts/lib/common.sh"
  ```
- Prefer library helpers (`require_commands`, `print_header`, `print_info`, `print_success`, `print_warn`, `print_error`, `log_*`, `die`) over raw `echo`.

### 4. Naming, Formatting & Quoting
- **Filenames**: lowercase with hyphens (`charge-rate.sh`).
- **Identifiers**: `UPPERCASE` for constants/exports, `lowercase` for locals, `snake_case` for functions.
- **Formatting**: 4-space indentation, opening `then`/`do` on the same line, blank line between functions, ~100-char max line length, `# ─────────────────────────────────────────────────────────────────────────────` section dividers (**Configuration**, **Functions**, **Main**).
- **Safety**: Quote every variable (`"$var"`), brace adjacent expansions (`"${var}_suffix"`), use `[[ ]]` for tests and `(( ))` for arithmetic, resolve script paths via `${BASH_SOURCE[0]}` rather than `$0`.
- **XDG paths**: Respect `${XDG_CACHE_HOME:-$HOME/.cache}`, `${XDG_CONFIG_HOME:-$HOME/.config}`, and `${XDG_STATE_HOME:-$HOME/.local/state}`.
- **CLI flags**: Parse flags with `getopts` and provide a `usage()` function supporting `-h`.
- **Waybar modules**: Emit valid JSON via `waybar_output` and always exit `0`.

### 5. Adding & Verifying Scripts
1. Place the script in the appropriate category directory and run `chmod +x <script>`.
2. Run `bash -n <script>` (and `shellcheck <script>` if installed).
3. Test `<script> -h` (and pipe Waybar modules through `jq .`).
4. Confirm it appears cleanly in `./scripts-menu.sh -p <category>/<script>`.

---

## Archive

Deprecated versions and retired one-off scripts are kept for reference in `archive/old-versions/` and `archive/one-offs/`. Do not modify archived scripts.

## License

Personal use.
