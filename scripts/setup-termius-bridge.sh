#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
APT_OPTS=(-y -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold")

echo "[1/5] Installing local secure-shell server and device utilities..."
pkg update -y
pkg install "${APT_OPTS[@]}" openssh termux-api

echo "[2/5] Configuring local loopback access on port 8022..."
ssh-keygen -A
SSHD_CFG="$PREFIX/etc/ssh/sshd_config"
sed -i '/^[#[:space:]]*\(Port\|ListenAddress\|PubkeyAuthentication\|PasswordAuthentication\)[[:space:]]/d' "$SSHD_CFG"
cat << 'CFG_EOF' >> "$SSHD_CFG"
Port 8022
ListenAddress 127.0.0.1
PubkeyAuthentication yes
PasswordAuthentication yes
CFG_EOF

echo "[3/5] Generating passwordless cryptographic key pair..."
mkdir -p ~/.ssh
chmod 700 ~/.ssh
KEY_PATH="$HOME/.ssh/termius_ed25519"
if [ ! -f "$KEY_PATH" ]; then
    ssh-keygen -t ed25519 -N "" -f "$KEY_PATH" -C "termius-local"
fi
touch ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
grep -qxF "$(cat "${KEY_PATH}.pub")" ~/.ssh/authorized_keys || cat "${KEY_PATH}.pub" >> ~/.ssh/authorized_keys

echo "[4/5] Configuring automatic background startup..."
AUTO_BLOCK='# Auto-start local secure-shell server
termux-wake-lock 2>/dev/null || true
pgrep -x sshd >/dev/null 2>&1 || sshd'

touch ~/.bashrc
if ! grep -q "Auto-start local secure-shell server" ~/.bashrc; then
    printf "\n%s\n" "$AUTO_BLOCK" >> ~/.bashrc
fi

mkdir -p ~/.termux/boot
cat << 'BOOT_EOF' > ~/.termux/boot/start-sshd
#!/data/data/com.termux/files/usr/bin/bash
termux-wake-lock 2>/dev/null || true
pgrep -x sshd >/dev/null 2>&1 || sshd
BOOT_EOF
chmod +x ~/.termux/boot/start-sshd

echo "[5/5] Starting background server and preparing credentials..."
pkill -x sshd 2>/dev/null || true
termux-wake-lock 2>/dev/null || true
sshd

echo ""
echo "Enter a fallback login password (optional if you import the private key below):"
passwd || true

if command -v termux-clipboard-set >/dev/null 2>&1; then
    termux-clipboard-set < "$KEY_PATH" 2>/dev/null || true
fi

echo ""
echo "=== MOBILE CLIENT HOST SETTINGS ==="
echo "Address         : 127.0.0.1"
echo "Port            : 8022"
echo "Username        : $(whoami)"
echo "Startup Command : ~/codex-host.sh"
echo ""
echo "=== PRIVATE KEY (copied to clipboard if device add-on is installed) ==="
cat "$KEY_PATH"
