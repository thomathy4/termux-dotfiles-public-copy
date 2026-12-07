#!/data/data/com.termux/files/usr/bin/bash
set -e

mkdir -p "$HOME/projects"
touch "$HOME/projects/autonomous-work.log" "$HOME/projects/offline-drafts.md"

cat << 'RUNNER' > "$HOME/autonomous-task-runner.sh"
#!/data/data/com.termux/files/usr/bin/bash
set -u

PROJ="$HOME/projects"
LOG="$PROJ/autonomous-work.log"
DRAFTS="$PROJ/offline-drafts.md"
BIN="$PROJ/llama.cpp/build/bin/llama-cli"
POLL="${POLL_SECONDS:-300}"

collect_github_state() {
    echo "=== OPEN GITHUB ISSUES & PRS (thomathy4) ==="
    if command -v gh >/dev/null 2>&1; then
        gh search issues --owner thomathy4 --state open --limit 15 2>/dev/null; true
        gh search prs --owner thomathy4 --state open --limit 15 2>/dev/null; true
    fi
    echo "=== UNCOMMITTED LOCAL REPOSITORIES ==="
    for d in "$PROJ"/*/.git; do
        if [ -d "$d" ]; then
            R="$(dirname "$d")"
            ST="$(git -C "$R" status --short 2>/dev/null)"
            if [ -n "$ST" ]; then
                echo "Repository: $(basename "$R")"
                echo "$ST"
            fi
        fi
    done
}

run_local_llm() {
    INPUT="$1"
    if [ -x "$BIN" ] && [ -x "$HOME/llm-code.sh" ]; then
        TRIMMED="$(printf "%s" "$INPUT" | head -c 2400)"
        LLM_PROMPT="$(printf 'You are an offline senior software engineer. Inspect this GitHub and local repository snapshot, identify unfinished code, open issues, or uncommitted changes, and output a concise technical implementation plan with exact file paths and commands:\n\n%s' "$TRIMMED")"
        "$HOME/llm-code.sh" "$LLM_PROMPT" 2>/dev/null; true
    else
        echo "Offline model binary not ready yet; delegating full inspection to cloud agent."
    fi
}

run_cycle() {
    cd "$PROJ"; if [ $? -ne 0 ]; then return 1; fi
    TS="$(date -Iseconds)"
    GH_STATE="$(collect_github_state)"
    LOCAL_PLAN="$(run_local_llm "$GH_STATE")"

    GEMINI_PROMPT="You are an autonomous software engineering agent for Thomas Daniel Ford (thomathy4) operating inside $PROJ on Android Termux.
Inspect both GitHub and Base44 for any open, queued, pending, or unfinished work and complete it end-to-end:
1. GitHub Inspection: Review open issues, open pull requests, and uncommitted local changes using gh and git. Current snapshot:
$GH_STATE
2. Base44 Inspection: Query all Base44 workspaces and applications via the base44 workspace server, base44Docs server, and base44 CLI for any queued, pending, in_progress, or incomplete tasks, data schemas, or backend functions.
3. Offline Model Pre-Analysis:
$LOCAL_PLAN
4. Completion & Verification: Select the highest-priority unfinished task(s), write and verify the required code, schema, or function updates, commit and push completed GitHub changes (or update completed Base44 task records to status 'completed'), and append a timestamped summary of all actions to $LOG. If no open or queued tasks exist, append '[$TS] IDLE: No open GitHub or Base44 tasks.' to $LOG."

    if timeout 900 gemini -p "$GEMINI_PROMPT" -y >> "$LOG" 2>&1; then
        echo "[$TS] Cycle completed (local coder + cloud agent)." >> "$LOG"
    else
        echo "[$TS] Cloud agent unreachable; wrote offline coder plan to $DRAFTS" >> "$LOG"
        printf "\n## Offline Task Plan (%s)\n%s\n" "$TS" "$LOCAL_PLAN" >> "$DRAFTS"
    fi
}

case "${1:-once}" in
    --daemon)
        termux-wake-lock 2>/dev/null; true
        tmux kill-session -t auto-tasks 2>/dev/null; true
        tmux new-session -d -s auto-tasks "$HOME/autonomous-task-runner.sh --loop"
        echo "Background task runner started in tmux session 'auto-tasks' (log: $LOG)"
        ;;
    --loop)
        termux-wake-lock 2>/dev/null; true
        echo "[$(date -Iseconds)] Autonomous loop started (${POLL}s interval)" >> "$LOG"
        while true; do run_cycle; sleep "$POLL"; done
        ;;
    *)
        run_cycle
        tail -n 20 "$LOG"
        ;;
esac
RUNNER
chmod +x "$HOME/autonomous-task-runner.sh"

if [ -d "$HOME/termux-dotfiles/.git" ]; then
    mkdir -p "$HOME/termux-dotfiles/scripts"
    cp "$HOME/autonomous-task-runner.sh" "$HOME/termux-dotfiles/scripts/autonomous-task-runner.sh"
    cd "$HOME/termux-dotfiles" && git add -A
    if ! git diff --cached --quiet; then
        git commit -qm "Add dual-model GitHub and Base44 task runner"
        git push -u origin main >/dev/null 2>&1; true
    fi
fi

echo "Installed ~/autonomous-task-runner.sh"
echo "Run once: ~/autonomous-task-runner.sh"
echo "Run continuously: ~/autonomous-task-runner.sh --daemon"
