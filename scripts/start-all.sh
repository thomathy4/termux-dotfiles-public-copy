#!/data/data/com.termux/files/usr/bin/bash
set -uo pipefail
termux-wake-lock || true

if ! curl -sf http://127.0.0.1:8080/health >/dev/null 2>&1; then
  if ! pgrep -f "llama-server" >/dev/null 2>&1 && [ -x ~/local-llm-server.sh ]; then
    nohup ~/local-llm-server.sh > ~/local-llm.log 2>&1 &
  fi
  for i in $(seq 1 30); do
    curl -sf http://127.0.0.1:8080/health >/dev/null 2>&1 && break
    sleep 1
  done
fi

if [ ! -f ~/auto-gemini-runs.pid ] || ! kill -0 "$(cat ~/auto-gemini-runs.pid)" 2>/dev/null; then
  if [ -x ~/auto-gemini-runs.sh ]; then
    nohup ~/auto-gemini-runs.sh > ~/auto-gemini-runs.log 2>&1 &
    echo $! > ~/auto-gemini-runs.pid
  fi
fi

curl -sf http://127.0.0.1:8080/health >/dev/null 2>&1 && printf "Qwen 8080: UP\n" || printf "Qwen 8080: DOWN\n"
[ -f ~/auto-gemini-runs.pid ] && kill -0 "$(cat ~/auto-gemini-runs.pid)" 2>/dev/null && printf "Auto-Worker: UP\n" || printf "Auto-Worker: DOWN\n"

cd ~/projects/non-headless-browser && exec python3 ~/qwen-chat.py
