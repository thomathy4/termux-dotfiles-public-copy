#!/data/data/com.termux/files/usr/bin/bash
set -u
P="$HOME/projects"; L="$P/autonomous-work.log"; Q="$P/base44-queue.txt"; D="$P/offline-drafts.md"
run_once() {
    cd "$P"; if [ $? -ne 0 ]; then return 1; fi
    TS="$(date -Iseconds)"
    GH="$(gh search issues --owner thomathy4 --state open --limit 10 2>/dev/null; gh search prs --owner thomathy4 --state open --limit 10 2>/dev/null; true)"
    QT=""; if [ -s "$Q" ]; then QT="$(head -n 1 "$Q")"; fi
    PLAN="$("$HOME/llm-code.sh" "List concrete code/CLI steps to finish these open GitHub items and queue task: $GH $QT" 2>/dev/null; true)"
    GP="Inspect GitHub (thomathy4) and Base44 (via base44, base44Docs, base44 CLI) for open issues, PRs, queued/pending Base44 tasks, or unfinished code. Local queue: '$QT'. Open GitHub: $GH. Offline coder plan: $PLAN. Complete the highest-priority unfinished task, verify it, update status or push changes, and summarize."
    if timeout 600 gemini -p "$GP" >> "$L" 2>&1; then
        echo "[$TS] Cycle completed." >> "$L"
        if [ -n "$QT" ]; then tail -n +2 "$Q" > "$Q.tmp" && mv "$Q.tmp" "$Q"; fi
    else
        printf "\n## Offline Plan (%s)\n%s\n" "$TS" "$PLAN" >> "$D"
    fi
}
if [ "${1:-once}" = "--loop" ]; then
    termux-wake-lock 2>/dev/null; true
    while true; do run_once; sleep "${POLL_SECONDS:-180}"; done
else
    run_once && tail -n 12 "$L"
fi
