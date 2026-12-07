#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

GEMINI_DIR="$HOME/.gemini"
DOTFILES_DIR="$HOME/termux-dotfiles"
REPO_SLUG="thomathy4/termux-dotfiles"

echo "[1/5] Verifying Google terminal client installation..."
if ! command -v gemini >/dev/null 2>&1; then
    npm install -g @google/gemini-cli
fi
gemini --version

echo "[2/5] Writing global workspace instructions (~/.gemini/GEMINI.md)..."
mkdir -p "$GEMINI_DIR"
cat << 'MD_EOF' > "$GEMINI_DIR/GEMINI.md"
# Global Termux Environment Context
- **Operator**: Thomas Daniel Ford (`thomathy4`) running Termux on Android ARM64.
- **Primary Workspace**: `~/projects` (avoid `/sdcard` for Git repositories or executable scripts).
- **Configured Tools**:
  - GitHub CLI (`gh`) and SSH (`~/.ssh/github_ed25519`) authenticated as `thomathy4`.
  - Base44 CLI (`base44`, installed with `--ignore-scripts`) and remote Base44 MCP servers (`base44` and `base44Docs`).
  - Automated GitHub execution relay at `~/projects/termux-relay` (`thomathy4/termux-relay`) managed
cat << 'OUTER_EOF' > ~/setup-gemini.sh
#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

GEMINI_DIR="$HOME/.gemini"
DOTFILES_DIR="$HOME/termux-dotfiles"
REPO_SLUG="thomathy4/termux-dotfiles"

echo "[1/5] Verifying Google terminal client installation..."
if ! command -v gemini >/dev/null 2>&1; then
    npm install -g @google/gemini-cli
fi
gemini --version

echo "[2/5] Writing global workspace instructions (~/.gemini/GEMINI.md)..."
mkdir -p "$GEMINI_DIR"
cat << 'MD_EOF' > "$GEMINI_DIR/GEMINI.md"
# Global Termux Environment Context
- **Operator**: Thomas Daniel Ford (`thomathy4`) running Termux on Android ARM64.
- **Primary Workspace**: `~/projects` (avoid `/sdcard` for Git repositories or executable scripts).
- **Configured Tools**:
  - GitHub CLI (`gh`) and SSH (`~/.ssh/github_ed25519`) authenticated as `thomathy4`.
  - Base44 CLI (`base44`, installed with `--ignore-scripts`) and remote Base44 MCP servers (`base44` and `base44Docs`).
  - Automated GitHub execution relay at `~/projects/termux-relay` (`thomathy4/termux-relay`) managed by `~/github-runner.sh`.
  - Persistent `tmux` session named `workspace`.
- **Execution Rules**: Prefer non-interactive flags (`-y`), self-contained scripts, and idempotent file updates.
MD_EOF

echo "[3/5] Registering Base44 workspace and documentation servers..."
if gemini mcp --help 2>&1 | grep -q "add"; then
    gemini mcp add --scope user --transport http base44 https://app.base44.com/mcp 2>/dev/null || true
    gemini mcp add --scope user --transport http base44Docs https://docs.base44.com/mcp 2>/dev/null || true
else
    node -e '
      const fs = require("fs");
      const p = process.env.HOME + "/.gemini/settings.json";
      let cfg = {};
      try { cfg = JSON.parse(fs.readFileSync(p, "utf8")); } catch {}
      cfg.mcpServers = Object.assign({}, cfg.mcpServers, {
        base44: { httpUrl: "https://app.base44.com/mcp" },
        base44Docs: { httpUrl: "https://docs.base44.com/mcp" }
      });
      fs.writeFileSync(p, JSON.stringify(cfg, null, 2) + "\n");
    '
fi

echo "[4/5] Setting up private GitHub configuration sync ($REPO_SLUG)..."
mkdir -p "$DOTFILES_DIR/.gemini" "$DOTFILES_DIR/.termux/boot"

