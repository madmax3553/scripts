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
# Script: scripts-menu.sh
# Purpose: Interactive fzf menu to browse scripts, inspect usage, live Hyprland keybinds, and dependencies
# Dependencies: fzf, find, awk, sed, grep, sort, readlink (optional: bat, hyprctl, jq, lua)
# Author: groot
# Modified: 2026-12-12

set -euo pipefail

source "/home/groot/projects/scripts/lib/colors.sh"
source "/home/groot/projects/scripts/lib/common.sh"

# ─────────────────────────────────────────────────────────────────────────────
# Configuration
# ─────────────────────────────────────────────────────────────────────────────

SCRIPTS_ROOT="${SCRIPTS_ROOT:-/home/groot/projects/scripts}"
SELF_PATH="$(readlink -f "${BASH_SOURCE[0]}")"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/scripts-menu"
KEYBINDS_CACHE="${CACHE_DIR}/keybinds.tsv"
DEPS_CACHE="${CACHE_DIR}/deps.tsv"
CACHE_TTL=60

HYPRLAND_LUA="${HYPRLAND_LUA:-$HOME/.config/hypr/hyprland.lua}"
KEYBINDS_LUA="${KEYBINDS_LUA:-$HOME/.config/hypr/configs/keybinds.lua}"

FILTER_CATEGORY=""
LIST_ONLY=0
KEYBINDS_ONLY=0
DEPS_ONLY=0
PREVIEW_TARGET=""
SOURCE_TARGET=""

FZF_THEME_COLORS="fg:#ffffff,bg:-1,hl:#5ef1ff,fg+:#ffffff,bg+:#282c34,hl+:#5eff6c,info:#f1ff5e,prompt:#5ea1ff,pointer:#bd5eff,marker:#5eff6c,spinner:#5ef1ff,header:#7b8496,border:#5ea1ff,label:#5ef1ff,preview-border:#bd5eff,preview-label:#bd5eff"

# ─────────────────────────────────────────────────────────────────────────────
# Functions
# ─────────────────────────────────────────────────────────────────────────────

usage() {
    cat <<EOF
Usage: $(basename "$0") [-h] [-l] [-k] [-d] [-c category] [-p script] [-v]

Interactive fzf menu for browsing scripts, inspecting basic usage, matching
live Hyprland keybinds, and checking inter-script dependencies.

Options:
  -h              Show this help
  -l              List discovered scripts and their purpose (non-interactive)
  -k              Poll live Hyprland keybinds and show matched/broken script binds
  -d              Scan and print inter-script dependencies (Uses / Used by)
  -c category     Filter scripts to a single category (e.g. system, hypr, waybar, root)
  -p script       Print metadata, usage, keybinds, and dependencies for a script
  -v              Enable debug logging

Environment:
  SCRIPTS_ROOT    Root scripts directory (default: /home/groot/projects/scripts)
  EDITOR          Editor used by the Edit action (default: nvim or vi)
  PAGER           Pager used by the View source action (default: bat or less)
EOF
}

print_groot_logo() {
    printf "%b\n" \
        "${LIGHT_CYAN}  ▄████  ██▀███   ▒█████   ▒█████  ▄▄▄█████▓${RESET}" \
        "${LIGHT_CYAN} ██▒ ▀█▒▓██ ▒ ██▒▒██▒  ██▒▒██▒  ██▒▓  ██▒ ▓▒${RESET}" \
        "${CYAN}▒██░▄▄▄░▓██ ░▄█ ▒▒██░  ██▒▒██░  ██▒▒ ▓██░ ▒░${RESET}" \
        "${LIGHT_BLUE}░▓█  ██▓▒██▀▀█▄  ▒██   ██░▒██   ██░░ ▓██▓ ░ ${RESET}" \
        "${LIGHT_BLUE}░▒▓███▀▒░██▓ ▒██▒░ ████▓▒░░ ████▓▒░  ▒██▒ ░ ${RESET}" \
        "${BLUE} ░▒   ▒ ░ ▒▓ ░▒▓░░ ▒░▒░▒░ ░ ▒░▒░▒░   ▒ ░░   ${RESET}" \
        "${LIGHT_MAGENTA}  ░   ░   ░▒ ░ ▒░  ░ ▒ ▒░   ░ ▒ ▒░     ░    ${RESET}" \
        "${MAGENTA}░ ░   ░   ░░   ░ ░ ░ ░ ▒  ░ ░ ░ ▒    ░      ${RESET}" \
        "${MAGENTA}      ░    ░         ░ ░      ░ ░           ${RESET}"
}

build_fzf_header() {
    local count="$1"
    local rows=40
    if command -v tput >/dev/null 2>&1; then
        rows="$(tput lines 2>/dev/null || printf '40')"
    fi

    local subtitle
    subtitle="${DIM}Enter${RESET} actions  ${DIM}·${RESET}  ${DIM}Ctrl-/${RESET} preview  ${DIM}·${RESET}  ${DIM}Esc${RESET} quit  ${DIM}·${RESET}  ${LIGHT_MAGENTA}󰌌${RESET} ${DIM}keybound${RESET}  ${DIM}·${RESET}  ${CYAN}${count} scripts${RESET}"

    if (( rows >= 28 )); then
        print_groot_logo
        printf "%b\n" "$subtitle"
    else
        printf "%b\n" "${LIGHT_CYAN}${BOLD}  GROOT SCRIPTS${RESET}  ${subtitle}"
    fi
}

