#!/data/data/com.termux/files/usr/bin/bash
set -e
D="$HOME/termux-dotfiles"; if [ ! -d "$D/.git" ]; then exit 0; fi
printf "oauth_creds.json\ngoogle_accounts.json\ninstallation_id\n*.key\n*_ed25519\n.env\n" > "$D/.gitignore"
mkdir -p "$D/.gemini" "$D/.termux/boot" "$D/scripts"
git -C "$D" pull --rebase --autostash origin main >/dev/null 2>&1; true
cp "$HOME/.gemini/GEMINI.md" "$D/.gemini/" 2>/dev/null; true
cp "$HOME/.gemini/settings.json" "$D/.gemini/" 2>/dev/null; true
cp "$HOME/.bashrc" "$D/.bashrc" 2>/dev/null; true
cp "$HOME/.termux/termux.properties" "$D/.termux/" 2>/dev/null; true
cp "$HOME/.termux/boot/start-services" "$D/.termux/boot/" 2>/dev/null; true
cp "$HOME/"*.sh "$D/scripts/" 2>/dev/null; true
cd "$D" && git add -A
if ! git diff --cached --quiet; then git commit -qm "Sync $(date -Iseconds)" && git push -u origin main >/dev/null 2>&1; true; fi
