#!/bin/bash
# Mac setup after reset. Safe to re-run.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "==> Git config"
read -r -p "Git user name: " GIT_NAME
read -r -p "Git user email: " GIT_EMAIL
if [ -z "$GIT_NAME" ] || [ -z "$GIT_EMAIL" ]; then
  echo "Name and email must not be empty." >&2
  exit 1
fi
git config --global user.name "$GIT_NAME"
git config --global user.email "$GIT_EMAIL"

echo "==> Homebrew"
if ! command -v brew >/dev/null 2>&1 && [ ! -x /opt/homebrew/bin/brew ]; then
  # The installer also installs Xcode Command Line Tools if they are missing
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

if ! grep -q 'brew shellenv' ~/.zprofile 2>/dev/null; then
  echo >> ~/.zprofile
  echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile
fi
eval "$(/opt/homebrew/bin/brew shellenv)"

echo "==> Brewfile (Firefox, VS Code, Claude, fnm, python, uv)"
brew bundle --file="$SCRIPT_DIR/Brewfile"

echo "==> Node 24 via fnm"
if ! grep -q 'fnm env' ~/.zshrc 2>/dev/null; then
  echo 'eval "$(fnm env --use-on-cd --shell zsh)"' >> ~/.zshrc
fi
eval "$(fnm env --use-on-cd --shell zsh)"
fnm install 24
fnm default 24

echo "==> Firefox user.js"
if [ ! -d "$HOME/firefox_user.js" ]; then
  git clone https://github.com/imyaxx/firefox_user.js.git "$HOME/firefox_user.js"
else
  echo "already cloned: ~/firefox_user.js"
fi

echo "==> macOS defaults"
# Screenshots: home folder, png, no shadow, no date in name
defaults write com.apple.screencapture location -string "$HOME"
defaults write com.apple.screencapture type -string "png"
defaults write com.apple.screencapture disable-shadow -bool true
defaults write com.apple.screencapture include-date -bool false
killall SystemUIServer || true

# Dock: autohide without delay
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock autohide-delay -float 0
killall Dock || true

# Finder: always show file extensions
defaults write NSGlobalDomain AppleShowAllExtensions -bool true
killall Finder || true

echo "==> Versions"
node --version
npm --version
python3 --version
uv --version

cat <<EOF

Done. Manual steps left:
  1. SSH key:  ssh-keygen -t ed25519 -C "$GIT_EMAIL"
     then add to ~/.ssh/config:
       Host github.com
         AddKeysToAgent yes
         IdentityFile ~/.ssh/id_ed25519
     pbcopy < ~/.ssh/id_ed25519.pub   (paste into GitHub)
     ssh -T git@github.com
  2. Launch Firefox once, open about:support -> Profile Folder,
     and copy ~/firefox_user.js/user.js into that profile folder.
EOF
