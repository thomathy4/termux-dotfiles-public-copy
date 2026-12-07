#!/data/data/com.termux/files/usr/bin/bash

PASS=0
FAIL=0

check() {
    local label="$1"
    shift
    if "$@" >/dev/null 2>&1; then
        echo "[PASS] $label"
        PASS=$((PASS + 1))
    else
        echo "[FAIL] $label"
        FAIL=$((FAIL + 1))
    fi
}

echo "=== 1. System Packages & AI Clients ==="
for cmd in git curl wget sshd mosh tmux rg jq node python gh clang cmake ninja codex gemini base44; do
    check "Command installed: $cmd" command -v "$cmd"
done

echo ""
echo "=== 2. Storage, Keys & Permissions ==="
check "Shared storage folder linked" test -d "$HOME/storage"
check "Terminal properties file present" test -s "$HOME/.termux/termux.properties"
check "Git user identity configured" test "$(git config --global user.name)" = "Thomas Daniel Ford"
check "GitHub private key permissions (600)" test "$(stat -c %a "$HOME/.ssh/github_ed25519" 2>/dev/null)" = "600"
check "Local client private key permissions (600)" test "$(stat -c %a "$HOME/.ssh/termius_ed25519" 2>/dev/null)" = "600"
check "Local public key authorized" grep -qxF "$(cat "$HOME/.ssh/termius_ed25519.pub" 2>/dev/null)" "$HOME/.ssh/authorized_keys"
check "GitHub host fingerprint trusted" grep -q "^github.com " "$HOME/.ssh/known_hosts"

echo ""
echo "=== 3. GitHub & Repositories ==="
check "GitHub CLI logged in" gh auth status
check "GitHub encrypted key handshake" bash -c 'ssh -o BatchMode=yes -o ConnectTimeout=5 -T git@github.com 2>&1 | grep -q "successfully authenticated"'
check "Dotfiles repository cloned" test -d "$HOME/termux-dotfiles/.git"
check "Relay repository cloned" test -d "$HOME/projects/termux-relay/.git"

echo ""
echo "=== 4. Endpoint Configs & Offline Model ==="
check "Codex endpoint configuration saved" grep -q "https://app.base44.com/mcp" "$HOME/.codex/config.toml"
check "Gemini endpoint configuration valid" node -e 'const c=JSON.parse(require("fs").readFileSync(process.env.HOME+"/.gemini/settings.json","utf8")); if(!c.mcpServers?.base44) process.exit(1);'
check "Offline model engine compiled" test -x "$HOME/projects/llama.cpp/build/bin/llama-cli"
check "Offline coding model file downloaded" bash -c 'ls "$HOME"/models/qwen2.5-coder-*-instruct-q4_k_m.gguf >/dev/null 2>&1'
check "Offline model engine executes" "$HOME/projects/llama.cpp/build/bin/llama-cli" --version

echo ""
echo "Result: $PASS passed, $FAIL failed."
