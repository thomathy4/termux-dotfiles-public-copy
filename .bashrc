
# Auto-start local secure-shell server
termux-wake-lock 2>/dev/null || true
pgrep -x sshd >/dev/null 2>&1 || sshd
# >>> termux-auto-config >>>
export EDITOR=nano
alias ll='ls -la'
alias gs='git status'
termux-wake-lock 2>/dev/null || true
pgrep -x sshd >/dev/null 2>&1 || sshd
# <<< termux-auto-config <<<
# >>> gemini-sync >>>
alias gsync='~/sync-gemini.sh'
(~/sync-gemini.sh >/dev/null 2>&1 &)
# <<< gemini-sync <<<
# >>> termux-persist >>>
alias gsync='~/sync-gemini.sh'
alias llm-chat='~/llm-chat.sh'
alias llm-code='~/llm-code.sh'
alias llm-server='~/llm-server.sh'
alias check-env='~/check-env.sh'
"$HOME/ensure-services.sh" >/dev/null 2>&1
("$HOME/sync-gemini.sh" >/dev/null 2>&1 &)
if [ -z "$TMUX" ] && [ -n "$SSH_TTY" ] && [[ $- == *i* ]]; then tmux new-session -AD -s workspace -c "$HOME/projects"; fi
# <<< termux-persist <<<


# Qwen2.5-Coder shortcuts
qwen() {
    local bin="$HOME/projects/llama.cpp/build/bin/llama-cli"
    local model
    model=$(ls -1 "$HOME"/models/qwen2.5-coder-*-instruct-q4_k_m.gguf 2>/dev/null | head -n 1 || true)
    if [ ! -x "$bin" ]; then
        echo "Model runner not found at $bin"
        return 1
    fi
    if [ -z "$model" ]; then
        echo "No coding model file found in $HOME/models"
        return 1
    fi
    if [ $# -gt 0 ]; then
        "$bin" -m "$model" -t 4 -c 2048 -st -p "$*"
    else
        "$bin" -m "$model" -t 4 -c 2048
    fi
}
alias qwen-srv="$HOME/local-llm-server.sh"
# End Qwen2.5-Coder shortcuts
export B44_TOKEN=B44u_d93847e89bad9b05e38ad9c7efd23042afb3417bcec41dae43fa1d4efbc86bb8
export LLAMA_ARG_PORT=8080
export GEMINI_CLI_TRUST_WORKSPACE=true

# Auto-start local Qwen server, worker loop, and chat once per Termux session
if [[ $- == *i* ]] && [ -z "${QWEN_AUTOSTARTED:-}" ] && [ -x "$HOME/start-all.sh" ]; then
  export QWEN_AUTOSTARTED=1
  "$HOME/start-all.sh"
fi
