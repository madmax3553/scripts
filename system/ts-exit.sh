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
# Script: ts-exit.sh
# Purpose: Toggle or manage the Tailscale exit node (default: igarchy)
# Dependencies: tailscale, jq (optional: curl, notify-send)
# Author: groot
# Modified: 2026-12-06

set -euo pipefail

source "/home/groot/projects/scripts/lib/colors.sh"
source "/home/groot/projects/scripts/lib/common.sh"

# ─────────────────────────────────────────────────────────────────────────────
# Configuration
# ─────────────────────────────────────────────────────────────────────────────

EXIT_NODE="${TS_EXIT_NODE:-igarchy}"
ALLOW_LAN="true"
TOGGLE_DNS=0
DRY_RUN=0
CHECK_IP=1
IPINFO_TIMEOUT=5

# ─────────────────────────────────────────────────────────────────────────────
# Functions
# ─────────────────────────────────────────────────────────────────────────────

usage() {
    cat <<EOF
Usage: $(basename "$0") [options] [on|off|toggle|status]

Manage your Tailscale exit node (default action: status).

Commands:
  on        Route internet traffic through the exit node (default: ${EXIT_NODE})
  off       Disable the exit node and return to direct internet
  toggle    Switch the exit node on if off, or off if on
  status    Show current exit node state and public IP (default)

Options:
  -e NODE   Override exit node name or IP (default: ${EXIT_NODE})
  -d        Also toggle Tailscale DNS (--accept-dns=true on, false off)
  -q        Skip public IP lookup (faster)
  -n        Dry run (show actions without making changes)
  -v        Enable debug logging
  -h        Show this help
EOF
}

get_status_json() {
    local json
    if ! json="$(tailscale status --json 2>&1)"; then
        log_error "Failed to query Tailscale status: ${json}"
        die "Failed to query Tailscale status: ${json}"
    fi
    printf '%s\n' "$json"
}

get_backend_state() {
    local status_json="$1"
    printf '%s\n' "$status_json" | jq -r '.BackendState // "Unknown"'
}

