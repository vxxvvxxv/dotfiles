#!/usr/bin/env bash
set -euo pipefail

# yay
# sudo pacman -S --needed git base-devel && git clone https://aur.archlinux.org/yay.git && cd yay && makepkg -si

# sync official repos first (avoid 404s and partial upgrades)
sudo pacman -Syu

# tools
yay -S --needed neovim \
  ttf-nerd-fonts-symbols \
  ttf-jetbrains-mono-nerd \
  ttf-cascadia-code-nerd \
  ttf-space-mono-nerd \
  ghostty \
  foot \
  keepassxc \
  lazygit \
  lazysql \
  lazydocker \
  lazyssh \
  vi-mongo \
  kubectl \
  k9s \
  fzf \
  yazi \
  go \
  golangci-lint \
  rustup \
  python \
  nodejs \
  npm \
  bottom \
  gdu \
  ripgrep \
  tree-sitter \
  tree-sitter-cli \
  git \
  curl \
  wget \
  unzip \
  stow \
  pacman-contrib \
  starship \
  zoxide \
  xclip \
  darkman

# env
yay -S --needed hyprland \
  hyprcwd-git \
  hypridle \
  hyprlock \
  hyprpaper \
  hyprshot \
  hyprsunset \
  hyprpicker \
  awww \
  waybar \
  fuzzel \
  cliphist \
  satty \
  rofimoji \
  wtype \
  wf-recorder \
  grim \
  slurp \
  tesseract \
  tesseract-data-rus \
  tesseract-data-eng \
  kanshi \
  catppuccin-cursors-mocha \
  bibata-cursor-theme-bin \
  python-gobject \
  python-cairo \
  gtk4 \
  libadwaita \
  swaync \
  swayosd \
  ddcutil \
  socat \
  wl-clipboard \
  playerctl \
  mpv \
  polkit-kde-agent \
  xdg-desktop-portal-hyprland \
  xdg-desktop-portal-gtk \
  cmake \
  meson \
  cpio

# Hyprspace plugin (macOS Mission Control workspace overview)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
bash "$SCRIPT_DIR/../../hyprland/.config/hypr/build-hyprspace.sh"

# pritunl official pacman repo (AUR pritunl-client-electron is outdated; pritunl-client-bin is CLI-only)
if ! grep -q '^\[pritunl\]' /etc/pacman.conf; then
  sudo tee -a /etc/pacman.conf >/dev/null <<'EOF'

[pritunl]
Server = https://repo.pritunl.com/stable/pacman
EOF
  curl -fsSL https://raw.githubusercontent.com/pritunl/pgp/master/pritunl_repo_pub.asc | sudo pacman-key --add -
  sudo pacman-key --lsign-key 7568D9BB55FF9E5287D586017AE645C0CF8E292A
  sudo pacman -Sy
fi

# work
yay -S --needed aws-cli-v2 \
  aws-session-manager-plugin \
  google-chrome \
  slack-desktop \
  postman-bin \
  telegram-desktop \
  wireguard-tools \
  pritunl/pritunl-client-electron

sudo systemctl enable --now pritunl-client.service
