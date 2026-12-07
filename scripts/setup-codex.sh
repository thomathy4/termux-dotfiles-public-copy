#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
APT_OPTS=(-y -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold")

echo "[1/5] Updating package repositories and upgrading installed tools..."
pkg update -y
pkg upgrade "${APT_OPTS[@]}"

echo "[2/5] Installing version control, search, runtime, and background session tools..."
pkg install "${APT_OPTS[@]}" git curl ripgrep tmux nodejs-lts termux-api

echo "[3/5] Installing the native Android coding agent..."
if pkg install "${APT_OPTS[@]}" codex; then
    # Remove any legacy community wrapper so the official native binary takes priority
    npm uninstall -g @mmmbuto/codex-cli-termux >/dev/null 2>&1 || true
    hash -r
else
    echo "Official package unavailable on current mirror; installing Android-compiled fallback..."
    npm install -g @mmmbuto/codex-cli-termux
fi

echo "[4/5] Creating internal workspace and background host launcher..."
# Keep code inside internal terminal storage; Android shared storage blocks execution and links
mkdir -p ~/projects

cat << 'HOST_EOF' > ~/codex-host.sh
#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

# Prevent Android power management from suspending the background session
termux-wake-lock 2>/dev/null || true

SESSION="codex-host"
if ! tmux has-session -t "$SESSION" 2>/dev/null; then
    tmux new-session -d -s "$SESSION" -c "$HOME/projects"
fi

echo "Starting background remote-control service..."
codex remote-control start || true

echo "Generating temporary mobile pairing code..."
codex remote-control pair
HOST_EOF

chmod +x ~/codex-host.sh

echo "[5/5] Verifying installation and starting account sign-in..."
codex --version

if ! codex login status >/dev/null 2>&1; then
    echo ""
    echo "Ensure 'Device code authorization' is turned on under Settings -> Security in your account."
    echo "Follow the link and one-time code below in your Android browser:"
    codex login --device-auth
fi

echo ""
echo "Setup complete. Run ~/codex-host.sh anytime to start the background host and print a pairing code."