get_active_exit_node() {
    local status_json="$1"
    printf '%s\n' "$status_json" | jq -r '
        .ExitNodeStatus as $e
        | if $e == null then
            ""
          else
            ([(.Peer // {})[] | select(.ID == $e.ID) | .HostName][0] // $e.TailscaleIPs[0] // $e.ID)
          end
    '
}

get_exit_node_link_info() {
    local status_json="$1"
    printf '%s\n' "$status_json" | jq -r '
        .ExitNodeStatus as $e
        | if $e == null then
            ""
          else
            ([(.Peer // {})[] | select(.ID == $e.ID)][0]) as $p
            | if $p == null then
                "unknown"
              elif ($p.CurAddr // "") != "" then
                "direct (\($p.CurAddr))"
              elif ($p.Relay // "") != "" then
                "relayed via DERP (\($p.Relay))"
              else
                "idle"
              end
          end
    '
}

show_public_ip() {
    if (( ! CHECK_IP )); then
        return 0
    fi
    if ! command -v curl &>/dev/null; then
        log_debug "curl not found; skipping public IP check"
        return 0
    fi

    local resp formatted
    if ! resp="$(curl -fsS --max-time "$IPINFO_TIMEOUT" "https://ipinfo.io/json" 2>/dev/null)"; then
        print_warn "Could not fetch public IP (timed out or offline)"
        return 0
    fi

    if ! formatted="$(printf '%s\n' "$resp" | jq -r '
        (.ip // "unknown") as $ip
        | ([.city, .region, .country] | map(select(. != null and . != "")) | join(", ")) as $loc
        | (.org // "") as $org
        | $ip
          + (if $loc != "" then " (\($loc))" else "" end)
          + (if $org != "" then " — \($org)" else "" end)
    ' 2>/dev/null)"; then
        print_warn "Could not parse public IP response"
        return 0
    fi

    print_info "Public IP: ${formatted}"
}

send_notification() {
    local title="$1"
    local body="$2"
    if command -v notify-send &>/dev/null && [[ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]]; then
        notify-send "$title" "$body" -i network-vpn 2>/dev/null || true
    fi
}

cmd_status() {
    local status_json backend_state active link_info
    status_json="$(get_status_json)"
    backend_state="$(get_backend_state "$status_json")"
    active="$(get_active_exit_node "$status_json")"

    print_header "Tailscale Exit Node"
    if [[ "$backend_state" != "Running" ]]; then
        print_warn "Tailscale state: ${backend_state}"
    fi
    if [[ -n "$active" ]]; then
        link_info="$(get_exit_node_link_info "$status_json")"
        print_success "Exit node: ON (${active})"
        print_info "Connection: ${link_info}"
    else
        print_info "Exit node: OFF (direct internet)"
    fi
    show_public_ip
}

cmd_on() {
    local args=(
        "--exit-node=${EXIT_NODE}"
        "--exit-node-allow-lan-access=${ALLOW_LAN}"
    )
    if (( TOGGLE_DNS )); then
        args+=("--accept-dns=true")
    fi

    log_info "Enabling Tailscale exit node: ${EXIT_NODE}"
    if (( DRY_RUN )); then
        print_info "[dry-run] Would run: tailscale set ${args[*]}"
        return 0
    fi

    if ! tailscale set "${args[@]}"; then
        log_error "Failed to enable exit node: ${EXIT_NODE}"
        die "Failed to enable exit node: ${EXIT_NODE}"
    fi

    print_success "Exit node enabled: ${EXIT_NODE} (LAN access: ${ALLOW_LAN})"
    show_public_ip
    send_notification "Tailscale Exit Node" "Connected via ${EXIT_NODE}"
    log_success "Enabled exit node: ${EXIT_NODE}"
}

cmd_off() {
    local args=("--exit-node=")
    if (( TOGGLE_DNS )); then
        args+=("--accept-dns=false")
    fi

    log_info "Disabling Tailscale exit node"
    if (( DRY_RUN )); then
        print_info "[dry-run] Would run: tailscale set ${args[*]}"
        return 0
    fi

    if ! tailscale set "${args[@]}"; then
        log_error "Failed to disable exit node"
        die "Failed to disable exit node"
    fi

    print_success "Exit node disabled (back to direct internet)"
    show_public_ip
    send_notification "Tailscale Exit Node" "Disconnected (direct internet)"
    log_success "Disabled exit node"
}

cmd_toggle() {
    local status_json active
    status_json="$(get_status_json)"
    active="$(get_active_exit_node "$status_json")"

    if [[ -n "$active" ]]; then
        print_info "Currently routed through ${active} — turning OFF"
        cmd_off
    else
        print_info "Exit node is off — turning ON (${EXIT_NODE})"
        cmd_on
    fi
}

# ─────────────────────────────────────────────────────────────────────────────
# Main
# ─────────────────────────────────────────────────────────────────────────────

POSITIONAL=()
while (( $# > 0 )); do
    if [[ "$1" == "--" ]]; then
        shift
        POSITIONAL+=("$@")
        break
    elif [[ "$1" == "--help" ]]; then
        usage
        exit 0
    elif [[ "$1" == -* && "$1" != "-" ]]; then
        OPTIND=1
        while getopts "e:dqnvh" opt; do
            case "$opt" in
                e)
                    EXIT_NODE="$OPTARG"
                    ;;
                d)
                    TOGGLE_DNS=1
                    ;;
                q)
                    CHECK_IP=0
                    ;;
                n)
                    DRY_RUN=1
                    ;;
                v)
                    LOG_LEVEL="DEBUG"
                    ;;
                h)
                    usage
                    exit 0
                    ;;
                *)
                    usage >&2
                    exit 1
                    ;;
            esac
        done
        shift $((OPTIND - 1))
    else
        POSITIONAL+=("$1")
        shift
    fi
done

if (( ${#POSITIONAL[@]} > 1 )); then
    print_error "Unexpected extra arguments: ${POSITIONAL[*]:1}"
    usage >&2
    exit 1
fi

ACTION="${POSITIONAL[0]:-status}"

require_commands "tailscale" "jq"

case "$ACTION" in
    on|up|enable)
        cmd_on
        ;;
    off|down|disable)
        cmd_off
        ;;
    toggle|t)
        cmd_toggle
        ;;
    status|st)
        cmd_status
        ;;
    *)
        print_error "Unknown command: ${ACTION}"
        usage >&2
        exit 1
        ;;
esac
