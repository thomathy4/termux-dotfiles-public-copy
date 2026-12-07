#!/data/data/com.termux/files/usr/bin/bash
termux-wake-lock 2>/dev/null; true
if ! pgrep -x sshd >/dev/null 2>&1; then sshd; fi
if ! tmux has-session -t workspace 2>/dev/null; then tmux new-session -d -s workspace -c "$HOME/projects"; fi
if ! tmux has-session -t github-relay 2>/dev/null; then tmux new-session -d -s github-relay "$HOME/github-runner.sh"; fi
