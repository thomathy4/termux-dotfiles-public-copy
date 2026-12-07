#!/data/data/com.termux/files/usr/bin/bash
set -e

ssh-keygen -A
CFG="$PREFIX/etc/ssh/sshd_config"
sed -i '/^[#[:space:]]*\(Port\|ListenAddress\|PubkeyAuthentication\|PasswordAuthentication\)[[:space:]]/d' "$CFG"
printf "Port 8022\nListenAddress 127.0.0.1\nPubkeyAuthentication yes\nPasswordAuthentication yes\n" >> "$CFG"

cat << 'SUP' > "$HOME/ensure-services.sh"
#!/data/data/com.termux/files/usr/bin/bash
termux-wake-lock 2>/dev/null; true
if ! pgrep -x sshd >/dev/null 2>&1; then sshd; fi
mkdir -p "$HOME/projects"
if ! tmux has-session -t workspace 2>/dev/null; then tmux new-session -d -s workspace -c "$HOME/projects"; fi
if [ -x "$HOME/github-runner.sh" ] && ! tmux has-session -t github-relay 2>/dev/null; then tmux new-session -d -s github-relay "$HOME/github-runner.sh"; fi
if [ -x "$HOME/base44-queue-worker.sh" ] && ! tmux has-session -t base44-worker 2>/dev/null; then tmux new-session -d -s base44-worker "$HOME/base44-queue-worker.sh --loop"; fi
if [ -x "$HOME/autonomous-task-runner.sh" ] && ! tmux has-session -t auto-tasks 2>/dev/null; then tmux new-session -d -s auto-tasks "$HOME/autonomous-task-runner.sh --loop"; fi
SUP
chmod +x "$HOME/ensure-services.sh"

touch "$HOME/.bashrc"
sed -i '/# >>> termux-persist >>>/,/# <<< termux-persist <<</d' "$HOME/.bashrc"
cat << 'RC' >> "$HOME/.bashrc"
# >>> termux-persist >>>
alias gsync='~/sync-gemini.sh'
alias llm-chat='~/llm-chat.sh'
alias llm-code='~/llm-code.sh'
alias llm-server='~/llm-server.sh'
"$HOME/ensure-services.sh" >/dev/null 2>&1
if [ -x "$HOME/sync-gemini.sh" ]; then ("$HOME/sync-gemini.sh" >/dev/null 2>&1 &); fi
if [ -z "$TMUX" ] && [ -n "$SSH_TTY" ] && [[ $- == *i* ]]; then tmux new-session -AD -s workspace -c "$HOME/projects"; fi
# <<< termux-persist <<<
RC

mkdir -p "$HOME/.termux/boot"
printf '#!/data/data/com.termux/files/usr/bin/bash\n"$HOME/ensure-services.sh"\n' > "$HOME/.termux/boot/start-services"
chmod +x "$HOME/.termux/boot/start-services"
"$HOME/ensure-services.sh"

DOTS="$HOME/termux-dotfiles"
if [ -d "$DOTS/.git" ]; then
    mkdir -p "$DOTS/.termux/boot" "$DOTS/scripts"
    cp "$HOME/.bashrc" "$DOTS/.bashrc"
    cp "$HOME/.termux/boot/start-services" "$DOTS/.termux/boot/start-services"
    cp "$HOME/"*.sh "$DOTS/scripts/" 2>/dev/null; true
    cd "$DOTS" && git add -A
    if ! git diff --cached --quiet; then git commit -qm "Persist scripts" && git push -u origin main >/dev/null 2>&1; true; fi
fi
tmux ls

touch "$HOME/.bashrc"
sed -i '/# >>> termux-persist >>>/,/# <<< termux-persist <<</d' "$HOME/.bashrc"
cat << 'RC' >> "$HOME/.bashrc"
# >>> termux-persist >>>
alias gsync='~/sync-gemini.sh'
alias llm-chat='~/llm-chat.sh'
alias llm-code='~/llm-code.sh'
alias llm-server='~/llm-server.sh'
"$HOME/ensure-services.sh" >/dev/null 2>&1
if [ -x "$HOME/sync-gemini.sh" ]; then ("$HOME/sync-gemini.sh" >/dev/null 2>&1 &); fi
if [ -z "$TMUX" ] && [ -n "$SSH_TTY" ] && [[ $- == *i* ]]; then tmux new-session -AD -s workspace -c "$HOME/projects"; fi
# <<< termux-persist <<<
RC

mkdir -p "$HOME/.termux/boot"
printf '#!/data/data/com.termux/files/usr/bin/bash\n"$HOME/ensure-services.sh"\n' > "$HOME/.termux/boot/start-services"
chmod +x "$HOME/.termux/boot/start-services"
"$HOME/ensure-services.sh"

DOTS="$HOME/termux-dotfiles"
if [ -d "$DOTS/.git" ]; then
    mkdir -p "$DOTS/.termux/boot" "$DOTS/scripts"
    cp "$HOME/.bashrc" "$DOTS/.bashrc"
    cp "$HOME/.termux/boot/start-services" "$DOTS/.termux/boot/start-services"
    cp "$HOME/"*.sh "$DOTS/scripts/" 2>/dev/null; true
    cd "$DOTS" && git add -A
    if ! git diff --cached --quiet; then git commit -qm "Persist scripts" && git push -u origin main >/dev/null 2>&1; true; fi
fi
tmux ls

touch "$HOME/.bashrc"
sed -i '/# >>> termux-persist >>>/,/# <<< termux-persist <<</d' "$HOME/.bashrc"
cat << 'RC' >> "$HOME/.bashrc"
# >>> termux-persist >>>
alias gsync='~/sync-gemini.sh'
alias llm-chat='~/llm-chat.sh'
alias llm-code='~/llm-code.sh'
alias llm-server='~/llm-server.sh'
"$HOME/ensure-services.sh" >/dev/null 2>&1
if [ -x "$HOME/sync-gemini.sh" ]; then ("$HOME/sync-gemini.sh" >/dev/null 2>&1 &); fi
if [ -z "$TMUX" ] && [ -n "$SSH_TTY" ] && [[ $- == *i* ]]; then tmux new-session -AD -s workspace -c "$HOME/projects"; fi
# <<< termux-persist <<<
RC

mkdir -p "$HOME/.termux/boot"
printf '#!/data/data/com.termux/files/usr/bin/bash\n"$HOME/ensure-services.sh"\n' > "$HOME/.termux/boot/start-services"
chmod +x "$HOME/.termux/boot/start-services"
"$HOME/ensure-services.sh"

DOTS="$HOME/termux-dotfiles"
if [ -d "$DOTS/.git" ]; then
    mkdir -p "$DOTS/.termux/boot" "$DOTS/scripts"
    cp "$HOME/.bashrc" "$DOTS/.bashrc"
    cp "$HOME/.termux/boot/start-services" "$DOTS/.termux/boot/start-services"
    cp "$HOME/"*.sh "$DOTS/scripts/" 2>/dev/null; true
    cd "$DOTS" && git add -A
    if ! git diff --cached --quiet; then git commit -qm "Persist scripts" && git push -u origin main >/dev/null 2>&1; true; fi
fi
tmux ls
