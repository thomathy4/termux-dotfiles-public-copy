#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
APT_OPTS=(-y -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold")

echo "[1/6] Updating repositories and installing core tools..."
pkg update -y
pkg upgrade "${APT_OPTS[@]}"
pkg install "${APT_OPTS[@]}" git curl wget openssh tmux ripgrep jq termux-api nodejs-lts python

echo "[2/6] Linking Android shared storage..."
[ -d "$HOME/storage" ] || termux-setup-storage || true

echo "[3/6] Configuring terminal appearance and extra-keys toolbar..."
mkdir -p ~/.termux
cat << 'PROP_EOF' > ~/.termux/termux.properties
bell-character = ignore
use-black-ui = true
extra-keys = [['ESC','/','-','HOME','UP','END','PGUP'],['TAB','CTRL','ALT','LEFT','DOWN','RIGHT','PGDN']]
PROP_EOF
termux-reload-settings 2>/dev/null || true

echo "[4/6] Configuring local loopback secure-shell access (127.0.0.1:8022)..."
ssh-keygen -A
SSHD_CFG="$PREFIX/etc/ssh/sshd_config"
sed -i '/^[#[:space:]]*\(Port\|ListenAddress\|PubkeyAuthentication\|PasswordAuthentication\)[[:space:]]/d' "$SSHD_CFG"
cat << 'CFG_EOF' >> "$SSHD_CFG"
Port 8022
ListenAddress 127.0.0.1
PubkeyAuthentication yes
PasswordAuthentication yes
CFG_EOF

mkdir -p ~/.ssh && chmod 700 ~/.ssh
KEY_PATH="$HOME/.ssh/termius_ed25519"
[ -f "$KEY_PATH" ] || ssh-keygen -t ed25519 -N "" -f "$KEY_PATH" -C "termius-local"
touch ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys
grep -qxF "$(cat "${KEY_PATH}.pub")" ~/.ssh/authorized_keys || cat "${KEY_PATH}.pub" >> ~/.ssh/authorized_keys

echo "[5/6] Configuring shell environment and background auto-start..."
touch ~/.bashrc
sed -i '/# >>> termux-auto-config >>>/,/# <<< termux-auto-config <<</d' ~/.bashrc
cat << 'RC_EOF' >> ~/.bashrc
# >>> termux-auto-config >>>
export EDITOR=nano
alias ll='ls -la'
alias gs='git status'
termux-wake-lock 2>/dev/null || true
pgrep -x sshd >/dev/null 2>&1 || sshd
# <<< termux-auto-config <<<
RC_EOF

mkdir -p ~/.termux/boot
cat << 'BOOT_EOF' > ~/.termux/boot/start-services
#!/data/data/com.termux/files/usr/bin/bash
termux-wake-lock 2>/dev/null || true
pgrep -x sshd >/dev/null 2>&1 || sshd
BOOT_EOF
chmod +x ~/.termux/boot/start-services

echo "[6/6] Saving version-controlled configuration snapshot..."
mkdir -p ~/termux-dotfiles/.termux/boot
cp ~/.bashrc ~/termux-dotfiles/.bashrc
cp ~/.termux/termux.properties ~/termux-dotfiles/.termux/termux.properties
cp ~/.termux/boot/start-services ~/termux-dotfiles/.termux/boot/start-services
cp ~/bootstrap-termux.sh ~/termux-dotfiles/bootstrap-termux.sh
cd ~/termux-dotfiles
if [ ! -d .git ]; then
    git init -q
    git config user.name "Termux Auto"
    git config user.email "termux@local"
fi
git add .
git commit -qm "Update Termux configuration" || true

pkill -x sshd 2>/dev/null || true
termux-wake-lock 2>/dev/null || true
sshd

echo ""
echo "Termux automation complete. Loopback SSH active at 127.0.0.1:8022 for user: $(whoami)"
