#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

# Prevent Android power management from suspending the background session
termux-wake-lock 2>/dev/null || true

SESSION="codex-host"
if ! tmux has-session -t "$SESSION" 2>/dev/null; then
    tmux new-session -d -s "$SESSION" -c "$HOME/projects"
fi

echo "Starting background remote-control service..."
codex remote-control start || true

echo "Generating temporary mobile pairing code..."
codex remote-control pair
