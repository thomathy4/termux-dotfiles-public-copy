#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

SUP="$HOME/ensure-services.sh"
RUNNER="$HOME/autonomous-task-runner.sh"

echo "[1/4] Stopping the auto-tasks session..."
tmux kill-session -t auto-tasks 2>/dev/null && echo "  stopped" || echo "  not running"

echo "[2/4] Backing up ensure-services.sh..."
cp "$SUP" "$SUP.bak-$(date +%Y%m%d-%H%M%S)"

echo "[3/4] Removing the auto-tasks line from ensure-services.sh..."
sed -i '/auto-tasks/d' "$SUP"
if grep -q 'auto-tasks' "$SUP"; then
    echo "  [FAIL] auto-tasks still present. Check the file manually."
    exit 1
fi
echo "  removed"

echo "[4/4] Making the runner unable to start the loop unattended..."
if [ -f "$RUNNER" ]; then
    chmod -x "$RUNNER"
    echo "  runner made non-executable (run it manually with: bash ~/autonomous-task-runner.sh)"
fi

echo ""
echo "Verify:"
tmux ls 2>/dev/null || echo "  no tmux sessions"
