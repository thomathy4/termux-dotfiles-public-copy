#!/data/data/com.termux/files/usr/bin/bash
set -u
R="$HOME/projects/termux-relay"; L="$HOME/projects/termux-relay.log"; S="$HOME/projects/.relay-hash"
termux-wake-lock 2>/dev/null; true; cd "$R"
while true; do
    if git fetch origin main --quiet 2>>"$L"; then
        H="$(git rev-parse origin/main 2>/dev/null)"; O="$(cat "$S" 2>/dev/null)"
        if [ -n "$H" ] && [ "$H" != "$O" ]; then
            git reset --hard origin/main --quiet >>"$L" 2>&1
            if [ -f "$R/run.sh" ]; then chmod +x "$R/run.sh" && timeout 300 bash "$R/run.sh" >>"$L" 2>&1; fi
            echo "$H" > "$S"
        fi
    fi
    sleep 20
done
