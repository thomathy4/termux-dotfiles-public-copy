#!/data/data/com.termux/files/usr/bin/bash
set -e

APT_OPTS=(-y -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold")
echo "[1/7] Installing system packages..."
pkg update -y
pkg upgrade "${APT_OPTS[@]}"
pkg install "${APT_OPTS[@]}" git curl wget openssh mosh tmux ripgrep jq termux-api nodejs-lts python gh clang cmake ninja

echo "[2/7] Configuring storage and terminal keys..."
if [ ! -d "$HOME/storage" ]; then
    termux-setup-storage || true
fi
mkdir -p "$HOME/projects" "$HOME/models" "$HOME/.termux" "$HOME/.ssh" "$HOME/.codex" "$HOME/.gemini"
cat << 'PROP' > "$HOME/.termux/termux.properties"
bell-character = ignore
use-black-ui = true
allow-external-apps = true
extra-keys = [['ESC','/','-','HOME','UP','END','PGUP'],['TAB','CTRL','ALT','LEFT','DOWN','RIGHT','PGDN']]
PROP
termux-reload-settings 2>/dev/null || true

echo "[3/7] Configuring Git identity and SSH keys..."
git config --global user.name "Thomas Daniel Ford"
git config --global user.email "tomasdomhnallford@gmail.com"
git config --global github.user "thomathy4"
git config --global init.defaultBranch main

chmod 700 "$HOME/.ssh"
if [ ! -f "$HOME/.ssh/github_ed25519" ]; then
    ssh-keygen -t ed25519 -N "" -f "$HOME/.ssh/github_ed25519" -C "thomathy4-termux"
fi
if [ ! -f "$HOME/.ssh/termius_ed25519" ]; then
    ssh-keygen -t ed25519 -N "" -f "$HOME/.ssh/termius_ed25519" -C "termius-local"
fi
chmod 600 "$HOME/.ssh/github_ed25519" "$HOME/.ssh/termius_ed25519"

touch "$HOME/.ssh/authorized_keys" && chmod 600 "$HOME/.ssh/authorized_keys"
if ! grep -qxF "$(cat "$HOME/.ssh/termius_ed25519.pub")" "$HOME/.ssh/authorized_keys"; then
    cat "$HOME/.ssh/termius_ed25519.pub" >> "$HOME/.ssh/authorized_keys"
fi

cat << 'SSHCFG' > "$HOME/.ssh/config"
Host github.com
    HostName github.com
    User git
    IdentityFile ~/.ssh/github_ed25519
    IdentitiesOnly yes
SSHCFG
chmod 600 "$HOME/.ssh/config"

touch "$HOME/.ssh/known_hosts" && chmod 600 "$HOME/.ssh/known_hosts"
if ! grep -q "^github.com " "$HOME/.ssh/known_hosts"; then
    ssh-keyscan -t ed25519 github.com >> "$HOME/.ssh/known_hosts" 2>/dev/null || true
fi

echo "[4/7] Authenticating GitHub and restoring repositories..."
if ! gh auth status >/dev/null 2>&1; then
    gh auth login --hostname github.com --git-protocol ssh --web --scopes "repo,read:org,admin:public_key"
fi
gh auth setup-git
gh ssh-key add "$HOME/.ssh/github_ed25519.pub" --title "Termux-$(date +%Y%m%d)" 2>/dev/null || true

if [ ! -d "$HOME/termux-dotfiles/.git" ]; then
    git clone git@github.com:thomathy4/termux-dotfiles.git "$HOME/termux-dotfiles" || true
fi
if [ -d "$HOME/termux-dotfiles/scripts" ]; then
    cp "$HOME/termux-dotfiles/scripts/"*.sh "$HOME/" 2>/dev/null || true
    chmod +x "$HOME/"*.sh 2>/dev/null || true
fi
if [ ! -d "$HOME/projects/termux-relay/.git" ]; then
    git clone git@github.com:thomathy4/termux-relay.git "$HOME/projects/termux-relay" || true
fi

echo "[5/7] Installing AI command-line clients and Base44 endpoints..."
if ! pkg install "${APT_OPTS[@]}" codex; then
    npm install -g @mmmbuto/codex-cli-termux
fi
npm install -g @google/gemini-cli
# Skip postinstall scripts so workerd does not fail on Android ARM64
npm install -g base44@latest --ignore-scripts

cat << 'TOML' > "$HOME/.codex/config.toml"
[mcp_servers.base44]
url = "https://app.base44.com/mcp"

[mcp_servers.base44Docs]
url = "https://docs.base44.com/mcp"
TOML

node -e '
  const fs = require("fs");
  const p = process.env.HOME + "/.gemini/settings.json";
  let cfg = {};
  if (fs.existsSync(p)) {
    cfg = JSON.parse(fs.readFileSync(p, "utf8"));
  }
  cfg.mcpServers = Object.assign({}, cfg.mcpServers, {
    base44: { httpUrl: "https://app.base44.com/mcp" },
    base44Docs: { httpUrl: "https://docs.base44.com/mcp" }
  });
  fs.writeFileSync(p, JSON.stringify(cfg, null, 2) + "\n");
'
if [ -f "$HOME/termux-dotfiles/.gemini/GEMINI.md" ]; then
    cp "$HOME/termux-dotfiles/.gemini/GEMINI.md" "$HOME/.gemini/GEMINI.md"
fi

echo "[6/7] Building offline coding model (llama.cpp + Qwen2.5-Coder)..."
if [ -x "$HOME/setup-local-llm.sh" ]; then
    "$HOME/setup-local-llm.sh"
else
    ENGINE="$HOME/projects/llama.cpp"
    CORES=$(nproc)
    THREADS=$(( CORES > 4 ? 4 : CORES ))
    if [ ! -d "$ENGINE/.git" ]; then
        git clone --depth 1 https://github.com/ggml-org/llama.cpp.git "$ENGINE"
    fi
    if [ ! -x "$ENGINE/build/bin/llama-cli" ]; then
        cmake -S "$ENGINE" -B "$ENGINE/build" -G Ninja -DCMAKE_BUILD_TYPE=Release -DGGML_OPENMP=ON -DLLAMA_CURL=OFF -DLLAMA_BUILD_TESTS=OFF -DLLAMA_BUILD_SERVER=ON
        cmake --build "$ENGINE/build" --config Release -j"$THREADS"
    fi
    RAM_MB=$(awk '/MemTotal/ {printf "%d", $2/1024}' /proc/meminfo)
    TIER="1.5b"
    if [ "$RAM_MB" -lt 4500 ]; then TIER="0.5b"; fi
    if [ "$RAM_MB" -ge 6500 ]; then TIER="3b"; fi
    MODEL="qwen2.5-coder-${TIER}-instruct-q4_k_m.gguf"
    curl -L --retry 3 -C - "https://huggingface.co/Qwen/Qwen2.5-Coder-${TIER^^}-Instruct-GGUF/resolve/main/${MODEL}" -o "$HOME/models/$MODEL"
    test -s "$HOME/models/$MODEL"
fi

echo "[7/7] Applying persistence and checking logins..."
if [ -x "$HOME/persist-env.sh" ]; then
    "$HOME/persist-env.sh"
fi
echo "Recreation complete. Run 'codex login --device-auth', 'base44 login', and 'gemini' if any login session is new."