category_icon() {
    case "$1" in
        system)    printf '' ;;
        hypr)      printf '' ;;
        waybar)    printf '󱂬' ;;
        journal)   printf '' ;;
        launcher)  printf '󰀻' ;;
        clipboard) printf '' ;;
        bin)       printf '󰆍' ;;
        root)      printf '' ;;
        lib)       printf ' library' >/dev/null; printf '󰌷' ;;
        *)         printf '󰏗' ;;
    esac
}

category_color() {
    case "$1" in
        system)    printf '%s' "$LIGHT_CYAN" ;;
        hypr)      printf '%s' "$CYAN" ;;
        waybar)    printf '%s' "$LIGHT_MAGENTA" ;;
        journal)   printf '%s' "$LIGHT_GREEN" ;;
        launcher)  printf '%s' "$LIGHT_BLUE" ;;
        clipboard) printf '%s' "$MAGENTA" ;;
        bin)       printf '%s' "$YELLOW" ;;
        root)      printf '%s' "$BLUE" ;;
        *)         printf '%s' "$WHITE" ;;
    esac
}

is_script_file() {
    local file="$1"
    local first_line=""

    [[ -f "$file" ]] || return 1
    [[ "$(readlink -f "$file")" == "$SELF_PATH" ]] && return 1

    if [[ -x "$file" ]]; then
        return 0
    fi

    IFS= read -r first_line < "$file" 2>/dev/null || true
    [[ "$first_line" == "#!"* ]]
}

extract_header_field() {
    local file="$1"
    local field="$2"

    awk -v field="$field" '
        NR > 40 { exit }
        $0 ~ "^(#|//)[[:space:]]*" field ":[[:space:]]*" {
            sub("^(#|//)[[:space:]]*" field ":[[:space:]]*", "")
            print
            exit
        }
    ' "$file" 2>/dev/null || true
}

