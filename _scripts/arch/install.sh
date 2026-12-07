#!/usr/bin/env bash
set -euo pipefail

# yay
# sudo pacman -S --needed git base-devel && git clone https://aur.archlinux.org/yay.git && cd yay && makepkg -si

# tools
yay -S neovim \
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
  starship \
  zoxide \
  xclip \
  darkman

# env
yay -S hyprland \
  hyprcwd-git \
  hypridle \
  hyprlock \
  hyprpaper \
  hyprshot \
  waybar \
  wofi \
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
  polkit-kde-agent \
  xdg-desktop-portal-hyprland \
  xdg-desktop-portal-gtk \
  cmake \
  meson \
  cpio

# Hyprspace plugin (macOS Mission Control workspace overview)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
bash "$SCRIPT_DIR/../../hyprland/.config/hypr/build-hyprspace.sh"

# work
yay -S aws-cli-v2 \
  aws-session-manager-plugin \
  google-chrome \
  slack-desktop \
  postman-bin \
  telegram-desktop
