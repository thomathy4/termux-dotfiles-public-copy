#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

BACKUP="$HOME/backup-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BACKUP"

echo "[1/5] Stopping the unattended loop (auto-tasks)..."
tmux kill-session -t auto-tasks 2>/dev/null && echo "  stopped" || echo "  not running"

echo "[2/5] Backing up files before changes..."
for f in "$HOME/recreate-env.sh" "$HOME/.bashrc" "$HOME/.gemini/settings.json" "$HOME/.codex/config.toml"; do
    [ -f "$f" ] && cp "$f" "$BACKUP/" && echo "  saved $(basename "$f")"
done

echo "[3/5] Removing the unreviewed recreate script..."
rm -f "$HOME/recreate-env.sh"
echo "  removed ~/recreate-env.sh (backup kept in $BACKUP)"

echo "[4/5] Removing YOLO (-y) from any saved loop command..."
if [ -f "$HOME/autonomous-task-runner.sh" ]; then
    sed -i 's/ -y >> / >> /' "$HOME/autonomous-task-runner.sh"
    echo "  updated autonomous-task-runner.sh (no auto-approve)"
fi

echo "[5/5] Verifying key status and tmux sessions..."
if [ -f "$HOME/.env" ] && grep -q '^GEMINI_API_KEY=' "$HOME/.env"; then
    echo "  [OK] API key stored in ~/.env"
else
    echo "  [WARN] No API key in ~/.env. Run ~/fix-gemini-auth.sh first."
fi
tmux ls 2>/dev/null || echo "  no tmux sessions"

echo ""
echo "Done. Nothing was restarted. Review the backup in $BACKUP."
