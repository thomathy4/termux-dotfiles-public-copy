#!/data/data/com.termux/files/usr/bin/bash
set -e

ENGINE="$HOME/projects/llama.cpp"
MODELS="$HOME/models"
CORES=$(nproc)
THREADS=$(( CORES > 4 ? 4 : CORES ))

echo "[1/4] Installing build tools..."
pkg update -y
pkg install -y clang cmake ninja git curl tmux

echo "[2/4] Building llama.cpp..."
mkdir -p "$HOME/projects" "$MODELS"
if [ ! -x "$ENGINE/build/bin/llama-cli" ]; then
    if [ -d "$ENGINE/.git" ]; then
        git -C "$ENGINE" pull --ff-only
    else
        git clone --depth 1 https://github.com/ggml-org/llama.cpp.git "$ENGINE"
    fi
    cmake -S "$ENGINE" -B "$ENGINE/build" -G Ninja -DCMAKE_BUILD_TYPE=Release -DGGML_OPENMP=ON -DLLAMA_CURL=OFF -DLLAMA_BUILD_TESTS=OFF -DLLAMA_BUILD_SERVER=ON
    cmake --build "$ENGINE/build" --config Release -j"$CORES"
fi

echo "[3/4] Downloading Qwen2.5-Coder..."
RAM_MB=$(awk '/MemTotal/ {printf "%d", $2/1024}' /proc/meminfo)
TIER="${1:-auto}"
if [ "$TIER" = "auto" ]; then
    if [ "$RAM_MB" -lt 4500 ]; then TIER="0.5b"
    elif [ "$RAM_MB" -lt 6500 ]; then TIER="1.5b"
    else TIER="3b"; fi
fi
MODEL="qwen2.5-coder-${TIER}-instruct-q4_k_m.gguf"
URL="https://huggingface.co/Qwen/Qwen2.5-Coder-${TIER^^}-Instruct-GGUF/resolve/main/${MODEL}"
curl -fL --retry 3 -C - "$URL" -o "$MODELS/$MODEL"

echo "[4/4] Creating launchers..."
printf '#!/data/data/com.termux/files/usr/bin/bash\nexec "%s/build/bin/llama-cli" -m "%s/%s" -t %s -c 4096 --temp 0.2 --top-p 0.9 -sys "You are an expert software engineer. Write clean, working code." "$@"\n' "$ENGINE" "$MODELS" "$MODEL" "$THREADS" > ~/llm-chat.sh
printf '#!/data/data/com.termux/files/usr/bin/bash\nexec "%s/build/bin/llama-cli" -m "%s/%s" -t %s -c 4096 --temp 0.15 --no-conversation --no-display-prompt -n 1024 -p "$*"\n' "$ENGINE" "$MODELS" "$MODEL" "$THREADS" > ~/llm-code.sh
printf '#!/data/data/com.termux/files/usr/bin/bash\ntermux-wake-lock 2>/dev/null\ntmux kill-session -t llm-server 2>/dev/null\ntmux new-session -d -s llm-server "%s/build/bin/llama-server -m %s/%s --host 127.0.0.1 --port 8080 -t %s -c 4096 --temp 0.2"\necho "API running at http://127.0.0.1:8080"\n' "$ENGINE" "$MODELS" "$MODEL" "$THREADS" > ~/llm-server.sh
chmod +x ~/llm-chat.sh ~/llm-code.sh ~/llm-server.sh

"$ENGINE/build/bin/llama-cli" -m "$MODELS/$MODEL" -t "$THREADS" -c 512 -n 32 --temp 0.15 --no-conversation --no-display-prompt -p "Write a one-line bash command to list files:"
echo ""
echo "Done ($MODEL). Use ~/llm-chat.sh, ~/llm-code.sh, or ~/llm-server.sh"
