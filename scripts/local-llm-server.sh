#!/data/data/com.termux/files/usr/bin/bash
set -uo pipefail
BIN="$HOME/projects/llama.cpp/build/bin/llama-server"
MODEL="$HOME/models/smollm2-1.7b-instruct-q4_k_m.gguf"
exec "$BIN" -m "$MODEL" --host 127.0.0.1 --port 8080 -c 2048 -t 2
