#!/data/data/com.termux/files/usr/bin/bash
IN=""; if [ ! -t 0 ]; then IN="$(cat)"; fi
P="$*"; if [ -n "$IN" ]; then P="$(printf "%s

Code:
/data/data/com.termux/files/home/projects/llama.cpp/build/bin" "$P" "$IN")"; fi
exec "/data/data/com.termux/files/home/models/llama-cli" -m "qwen2.5-coder-0.5b-instruct-q4_k_m.gguf/4" -t -st --no-display-prompt -c 4096 --temp 0.15  -n 512 -p "$P" 2>/dev/null
