#!/data/data/com.termux/files/usr/bin/bash
set -uo pipefail
while true; do
  printf "\n=== [QWEN LOOP] %s ===\n" "$(date '+%Y-%m-%d %H:%M:%S')"
  if curl -sf http://127.0.0.1:8080/health >/dev/null 2>&1; then
    python3 ~/qwen-worker.py || printf "[WARN] qwen-worker cycle error\n"
  else
    printf "[WARN] 127.0.0.1:8080 unreachable; skipping cycle\n"
  fi
  sleep 900
done
