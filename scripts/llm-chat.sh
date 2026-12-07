#!/data/data/com.termux/files/usr/bin/bash
exec "/data/data/com.termux/files/home/projects/llama.cpp/build/bin/llama-cli" -m "/data/data/com.termux/files/home/models/qwen2.5-coder-0.5b-instruct-q4_k_m.gguf" -t 4 -c 4096 --temp 0.2 --top-p 0.9 -sys "You are an expert software engineer. Write clean, working code." "$@"
