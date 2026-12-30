#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PATCH_FILE="$SCRIPT_DIR/../patches/epson-escpr2-cups-2.4.21.patch"
PPD_PATH="/usr/share/ppd/epson-inkjet-printer-escpr2/Epson-L8050_Series-epson-escpr2-en.ppd"
PRINTER_NAME="Epson_L8050"
DEFAULT_PRINTER_IP="192.168.2.64"

echo "=== Setting up printer ($PRINTER_NAME) ==="

# 1) Official Arch printing & discovery packages
sudo pacman -S --needed --noconfirm \
  base-devel \
  git \
  cups \
  cups-filters \
  cups-pdf \
  ghostscript \
  avahi \
  nss-mdns \
  gutenprint \
  foomatic-db \
  foomatic-db-ppds \
  foomatic-db-nonfree \
  foomatic-db-nonfree-ppds \
  system-config-printer

# 2) Build & install patched epson-inkjet-printer-escpr2 (fixes CUPS 2.4.21+ blank page regression)
NEED_BUILD=true
if pacman -Q epson-inkjet-printer-escpr2 &>/dev/null; then
  INSTALLED_VER="$(pacman -Q epson-inkjet-printer-escpr2 | awk '{print $2}')"
  INSTALLED_REL="${INSTALLED_VER##*-}"
  if [[ "$INSTALLED_REL" == *.* || "$INSTALLED_REL" == "2" ]]; then
    echo "-> epson-inkjet-printer-escpr2 ($INSTALLED_VER): already installed with CUPS 2.4.21+ patch"
    NEED_BUILD=false
  fi
fi

if $NEED_BUILD; then
  echo "-> Building patched epson-inkjet-printer-escpr2 from AUR..."
  BUILD_DIR="$(mktemp -d)"
  trap 'rm -rf "$BUILD_DIR"' EXIT

  git clone --depth=1 https://aur.archlinux.org/epson-inkjet-printer-escpr2.git "$BUILD_DIR/pkg"
  cp "$PATCH_FILE" "$BUILD_DIR/pkg/cups_read_line.patch"

  for cached_tar in "$HOME/.cache/yay/epson-inkjet-printer-escpr2"/epson-inkjet-printer-escpr2-*.tar.gz; do
    if [ -f "$cached_tar" ]; then
      cp -n "$cached_tar" "$BUILD_DIR/pkg/" || true
    fi
  done

  ORIG_REL="$(awk -F= '/^pkgrel=/{print $2; exit}' "$BUILD_DIR/pkg/PKGBUILD")"
  sed -i "s/tar xvf \"\\\$pkgname-\\\$pkgver-\\\$pkgrel.tar.gz\"/tar xvf \"\\\$pkgname-\\\$pkgver-${ORIG_REL}.tar.gz\"/" "$BUILD_DIR/pkg/PKGBUILD"
  sed -i "s/^pkgrel=.*/pkgrel=${ORIG_REL}.1/" "$BUILD_DIR/pkg/PKGBUILD"
  sed -i '/patch -p1 -i "\${srcdir}\/bug_x86_64.patch"/a \  patch -p1 -i "${startdir}/cups_read_line.patch"' "$BUILD_DIR/pkg/PKGBUILD"

  (cd "$BUILD_DIR/pkg" && makepkg -sf --noconfirm)

  PKG_FILE="$(find "$BUILD_DIR/pkg" -maxdepth 1 -name 'epson-inkjet-printer-escpr2-[0-9]*.pkg.tar.*' ! -name '*-debug-*' | head -n 1)"
  sudo pacman -U --noconfirm "$PKG_FILE"
fi

# 3) Ensure mDNS resolution in /etc/nsswitch.conf
if [ -f /etc/nsswitch.conf ] && ! grep -q 'mdns_minimal' /etc/nsswitch.conf; then
  echo "-> Enabling mdns_minimal in /etc/nsswitch.conf"
  sudo sed -i '/^hosts:/ s/resolve/mdns_minimal [NOTFOUND=return] resolve/' /etc/nsswitch.conf
fi

# 4) Enable & start Avahi and CUPS services
sudo systemctl enable --now avahi-daemon.service
sudo systemctl enable --now cups.service

# 5) Configure or refresh Epson_L8050 queue in CUPS
if [ -f "$PPD_PATH" ]; then
  if lpstat -p "$PRINTER_NAME" &>/dev/null; then
    echo "-> Refreshing PPD for existing CUPS queue $PRINTER_NAME"
    sudo lpadmin -p "$PRINTER_NAME" -P "$PPD_PATH"
    sudo cupsenable "$PRINTER_NAME" || true
    sudo cupsaccept "$PRINTER_NAME" || true
  else
    echo "-> Discovering $PRINTER_NAME..."
    DISCOVERED_URI="$(sudo lpinfo -v 2>/dev/null | awk '/L8050/{print $2; exit}' || true)"
    if [ -z "$DISCOVERED_URI" ]; then
      if [ -t 0 ]; then
        read -r -p "   Printer URI or IP [default: ${DEFAULT_PRINTER_IP}, 's' to skip]: " USER_URI
        USER_URI="${USER_URI:-$DEFAULT_PRINTER_IP}"
        if [[ "$USER_URI" != "s" && "$USER_URI" != "S" ]]; then
          if [[ "$USER_URI" == *"://"* ]]; then
            DISCOVERED_URI="$USER_URI"
          else
            DISCOVERED_URI="socket://${USER_URI}:9100"
          fi
        fi
      else
        DISCOVERED_URI="socket://${DEFAULT_PRINTER_IP}:9100"
      fi
    fi

    if [ -n "$DISCOVERED_URI" ]; then
      echo "-> Registering $PRINTER_NAME at $DISCOVERED_URI"
      sudo lpadmin -p "$PRINTER_NAME" -E -v "$DISCOVERED_URI" -P "$PPD_PATH" -D "Epson L8050" -o PageSize=A4
      if ! lpstat -d 2>/dev/null | grep -q ':'; then
        sudo lpadmin -d "$PRINTER_NAME" || true
      fi
    else
      echo "-> Skipped CUPS queue registration (run again when printer is reachable)"
    fi
  fi
fi
