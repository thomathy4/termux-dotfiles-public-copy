#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

echo "[1/4] Installing Base44 CLI (skipping unsupported Android workerd download)..."
npm install -g base44@latest --ignore-scripts

echo "[2/4] Registering Base44 workspace and documentation servers in Codex CLI..."
mkdir -p ~/.codex
touch ~/.codex/config.toml
sed -i '/# >>> base44-mcp >>>/,/# <<< base44-mcp <<</d' ~/.codex/config.toml
cat << 'TOML_EOF' >> ~/.codex/config.toml
# >>> base44-mcp >>>
[mcp_servers.base44]
url = "https://app.base44.com/mcp"

[mcp_servers.base44Docs]
url = "https://docs.base44.com/mcp"
# <<< base44-mcp <<<
TOML_EOF

touch ~/.codex/AGENTS.md
sed -i '/# >>> base44-agents >>>/,/# <<< base44-agents <<</d' ~/.codex/AGENTS.md
cat << 'AGENTS_EOF' >> ~/.codex/AGENTS.md
# >>> base44-agents >>>
When creating, editing, or debugging Base44 projects, use the `base44Docs` server to verify current platform APIs and use the `base44` workspace server or `base44` CLI tools to inspect schemas, functions, and apps.
# <<< base44-agents <<<
AGENTS_EOF

if command -v codex >/dev/null 2>&1; then
    codex mcp list || true
fi

echo "[3/4] Authenticating Base44 CLI via browser device-code flow..."
if ! base44 whoami >/dev/null 2>&1; then
    echo "Open the link below in your Android browser and enter the displayed one-time code:"
    base44 login
fi

echo "[4/4] Verifying active Base44 session and workspaces..."
base44 whoami
base44 workspace list || true

echo ""
echo "Base44 setup complete. Start Codex in ~/projects and run /mcp to authorize the workspace connection."