extract_usage_block() {
    local file="$1"
    local header_usage=""
    local fn_usage=""
    local opts=""

    header_usage="$(awk '
        NR > 45 { exit }
        /^(#|\/\/)[[:space:]]*Usage:[[:space:]]*/ {
            sub(/^(#|\/\/)[[:space:]]*Usage:[[:space:]]*/, "")
            print
        }
    ' "$file" 2>/dev/null || true)"

    if [[ -n "$header_usage" ]]; then
        printf '%s\n' "$header_usage"
        return 0
    fi

    fn_usage="$(awk '
        /^[[:space:]]*(function[[:space:]]+)?usage[[:space:]]*\(\)/ { in_fn = 1 }
        in_fn && /<<[-~]?[[:space:]]*["'\'']?[A-Za-z0-9_]+["'\'']?/ {
            delim = $0
            sub(/^.*<<[-~]?[[:space:]]*["'\'']?/, "", delim)
            sub(/["'\'']?[[:space:]]*$/, "", delim)
            in_doc = 1
            next
        }
        in_doc {
            line = $0
            sub(/^[[:space:]]+/, "", line)
            if (line == delim) {
                exit
            }
            print $0
        }
        in_fn && !in_doc && /^[[:space:]]*}[[:space:]]*$/ { exit }
    ' "$file" 2>/dev/null || true)"

    if [[ -n "$fn_usage" ]]; then
        printf '%s\n' "$fn_usage"
        return 0
    fi

    opts="$(awk '
        /getopts[[:space:]]+"/ {
            s = $0
            sub(/^.*getopts[[:space:]]+"/, "", s)
            sub(/".*$/, "", s)
            print s
            exit
        }
    ' "$file" 2>/dev/null || true)"

    if [[ -n "$opts" ]]; then
        printf 'Flags (getopts): %s\n' "$opts"
        return 0
    fi

    return 1
}

supports_help_flag() {
    local file="$1"
    grep -qE '(^|[[:space:]])(-h|--help)\)|usage[[:space:]]*\(\)|getopts[[:space:]]+"[^"]*h' "$file" 2>/dev/null
}

script_category() {
    local rel="$1"
    if [[ "$rel" == */* ]]; then
        printf '%s' "${rel%%/*}"
    else
        printf 'root'
    fi
}

discover_scripts() {
    local file rel cat name purpose

    {
        while IFS= read -r file; do
            is_script_file "$file" || continue

            rel="${file#"$SCRIPTS_ROOT"/}"
            cat="$(script_category "$rel")"

            if [[ -n "$FILTER_CATEGORY" && "$cat" != "$FILTER_CATEGORY" ]]; then
                continue
            fi

            name="$(basename "$file")"
            purpose="$(extract_header_field "$file" "Purpose")"
            if [[ -z "$purpose" ]]; then
                purpose="$(extract_header_field "$file" "Description")"
            fi
            [[ -z "$purpose" ]] && purpose="(no description)"

            printf '%s\t%s\t%s\t%s\n' "$cat" "$name" "$purpose" "$file"
        done < <(
            find "$SCRIPTS_ROOT" -maxdepth 2 -type f \
                ! -path '*/.*' \
                ! -path "$SCRIPTS_ROOT/archive/*" \
                ! -path "$SCRIPTS_ROOT/lib/*" \
                ! -path '*/__pycache__/*' \
                ! -name '*.md' \
                ! -name '*.txt' \
                ! -name '*.zip' \
                ! -name '*.bak' \
                ! -name '*.pyc' \
                ! -name '*.json' \
                ! -name '*.conf'
        )
    } | LC_ALL=C sort -t $'\t' -k1,1 -k2,2
}

# ─────────────────────────────────────────────────────────────────────────────
# Live Hyprland Keybinds Matcher
# ─────────────────────────────────────────────────────────────────────────────

cache_is_fresh() {
    local file="$1"
    [[ -f "$file" ]] || return 1
    local now mtime
    now="$(date +%s)"
    mtime="$(stat -c %Y "$file" 2>/dev/null || printf '0')"
    (( now - mtime < CACHE_TTL ))
}

modmask_to_label() {
    local mask="$1"
    local key="$2"
    local parts=()

    (( mask & 64 )) && parts+=("SUPER")
    (( mask & 4 ))  && parts+=("CTRL")
    (( mask & 8 ))  && parts+=("ALT")
    (( mask & 1 ))  && parts+=("SHIFT")
    parts+=("$key")

    local IFS=" + "
    printf '%s' "${parts[*]}"
}

combo_to_live_key() {
    local combo="$1"
    local mask=0
    local key=""
    local token upper

    IFS='+' read -r -a tokens <<< "$combo"
    for token in "${tokens[@]}"; do
        token="$(printf '%s' "$token" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
        upper="${token^^}"
        case "$upper" in
            SUPER|MOD4) ((mask |= 64)) ;;
            CTRL|CONTROL) ((mask |= 4)) ;;
            ALT|MOD1) ((mask |= 8)) ;;
            SHIFT) ((mask |= 1)) ;;
            "") ;;
            *) key="$token" ;;
        esac
    done

    printf '%s:%s' "$mask" "${key,,}"
}

extract_hyprlua_exec_binds() {
    [[ -f "$KEYBINDS_LUA" ]] || return 0
    command -v lua >/dev/null 2>&1 || return 0

    HYPRLAND_LUA="$HYPRLAND_LUA" KEYBINDS_LUA="$KEYBINDS_LUA" lua - <<'LUA' 2>/dev/null || true
local hyprland_path = os.getenv("HYPRLAND_LUA")
local keybinds_path = os.getenv("KEYBINDS_LUA")

local function config_string(name, default)
    local f = io.open(hyprland_path or "", "r")
    if not f then return default end
    local src = f:read("*a")
    f:close()
    local value = src:match("local%s+" .. name .. '%s*=%s*"([^"]*)"')
    return (value and value ~= "") and value or default
end

local ctx = {
    mainMod = config_string("mainMod", "SUPER"),
    terminal = config_string("terminal", "ghostty"),
    fileManager = config_string("fileManager", "pcmanfm-qt"),
    menu = config_string("menu", "~/.local/bin/launcher/launcher.sh"),
}

local noop_mt
noop_mt = {
    __index = function() return setmetatable({}, noop_mt) end,
    __call = function() return { kind = "other" } end,
}

hl = {
    dsp = setmetatable({
        exec_cmd = function(cmd)
            return { kind = "exec", cmd = cmd }
        end,
    }, noop_mt),
    bind = function(combo, action)
        if type(action) == "table" and action.kind == "exec" and type(action.cmd) == "string" then
            local clean_cmd = action.cmd:gsub("[\t\r\n]+", " ")
            io.write(string.format("%s\t%s\n", tostring(combo), clean_cmd))
        end
    end,
}

local ok, setup = pcall(dofile, keybinds_path)
if ok and type(setup) == "function" then
    pcall(setup, ctx)
end
LUA
}

resolve_command_to_script() {
    local cmd="$1"
    local segment expanded token resolved

    # Split compound shell commands (&&, ||, ;) and inspect executable tokens
    while IFS= read -r segment; do
        segment="$(printf '%s' "$segment" | sed 's/^[[:space:]]*//')"
        [[ -z "$segment" ]] && continue
        token="${segment%%[[:space:]]*}"
        token="${token#\"}"
        token="${token%\"}"
        token="${token#\'}"
        token="${token%\'}"
        [[ -z "$token" ]] && continue

        expanded="${token/#\~/$HOME}"
        expanded="${expanded/\$HOME/$HOME}"

        if [[ "$expanded" == */* ]]; then
            if [[ -e "$expanded" ]]; then
                resolved="$(readlink -f "$expanded" 2>/dev/null || true)"
                if [[ "$resolved" == "$SCRIPTS_ROOT"/* ]]; then
                    printf 'MATCH\t%s\n' "${resolved#"$SCRIPTS_ROOT"/}"
                    return 0
                fi
            elif [[ "$expanded" == "$HOME/.local/bin/"* || "$expanded" == "$HOME/.config/hypr/scripts/"* || "$expanded" == "$SCRIPTS_ROOT/"* ]]; then
                printf 'BROKEN\t%s\n' "$token"
                return 0
            fi
        else
            local bin_candidate="$HOME/.local/bin/$expanded"
            if [[ -e "$bin_candidate" ]]; then
                resolved="$(readlink -f "$bin_candidate" 2>/dev/null || true)"
                if [[ "$resolved" == "$SCRIPTS_ROOT"/* ]]; then
                    printf 'MATCH\t%s\n' "${resolved#"$SCRIPTS_ROOT"/}"
                    return 0
                fi
            fi
        fi
    done < <(printf '%s\n' "$cmd" | sed -E 's/[[:space:]]*(&&|\|\||;)[[:space:]]*/\n/g')

    return 1
}

build_keybinds_cache() {
    ensure_dir "$CACHE_DIR"
    local tmp="${KEYBINDS_CACHE}.tmp.$$"
    : > "$tmp"

    local hypr_live=0
    local -A live_exec_map=()
    local -a direct_execs=()

    if command -v hyprctl >/dev/null 2>&1 && command -v jq >/dev/null 2>&1; then
        local binds_json=""
        if binds_json="$(hyprctl binds -j 2>/dev/null)" && [[ -n "$binds_json" && "$binds_json" == "["* ]]; then
            hypr_live=1
            local modmask key dispatcher arg
            while IFS=$'\t' read -r modmask key dispatcher arg; do
                case "$dispatcher" in
                    "HL.Dispatcher(exec_cmd)")
                        live_exec_map["${modmask}:${key,,}"]=1
                        ;;
                    exec|execr)
                        direct_execs+=("$(modmask_to_label "$modmask" "$key")"$'\t'"$arg")
                        ;;
                esac
            done < <(
                printf '%s' "$binds_json" \
                    | jq -r '.[] | "\(.modmask)\t\(.key)\t\(.dispatcher)\t\(.arg)"' 2>/dev/null || true
            )
        fi
    fi

    # 1. Direct exec/execr binds from live hyprctl
    local entry combo cmd match_line kind target
    for entry in "${direct_execs[@]}"; do
        combo="${entry%%$'\t'*}"
        cmd="${entry#*$'\t'}"
        if match_line="$(resolve_command_to_script "$cmd")"; then
            kind="${match_line%%$'\t'*}"
            target="${match_line#*$'\t'}"
            if [[ "$kind" == "MATCH" ]]; then
                printf 'LIVE\t%s\t%s\t%s\n' "$combo" "$target" "$cmd" >> "$tmp"
            else
                printf 'BROKEN\t%s\t%s\t%s\n' "$combo" "$target" "$cmd" >> "$tmp"
            fi
        fi
    done

    # 2. HyprLua exec_cmd binds cross-referenced against live hyprctl binds
    local live_key status
    while IFS=$'\t' read -r combo cmd; do
        [[ -z "$combo" ]] && continue
        if match_line="$(resolve_command_to_script "$cmd")"; then
            kind="${match_line%%$'\t'*}"
            target="${match_line#*$'\t'}"
            live_key="$(combo_to_live_key "$combo")"
            if (( hypr_live )); then
                if [[ -n "${live_exec_map[$live_key]:-}" ]]; then
                    status="$([[ "$kind" == "MATCH" ]] && printf 'LIVE' || printf 'BROKEN')"
                else
                    status="CONFIG"
                fi
            else
                status="$([[ "$kind" == "MATCH" ]] && printf 'CONFIG' || printf 'BROKEN')"
            fi
            printf '%s\t%s\t%s\t%s\n' "$status" "$combo" "$target" "$cmd" >> "$tmp"
        fi
    done < <(extract_hyprlua_exec_binds)

    mv "$tmp" "$KEYBINDS_CACHE"
}

ensure_keybinds_cache() {
    local force="${1:-0}"
    if (( force )) || ! cache_is_fresh "$KEYBINDS_CACHE"; then
        build_keybinds_cache
    fi
}

# ─────────────────────────────────────────────────────────────────────────────
# Inter-Script Dependency Scanner
# ─────────────────────────────────────────────────────────────────────────────

build_deps_cache() {
    ensure_dir "$CACHE_DIR"
    local tmp="${DEPS_CACHE}.tmp.$$"
    local map_file="${CACHE_DIR}/targets.tmp.$$"
    : > "$map_file"

    # Build token -> canonical relative path table for all scripts + lib/*.sh
    local file rel name resolved link_name
    local -a all_files=()

    while IFS= read -r file; do
        is_script_file "$file" || continue
        rel="${file#"$SCRIPTS_ROOT"/}"
        name="$(basename "$file")"
        all_files+=("$file")
        printf '%s\t%s\t%s\n' "$rel" "$rel" "path" >> "$map_file"
        case "$name" in
            update|remote|install.sh|config.sh|toggle.sh|lock.sh|power.sh|monitor.sh)
                printf '%s\t%s\t%s\n' "/${name}" "$rel" "path" >> "$map_file"
                ;;
            *)
                printf '%s\t%s\t%s\n' "$name" "$rel" "word" >> "$map_file"
                ;;
        esac
    done < <(
        find "$SCRIPTS_ROOT" -maxdepth 2 -type f \
            ! -path '*/.*' \
            ! -path "$SCRIPTS_ROOT/archive/*" \
            ! -path "$SCRIPTS_ROOT/lib/*" \
            ! -path '*/__pycache__/*' \
            ! -name '*.md' ! -name '*.txt' ! -name '*.zip' \
            ! -name '*.bak' ! -name '*.pyc' ! -name '*.json' ! -name '*.conf' \
            | sort
    )

    # Add shared libraries
    for file in "$SCRIPTS_ROOT"/lib/*.sh; do
        [[ -f "$file" ]] || continue
        rel="${file#"$SCRIPTS_ROOT"/}"
        printf '%s\t%s\t%s\n' "$rel" "$rel" "path" >> "$map_file"
    done

    # Add ~/.local/bin symlink aliases pointing into SCRIPTS_ROOT (e.g. perf-toggle -> system/perf-toggle.sh)
    if [[ -d "$HOME/.local/bin" ]]; then
        while IFS= read -r file; do
            resolved="$(readlink -f "$file" 2>/dev/null || true)"
            [[ "$resolved" == "$SCRIPTS_ROOT"/* ]] || continue
            rel="${resolved#"$SCRIPTS_ROOT"/}"
            link_name="$(basename "$file")"
            case "$link_name" in
                update|remote|install.sh|config.sh|toggle.sh|lock.sh|power.sh|monitor.sh) continue ;;
            esac
            printf '%s\t%s\t%s\n' "$link_name" "$rel" "word" >> "$map_file"
        done < <(find "$HOME/.local/bin" -maxdepth 1 -type l 2>/dev/null || true)
    fi

    # Single fast awk pass over all active scripts
    awk -v root="$SCRIPTS_ROOT/" '
        FNR == NR {
            tok = $1; target = $2; mode = $3
            if (tok != "" && target != "") {
                n++
                tokens[n] = tok
                targets[n] = target
                modes[n] = mode
            }
            next
        }
        FNR == 1 {
            caller = FILENAME
            sub("^" root, "", caller)
        }
        /^[[:space:]]*(#|\/\/)/ { next }
        {
            line = $0
            for (i = 1; i <= n; i++) {
                t = targets[i]
                if (t == caller) continue
                key = caller "\t" t
                if (seen[key]) continue
                tok = tokens[i]
                idx = index(line, tok)
                if (idx == 0) continue
                if (modes[i] == "path") {
                    seen[key] = 1
                    print key
                } else {
                    before = (idx > 1) ? substr(line, idx - 1, 1) : " "
                    after = substr(line, idx + length(tok), 1)
                    if (before !~ /[A-Za-z0-9_.-]/ && after !~ /[A-Za-z0-9_.-]/) {
                        seen[key] = 1
                        print key
                    }
                }
            }
        }
    ' "$map_file" "${all_files[@]}" | LC_ALL=C sort -u > "$tmp"

    rm -f "$map_file"
    mv "$tmp" "$DEPS_CACHE"
}

ensure_deps_cache() {
    local force="${1:-0}"
    if (( force )) || ! cache_is_fresh "$DEPS_CACHE"; then
        build_deps_cache
    fi
}

# ─────────────────────────────────────────────────────────────────────────────
# Reports (-l, -k, -d) & Preview (-p)
# ─────────────────────────────────────────────────────────────────────────────

format_menu_entries() {
    local -A bound_scripts=()
    if [[ -f "$KEYBINDS_CACHE" ]]; then
        local st combo target cmd
        while IFS=$'\t' read -r st combo target cmd; do
            [[ "$st" == "LIVE" ]] && bound_scripts["$target"]=1
        done < "$KEYBINDS_CACHE"
    fi

    local cat name purpose file icon color rel badge
    while IFS=$'\t' read -r cat name purpose file; do
        rel="${file#"$SCRIPTS_ROOT"/}"
        icon="$(category_icon "$cat")"
        color="$(category_color "$cat")"
        if [[ -n "${bound_scripts[$rel]:-}" ]]; then
            badge="${LIGHT_MAGENTA}󰌌${RESET} "
        else
            badge="  "
        fi
        printf "%b%s %-9s%b %b${BOLD}%-28s${RESET} ${DIM}%s${RESET}\t%s\n" \
            "$color" "$icon" "$cat" "$RESET" "$badge" "$name" "$purpose" "$file"
    done
}

list_scripts() {
    local current_cat=""
    local count=0
    local cat name purpose file icon color

    print_groot_logo

    while IFS=$'\t' read -r cat name purpose file; do
        if [[ "$cat" != "$current_cat" ]]; then
            icon="$(category_icon "$cat")"
            color="$(category_color "$cat")"
            printf "\n%b%s  %s%b\n" "${BOLD}${color}" "$icon" "${cat^^}" "$RESET"
            printf "${DIM}────────────────────────────────────────────────────────${RESET}\n"
            current_cat="$cat"
        fi
        printf "  ${BOLD}%-30s${RESET} ${DIM}%s${RESET}\n" "$name" "$purpose"
        ((count += 1))
    done < <(discover_scripts)

    printf '\n'
    print_info "Total scripts: ${count}"
}

print_keybinds_report() {
    ensure_keybinds_cache 1
    print_groot_logo
    printf "\n${LIGHT_MAGENTA}${BOLD}󰌌  LIVE HYPRLAND KEYBINDS → SCRIPTS${RESET}\n"
    printf "${DIM}────────────────────────────────────────────────────────────────────────${RESET}\n"

    local live_count=0 broken_count=0 config_count=0
    local st combo target cmd

    while IFS=$'\t' read -r st combo target cmd; do
        case "$st" in
            LIVE)
                printf "  ${SUCCESS}● LIVE  ${RESET} ${LIGHT_CYAN}%-22s${RESET} ${BOLD}%-28s${RESET} ${DIM}%s${RESET}\n" \
                    "$combo" "$target" "$cmd"
                ((live_count += 1))
                ;;
            CONFIG)
                printf "  ${WARN}○ CONF  ${RESET} ${LIGHT_CYAN}%-22s${RESET} ${BOLD}%-28s${RESET} ${DIM}%s${RESET}\n" \
                    "$combo" "$target" "$cmd"
                ((config_count += 1))
                ;;
            BROKEN)
                printf "  ${ERROR}✗ BROKEN${RESET} ${LIGHT_CYAN}%-22s${RESET} ${ERROR}%-28s${RESET} ${DIM}%s${RESET}\n" \
                    "$combo" "$target" "$cmd"
                ((broken_count += 1))
                ;;
        esac
    done < "$KEYBINDS_CACHE"

    printf '\n'
    print_info "Live matched: ${live_count} | Config-only: ${config_count} | Broken: ${broken_count}"
}

print_deps_report() {
    ensure_deps_cache 1
    print_groot_logo

    printf "\n${LIGHT_CYAN}${BOLD}󰌹  INTER-SCRIPT DEPENDENCIES (Calls / Sources)${RESET}\n"
    printf "${DIM}────────────────────────────────────────────────────────────────────────${RESET}\n"

    local current="" caller target script_edges=0 lib_edges=0
    while IFS=$'\t' read -r caller target; do
        if [[ "$caller" != "$current" ]]; then
            printf "\n  ${BOLD}${LIGHT_WHITE}%s${RESET}\n" "$caller"
            current="$caller"
        fi
        if [[ "$target" == lib/* ]]; then
            printf "    ${DIM}└─${RESET} ${CYAN}%s${RESET} ${DIM}(lib)${RESET}\n" "$target"
            ((lib_edges += 1))
        else
            printf "    ${DIM}└─${RESET} ${LIGHT_GREEN}%s${RESET}\n" "$target"
            ((script_edges += 1))
        fi
    done < "$DEPS_CACHE"

    printf "\n${LIGHT_MAGENTA}${BOLD}󰌷  MOST REFERENCED (Used by other scripts)${RESET}\n"
    printf "${DIM}────────────────────────────────────────────────────────────────────────${RESET}\n"
    awk -F'\t' '{ counts[$2]++; callers[$2] = (callers[$2] ? callers[$2] ", " : "") $1 }
        END { for (t in counts) printf "%d\t%s\t%s\n", counts[t], t, callers[t] }' "$DEPS_CACHE" \
        | sort -rn -k1,1 \
        | while IFS=$'\t' read -r cnt target callers; do
            printf "  ${YELLOW}%2dx${RESET} ${BOLD}%-28s${RESET} ${DIM}← %s${RESET}\n" "$cnt" "$target" "$callers"
        done

    printf '\n'
    print_info "Script-to-script edges: ${script_edges} | Library sources: ${lib_edges}"
}

render_source_preview() {
    local target="$1"
    local file="$target"

    if [[ ! -f "$file" && -f "${SCRIPTS_ROOT}/${target}" ]]; then
        file="${SCRIPTS_ROOT}/${target}"
    fi

    if [[ ! -f "$file" ]]; then
        print_error "Script not found: ${target}"
        return 1
    fi

    if command -v bat >/dev/null 2>&1; then
        bat --color=always --style=numbers --paging=never "$file" 2>/dev/null
    else
        nl -ba "$file"
    fi
}

render_code_snippet() {
    local file="$1"
    local name="$2"
    local snippet

    snippet="$(awk '
        NR == 1 { print; next }
        /^#[[:space:]]*[▄█▒░▀▓]/ { next }
        { print; shown++ }
        shown >= 20 { exit }
    ' "$file")"

    if command -v bat >/dev/null 2>&1; then
        printf '%s\n' "$snippet" \
            | bat --color=always --style=plain --file-name="$name" --paging=never 2>/dev/null \
            | sed 's/^/  /'
    else
        printf '%s\n' "$snippet" | sed 's/^/  /'
    fi
}

render_preview() {
    local target="$1"
    local file="$target"

    if [[ ! -f "$file" && -f "${SCRIPTS_ROOT}/${target}" ]]; then
        file="${SCRIPTS_ROOT}/${target}"
    fi

    if [[ ! -f "$file" ]]; then
        print_error "Script not found: ${target}"
        return 1
    fi

    ensure_keybinds_cache 0
    ensure_deps_cache 0

    local rel cat icon color name purpose deps exec_badge help_badge usage_text
    rel="${file#"$SCRIPTS_ROOT"/}"
    cat="$(script_category "$rel")"
    icon="$(category_icon "$cat")"
    color="$(category_color "$cat")"
    name="$(basename "$file")"
    purpose="$(extract_header_field "$file" "Purpose")"
    [[ -z "$purpose" ]] && purpose="$(extract_header_field "$file" "Description")"
    [[ -z "$purpose" ]] && purpose="(no description)"
    deps="$(extract_header_field "$file" "Dependencies")"
    [[ -z "$deps" ]] && deps="none listed"

    if [[ -x "$file" ]]; then
        exec_badge="${SUCCESS}✓ executable${RESET}"
    else
        exec_badge="${WARN}⚠ not +x${RESET}"
    fi

    if supports_help_flag "$file"; then
        help_badge="${LIGHT_CYAN}󰋖 supports -h${RESET}"
    else
        help_badge="${DIM}󰋖 no -h detected${RESET}"
    fi

    printf "%b%s  %s%b  %b[%s]%b\n" \
        "${BOLD}${LIGHT_WHITE}" "$icon" "$name" "$RESET" "$color" "$cat" "$RESET"
    printf "${DIM}%s${RESET}\n" "$rel"
    printf "%b  ${DIM}│${RESET}  %b\n" "$exec_badge" "$help_badge"
    printf "${DIM}────────────────────────────────────────────────────────${RESET}\n\n"

    printf "${LIGHT_CYAN}${BOLD}󰋼  Purpose${RESET}\n"
    printf "  %s\n\n" "$purpose"

    # Live Hyprland keybinds for this script
    local kb_matches=""
    if [[ -f "$KEYBINDS_CACHE" ]]; then
        kb_matches="$(awk -F'\t' -v rel="$rel" '$3 == rel && ($1 == "LIVE" || $1 == "CONFIG") { print $1 "\t" $2 "\t" $4 }' "$KEYBINDS_CACHE")"
    fi
    if [[ -n "$kb_matches" ]]; then
        printf "${LIGHT_MAGENTA}${BOLD}󰌌  Hyprland Keybinds${RESET}\n"
        local st combo cmd
        while IFS=$'\t' read -r st combo cmd; do
            if [[ "$st" == "LIVE" ]]; then
                printf "  ${SUCCESS}●${RESET} ${BOLD}%-20s${RESET} ${DIM}%s${RESET}\n" "$combo" "$cmd"
            else
                printf "  ${WARN}○${RESET} ${BOLD}%-20s${RESET} ${DIM}%s${RESET}\n" "$combo" "$cmd"
            fi
        done <<< "$kb_matches"
        printf '\n'
    fi

    # Inter-script dependencies (Uses / Used by)
    local uses_list="" used_by_list=""
    if [[ -f "$DEPS_CACHE" ]]; then
        uses_list="$(awk -F'\t' -v rel="$rel" '$1 == rel { print $2 }' "$DEPS_CACHE")"
        used_by_list="$(awk -F'\t' -v rel="$rel" '$2 == rel { print $1 }' "$DEPS_CACHE")"
    fi
    if [[ -n "$uses_list" || -n "$used_by_list" ]]; then
        printf "${LIGHT_GREEN}${BOLD}󰌹  Inter-Script Dependencies${RESET}\n"
        if [[ -n "$uses_list" ]]; then
            printf "  ${DIM}Uses:${RESET}    %s\n" "$(printf '%s\n' "$uses_list" | awk 'NR>1{printf ", "} {printf "%s", $0}')"
        fi
        if [[ -n "$used_by_list" ]]; then
            printf "  ${DIM}Used by:${RESET} %s\n" "$(printf '%s\n' "$used_by_list" | awk 'NR>1{printf ", "} {printf "%s", $0}')"
        fi
        printf '\n'
    fi

    printf "${LIGHT_BLUE}${BOLD}󰏗  Dependencies${RESET}\n"
    printf "  %s\n\n" "$deps"

    printf "${LIGHT_MAGENTA}${BOLD}󰘳  Basic Usage${RESET}\n"
    if usage_text="$(extract_usage_block "$file")"; then
        printf '%s\n' "$usage_text" | sed 's/^/  /'
    else
        printf "  ${DIM}No Usage header or usage() block found.${RESET}\n"
        printf "  Run directly: ${CYAN}%s${RESET}\n" "$rel"
    fi

    printf "\n${YELLOW}${BOLD}󰈙  Code Preview${RESET}\n"
    render_code_snippet "$file" "$name"
}

# ─────────────────────────────────────────────────────────────────────────────
# Execution & Interactive Menu
# ─────────────────────────────────────────────────────────────────────────────

execute_script() {
    local file="$1"
    shift || true

    local rc=0
    local rel="${file#"$SCRIPTS_ROOT"/}"

    printf '\n'
    print_header "Running: ${rel} $*"
    printf '\n'

    if [[ -x "$file" ]]; then
        "$file" "$@" || rc=$?
    else
        local shebang=""
        IFS= read -r shebang < "$file" 2>/dev/null || true
        case "$shebang" in
            *python*) python3 "$file" "$@" || rc=$? ;;
            *node*)   node "$file" "$@" || rc=$? ;;
            *)        bash "$file" "$@" || rc=$? ;;
        esac
    fi

    printf '\n'
    if (( rc == 0 )); then
        print_success "Exited with status 0"
    else
        print_warn "Exited with status ${rc}"
    fi

    read -r -p "$(printf "${PROMPT}Press Enter to return to menu... ${RESET}")" _
}

pick_action() {
    local file="$1"
    local name rel cat icon action args_line
    local -a args=()

    name="$(basename "$file")"
    rel="${file#"$SCRIPTS_ROOT"/}"
    cat="$(script_category "$rel")"
    icon="$(category_icon "$cat")"

    while true; do
        action="$(
            printf '%s\n' \
                "  Run" \
                "󰘳  Run with arguments" \
                "󰋖  View help (-h)" \
                "󰈙  View source" \
                "󰏫  Edit" \
                "󰌍  Back" \
                "󰗼  Quit" \
            | PREVIEW_FILE="$file" FZF_DEFAULT_OPTS="" fzf \
                --color="$FZF_THEME_COLORS" \
                --pointer="❯" \
                --prompt="❯ " \
                --border=rounded \
                --border-label=" ${icon} ${name} " \
                --border-label-pos=3 \
                --header="Path: ${rel} · Ctrl-U/D: scroll preview" \
                --header-first \
                --layout=reverse \
                --height=85% \
                --no-sort \
                --bind="ctrl-u:preview-half-page-up,ctrl-d:preview-half-page-down" \
                --preview-window="right:68%:wrap:border-rounded" \
                --preview-label=" 󰈙 Preview " \
                --preview="case {} in *'View source'*|*Edit*) '${SELF_PATH}' -S \"\$PREVIEW_FILE\" ;; *) '${SELF_PATH}' -p \"\$PREVIEW_FILE\" ;; esac" \
            || true
        )"

        case "$action" in
            *Run)
                execute_script "$file"
                ;;
            *"Run with arguments")
                printf '\n'
                read -r -p "$(printf "${PROMPT}Arguments for %s: ${RESET}" "$name")" args_line || true
                if [[ -n "$args_line" ]]; then
                    read -r -a args <<< "$args_line"
                    execute_script "$file" "${args[@]}"
                else
                    execute_script "$file"
                fi
                ;;
            *"View help (-h)")
                if supports_help_flag "$file"; then
                    execute_script "$file" -h
                else
                    printf '\n'
                    print_warn "No -h/--help handler detected in ${name}."
                    if prompt_yes_no "Run '${name} -h' anyway?"; then
                        execute_script "$file" -h
                    fi
                fi
                ;;
            *"View source")
                if [[ -z "${PAGER:-}" ]] && command -v bat >/dev/null 2>&1; then
                    bat --paging=always "$file"
                else
                    "${PAGER:-less}" "$file"
                fi
                ;;
            *Edit)
                local editor="${EDITOR:-}"
                if [[ -z "$editor" ]]; then
                    if command -v nvim >/dev/null 2>&1; then
                        editor="nvim"
                    else
                        editor="vi"
                    fi
                fi
                "$editor" "$file"
                ;;
            *Back|"")
                return 0
                ;;
            *Quit)
                return 2
                ;;
        esac
    done
}

run_interactive_menu() {
    require_commands "fzf" "find" "awk" "sed" "sort"

    ensure_keybinds_cache 1
    ensure_deps_cache 1

    local entries count header label selection selected_file action_rc
    entries="$(discover_scripts | format_menu_entries)"

    if [[ -z "$entries" ]]; then
        die "No scripts found in ${SCRIPTS_ROOT}${FILTER_CATEGORY:+ (category: ${FILTER_CATEGORY})}"
    fi

    count="$(printf '%s\n' "$entries" | wc -l)"
    header="$(build_fzf_header "$count")"
    label="  Groot Scripts${FILTER_CATEGORY:+ · ${FILTER_CATEGORY}} "

    while true; do
        selection="$(
            printf '%s\n' "$entries" | FZF_DEFAULT_OPTS="" fzf \
                --ansi \
                --color="$FZF_THEME_COLORS" \
                --delimiter=$'\t' \
                --with-nth=1 \
                --pointer="❯" \
                --marker="✓" \
                --prompt="  " \
                --header="$header" \
                --header-first \
                --layout=reverse \
                --height=95% \
                --border=rounded \
                --border-label="$label" \
                --border-label-pos=3 \
                --bind="ctrl-/:toggle-preview" \
                --preview-window="right:52%:wrap:border-rounded" \
                --preview-label=" 󰋖 Script Info & Usage " \
                --preview="'${SELF_PATH}' -p {2}" \
            || true
        )"

        [[ -z "$selection" ]] && break

        selected_file="${selection##*$'\t'}"
        action_rc=0
        pick_action "$selected_file" || action_rc=$?
        if (( action_rc == 2 )); then
            break
        fi
    done
}

# ─────────────────────────────────────────────────────────────────────────────
# Main
# ─────────────────────────────────────────────────────────────────────────────

while getopts "hlkdc:p:S:v" opt; do
    case "$opt" in
        h)
            usage
            exit 0
            ;;
        l)
            LIST_ONLY=1
            ;;
        k)
            KEYBINDS_ONLY=1
            ;;
        d)
            DEPS_ONLY=1
            ;;
        c)
            FILTER_CATEGORY="$OPTARG"
            ;;
        p)
            PREVIEW_TARGET="$OPTARG"
            ;;
        S)
            SOURCE_TARGET="$OPTARG"
            ;;
        v)
            LOG_LEVEL="DEBUG"
            ;;
        *)
            usage >&2
            exit 1
            ;;
    esac
done

if [[ -n "$PREVIEW_TARGET" ]]; then
    render_preview "$PREVIEW_TARGET"
    exit 0
fi

if [[ -n "$SOURCE_TARGET" ]]; then
    render_source_preview "$SOURCE_TARGET"
    exit 0
fi

if (( KEYBINDS_ONLY )); then
    print_keybinds_report
    exit 0
fi

if (( DEPS_ONLY )); then
    print_deps_report
    exit 0
fi

if (( LIST_ONLY )); then
    list_scripts
    exit 0
fi

run_interactive_menu