cat << 'IGNORE_EOF' > "$DOTFILES_DIR/.gitignore"
oauth_creds.json
google_accounts.json
installation_id
*.key
*_ed25519
.env
IGNORE_EOF

cat << 'SYNC_EOF' > ~/sync-gemini.sh
#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

GEMINI_DIR="$HOME/.gemini"
DOTFILES_DIR="$HOME/termux-dotfiles"
MODE="${1:-both}"

mkdir -p "$GEMINI_DIR" "$DOTFILES_DIR/.gemini" "$DOTFILES_DIR/.termux/boot"
cd "$DOTFILES_DIR"

if git remote get-url origin >/dev/null 2>&1; then
    git pull --rebase --autostash origin main >/dev/null 2>&1 || true
fi

if [ "$MODE" = "--pull" ]; then
    [ -f "$DOTFILES_DIR/.gemini/GEMINI.md" ] && cp "$DOTFILES_DIR/.gemini/GEMINI.md" "$GEMINI_DIR/GEMINI.md"
    [ -f "$DOTFILES_DIR/.gemini/settings.json" ] && cp "$DOTFILES_DIR/.gemini/settings.json" "$GEMINI_DIR/settings.json"
    exit 0
fi

[ -f "$GEMINI_DIR/GEMINI.md" ] && cp "$GEMINI_DIR/GEMINI.md" "$DOTFILES_DIR/.gemini/GEMINI.md"
[ -f "$GEMINI_DIR/settings.json" ] && cp "$GEMINI_DIR/settings.json" "$DOTFILES_DIR/.gemini/settings.json"
[ -f "$HOME/.bashrc" ] && cp "$HOME/.bashrc" "$DOTFILES_DIR/.bashrc"
[ -f "$HOME/.termux/termux.properties" ] && cp "$HOME/.termux/termux.properties" "$DOTFILES_DIR/.termux/termux.properties"
[ -f "$HOME/.termux/boot/start-services" ] && cp "$HOME/.termux/boot/start-services" "$DOTFILES_DIR/.termux/boot/start-services"

git add -A
if ! git diff --cached --quiet; then
    git commit -qm "Sync Gemini and Termux configuration ($(date -Iseconds))"
    git push -u origin main >/dev/null 2>&1 || true
fi
SYNC_EOF
chmod +x ~/sync-gemini.sh

cd "$DOTFILES_DIR"
if [ ! -d .git ]; then
    git init -b main -q
fi
git branch -M main

~/sync-gemini.sh

if ! git remote get-url origin >/dev/null 2>&1; then
    if gh repo view "$REPO_SLUG" >/dev/null 2>&1; then
        git remote add origin "git@github.com:${REPO_SLUG}.git"
        git pull --rebase origin main >/dev/null 2>&1 || true
    else
        gh repo create "$REPO_SLUG" --private --source="$DOTFILES_DIR" --remote=origin --push
    fi
fi
git remote set-url origin "git@github.com:${REPO_SLUG}.git"
git push -u origin main >/dev/null 2>&1 || true

touch ~/.bashrc
sed -i '/# >>> gemini-sync >>>/,/# <<< gemini-sync <<</d' ~/.bashrc
cat << 'RC_EOF' >> ~/.bashrc
# >>> gemini-sync >>>
alias gsync='~/sync-gemini.sh'
(~/sync-gemini.sh >/dev/null 2>&1 &)
# <<< gemini-sync <<<
RC_EOF

echo "[5/5] Checking authentication status..."
if [ ! -f "$GEMINI_DIR/oauth_creds.json" ] && [ -z "${GEMINI_API_KEY:-}" ]; then
    echo "Launching Gemini CLI in ~/projects. Choose 'Login with Google' to finish browser authentication:"
    cd "$HOME/projects" && exec gemini
else
    echo "Gemini CLI is configured and synced with $REPO_SLUG."
fi
