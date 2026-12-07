#!/data/data/com.termux/files/usr/bin/bash
termux-wake-lock 2>/dev/null; true
tmux kill-session -t llm-server 2>/dev/null; true
tmux new-session -d -s llm-server "/data/data/com.termux/files/home/projects/llama.cpp/build/bin/llama-server -m /data/data/com.termux/files/home/models/qwen2.5-coder-0.5b-instruct-q4_k_m.gguf --host 127.0.0.1 --port 8080 -t 4 -c 4096 --temp 0.2"
echo "Local coding API active at http://127.0.0.1:8080"
