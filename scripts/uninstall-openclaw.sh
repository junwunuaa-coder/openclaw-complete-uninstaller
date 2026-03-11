#!/usr/bin/env bash
set -euo pipefail

# OpenClaw complete uninstaller (macOS/Linux)
# Inspired by official docs: openclaw uninstall + manual service cleanup.

DRY_RUN=0
YES=0
REMOVE_WORKSPACE=0
REMOVE_APP=1
REMOVE_ALL_PROFILES=1
STATE_BASE="$HOME"

usage() {
  cat <<'EOF'
Usage: uninstall-openclaw.sh [options]

Options:
  --yes                 Non-interactive: do not prompt
  --dry-run             Print actions only, do not execute
  --remove-workspace    Also remove ~/.openclaw/workspace
  --keep-app            Keep /Applications/OpenClaw.app (macOS)
  --no-all-profiles     Do not remove ~/.openclaw-* profile dirs
  --help                Show this help
EOF
}

log() { printf '%s\n' "$*"; }
run() {
  if [[ "$DRY_RUN" -eq 1 ]]; then
    log "[dry-run] $*"
  else
    eval "$@"
  fi
}

command_exists() { command -v "$1" >/dev/null 2>&1; }

for arg in "$@"; do
  case "$arg" in
    --yes) YES=1 ;;
    --dry-run) DRY_RUN=1 ;;
    --remove-workspace) REMOVE_WORKSPACE=1 ;;
    --keep-app) REMOVE_APP=0 ;;
    --no-all-profiles) REMOVE_ALL_PROFILES=0 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "Unknown option: $arg"; usage; exit 1 ;;
  esac
done

if [[ "$YES" -ne 1 ]]; then
  cat <<'WARN'
WARNING: This will remove OpenClaw CLI/services/state and may delete your workspace.
Proceed? [y/N]
WARN
  read -r ans
  [[ "$ans" =~ ^[Yy]$ ]] || { echo "Aborted."; exit 1; }
fi

OS="$(uname -s || true)"
log "[info] OS: $OS"

# 1) Use built-in uninstaller when available
if command_exists openclaw; then
  log "[step] Running built-in uninstaller"
  run "openclaw uninstall --all --yes --non-interactive || true"
  run "openclaw gateway stop || true"
  run "openclaw gateway uninstall || true"
else
  log "[info] openclaw CLI not found; skipping built-in uninstall"
fi

# 2) Manual service cleanup
if [[ "$OS" == "Darwin" ]]; then
  log "[step] Cleaning launchd services"
  run "launchctl bootout gui/\$UID/ai.openclaw.gateway || true"
  run "launchctl bootout gui/\$UID/com.openclaw.gateway || true"
  run "rm -f ~/Library/LaunchAgents/ai.openclaw.gateway.plist"
  run "rm -f ~/Library/LaunchAgents/com.openclaw.gateway.plist"
  if [[ "$REMOVE_ALL_PROFILES" -eq 1 ]]; then
    run "find ~/Library/LaunchAgents -maxdepth 1 -type f \( -name 'ai.openclaw.*.plist' -o -name 'com.openclaw.*.plist' \) -print -delete 2>/dev/null || true"
  fi
elif [[ "$OS" == "Linux" ]]; then
  log "[step] Cleaning systemd user services"
  run "systemctl --user disable --now openclaw-gateway.service || true"
  run "rm -f ~/.config/systemd/user/openclaw-gateway.service"
  if [[ "$REMOVE_ALL_PROFILES" -eq 1 ]]; then
    run "find ~/.config/systemd/user -maxdepth 1 -type f -name 'openclaw-gateway-*.service' -print -delete 2>/dev/null || true"
  fi
  run "systemctl --user daemon-reload || true"
fi

# 3) Kill leftover processes best-effort
log "[step] Killing leftover processes (best effort)"
run "pkill -f 'openclaw.*gateway' || true"
run "pkill -f '/openclaw ' || true"

# 4) Remove state/config dirs
log "[step] Removing state directories"
run "rm -rf ~/.openclaw"
if [[ "$REMOVE_ALL_PROFILES" -eq 1 ]]; then
  run "find ~ -maxdepth 1 -type d -name '.openclaw-*' -print -exec rm -rf {} + 2>/dev/null || true"
fi

# 5) Remove CLI package installs
log "[step] Removing global CLI packages (npm/pnpm/bun)"
if command_exists npm; then run "npm rm -g openclaw || true"; fi
if command_exists pnpm; then run "pnpm remove -g openclaw || true"; fi
if command_exists bun; then run "bun remove -g openclaw || true"; fi

# 6) Optional workspace removal
if [[ "$REMOVE_WORKSPACE" -eq 1 ]]; then
  log "[step] Removing workspace"
  run "rm -rf ~/.openclaw/workspace"
fi

# 7) Optional macOS app removal
if [[ "$OS" == "Darwin" && "$REMOVE_APP" -eq 1 ]]; then
  log "[step] Removing macOS app bundle"
  run "rm -rf /Applications/OpenClaw.app"
fi

log "[done] OpenClaw uninstall routine finished."
