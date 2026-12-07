#!/data/data/com.termux/files/usr/bin/bash
if pgrep -x sshd >/dev/null; then echo "[OK] sshd (127.0.0.1:8022)"; else echo "[FAIL] sshd"; fi
tmux ls 2>/dev/null; true
gh auth status 2>&1 | head -n 2
base44 whoami 2>&1 | head -n 2
if grep -q "app.base44.com/mcp" "$HOME/.gemini/settings.json" 2>/dev/null; then echo "[OK] Base44 MCP registered"; fi
"$HOME/llm-code.sh" "Write a one-line bash command to list files:"
