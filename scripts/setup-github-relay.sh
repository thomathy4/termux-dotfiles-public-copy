#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

REPO_SLUG="thomathy4/termux-relay"
REPO_DIR="$HOME/projects/termux-relay"
LOG_FILE="$HOME/projects/termux-relay.log"

echo "[1/4] Provisioning private GitHub relay repository ($REPO_SLUG)..."
mkdir -p "$HOME/projects"

if [ ! -d "$REPO_DIR/.git" ]; then
    if gh repo view "$REPO_SLUG" >/dev/null 2>&1; then
        git clone "git@github.com:${REPO_SLUG}.git" "$REPO_DIR"
    else
        mkdir -p "$REPO_DIR"
        cd "$REPO_DIR"
        git init -b main
        cat << 'INIT_EOF' > "$REPO_DIR/run.sh"
#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail
echo "Relay heartbeat: $(uname -m) verified at $(date -Iseconds)"
INIT_EOF
        chmod +x "$REPO_DIR/run.sh"
        git add run.sh
        git commit -m "Initialize Termux relay runner"
        gh repo create "$REPO_SLUG" --private --source="$REPO_DIR" --remote=origin --push
    fi
fi

git -C "$REPO_DIR" remote set-url origin "git@github.com:${REPO_SLUG}.git"

echo "[2/4] Creating background polling and execution script (~/github-runner.sh)..."
cat << 'RUNNER_EOF' > ~/github-runner.sh
#!/data/data/com.termux/files/usr/bin/bash
set -u

REPO_DIR="$HOME/projects/termux-relay"
LOG_FILE="$HOME/projects/termux-relay.log"
STATE_FILE="$HOME/projects/.termux-relay-last-commit"
POLL_SECONDS=20

termux-wake-lock 2>/dev/null || true
cd "$REPO_DIR" || exit 1

echo "[$(date -Iseconds)] Watcher started for $REPO_DIR (interval: ${POLL_SECONDS}s)" >> "$LOG_FILE"

while true; do
    if git fetch origin main --quiet 2>> "$LOG_FILE"; then
        REMOTE_HASH=$(git rev-parse origin/main 2>/dev/null || echo "")
        LAST_HASH=$(cat "$STATE_FILE" 2>/dev/null || echo "")

        if [ -n "$REMOTE_HASH" ] && [ "$REMOTE_HASH" != "$LAST_HASH" ]; then
            echo "[$(date -Iseconds)] New commit detected: $REMOTE_HASH" >> "$LOG_FILE"
            git reset --hard origin/main --quiet >> "$LOG_FILE" 2>&1

            if [ -f "$REPO_DIR/run.sh" ]; then
                chmod +x "$REPO_DIR/run.sh"
                echo "[$(date -Iseconds)] Executing run.sh..." >> "$LOG_FILE"
                if timeout 300 bash "$REPO_DIR/run.sh" >> "$LOG_FILE" 2>&1; then
                    echo "[$(date -Iseconds)] Completed successfully." >> "$LOG_FILE"
                else
                    EXIT_CODE=$?
                    echo "[$(date -Iseconds)] Failed with exit code $EXIT_CODE." >> "$LOG_FILE"
                fi
            else
                echo "[$(date -Iseconds)] No run.sh found in commit; skipping execution." >> "$LOG_FILE"
            fi

            echo "$REMOTE_HASH" > "$STATE_FILE"
        fi
    else
        echo "[$(date -Iseconds)] Network or SSH fetch warning; retrying in ${POLL_SECONDS}s." >> "$LOG_FILE"
    fi

    sleep "$POLL_SECONDS"
done
RUNNER_EOF
chmod +x ~/github-runner.sh

echo "[3/4] Adding relay watcher to device boot script..."
mkdir -p ~/.termux/boot
touch ~/.termux/boot/start-services
chmod +x ~/.termux/boot/start-services
sed -i '/# >>> github-relay-boot >>>/,/# <<< github-relay-boot <<</d' ~/.termux/boot/start-services
cat << 'BOOT_EOF' >> ~/.termux/boot/start-services
# >>> github-relay-boot >>>
tmux has-session -t github-relay 2>/dev/null || tmux new-session -d -s github-relay "$HOME/github-runner.sh"
# <<< github-relay-boot <<<
BOOT_EOF

echo "[4/4] Starting background watcher session in tmux..."
tmux kill-session -t github-relay 2>/dev/null || true
tmux new-session -d -s github-relay "$HOME/github-runner.sh"
sleep 2

echo ""
echo "=== RELAY STATUS ==="
tail -n 10 "$LOG_FILE" 2>/dev/null || echo "Initializing log..."
