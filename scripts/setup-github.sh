#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
APT_OPTS=(-y -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold")

echo "[1/5] Installing Git, OpenSSH, GitHub CLI, and clipboard utilities..."
pkg update -y
pkg upgrade "${APT_OPTS[@]}"
pkg install "${APT_OPTS[@]}" git openssh gh termux-api

echo "[2/5] Configuring global Git identity and repository defaults..."
git config --global user.name "Thomas Daniel Ford"
git config --global user.email "tomasdomhnallford@gmail.com"
git config --global github.user "thomathy4"
git config --global init.defaultBranch main
git config --global pull.rebase false
git config --global core.editor nano

echo "[3/5] Generating dedicated GitHub SSH key and configuring ~/.ssh/config..."
mkdir -p ~/.ssh
chmod 700 ~/.ssh

KEY_PATH="$HOME/.ssh/github_ed25519"
if [ ! -f "$KEY_PATH" ]; then
    ssh-keygen -t ed25519 -N "" -f "$KEY_PATH" -C "thomathy4-termux"
fi
chmod 600 "$KEY_PATH"
chmod 644 "${KEY_PATH}.pub"

touch ~/.ssh/config
chmod 600 ~/.ssh/config
sed -i '/# >>> github-ssh-config >>>/,/# <<< github-ssh-config <<</d' ~/.ssh/config
cat << 'SSH_EOF' >> ~/.ssh/config
# >>> github-ssh-config >>>
Host github.com
    HostName github.com
    User git
    IdentityFile ~/.ssh/github_ed25519
    IdentitiesOnly yes
# <<< github-ssh-config <<<
SSH_EOF

if command -v termux-clipboard-set >/dev/null 2>&1; then
    termux-clipboard-set < "${KEY_PATH}.pub" 2>/dev/null || true
fi

echo "[4/5] Authenticating GitHub account (thomathy4) and registering public key..."
if ! gh auth status >/dev/null 2>&1; then
    echo "Open the link below in your Android browser and enter the displayed one-time code:"
    gh auth login --hostname github.com --git-protocol ssh --web --scopes "repo,read:org,admin:public_key"
fi

gh auth setup-git
gh ssh-key add "${KEY_PATH}.pub" --title "Termux-Android-$(date +%Y%m%d)" 2>/dev/null || true

echo "[5/5] Verifying SSH authentication with GitHub..."
ssh -o StrictHostKeyChecking=accept-new -T git@github.com || true

echo ""
echo "=== GITHUB PUBLIC KEY (backup copy if manual paste is ever needed) ==="
cat "${KEY_PATH}.pub"
echo ""
echo "GitHub configuration complete for thomathy4. You can now clone and push repositories inside ~/projects."
