#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PATCH_FILE="$SCRIPT_DIR/../patches/epson-escpr2-cups-2.4.21.patch"
PPD_PATH="/usr/share/ppd/epson-inkjet-printer-escpr2/Epson-L8050_Series-epson-escpr2-en.ppd"
STAMP_FILE="/usr/local/share/epson-escpr2-cupsfix.stamp"
PRINTER_NAME="Epson_L8050"
DEFAULT_PRINTER_IP="192.168.2.64"

echo "=== Setting up printer ($PRINTER_NAME) ==="

APT_PACKAGES=(
  build-essential
  git
  curl
  autoconf
  automake
  libtool
  libcups2-dev
  libcupsimage2-dev
  cups
  cups-filters
  printer-driver-cups-pdf
  ghostscript
  avahi-daemon
  libnss-mdns
  system-config-printer
)

MISSING=()
for pkg in "${APT_PACKAGES[@]}"; do
  if ! dpkg -s "$pkg" &>/dev/null; then
    MISSING+=("$pkg")
  fi
done
if [ ${#MISSING[@]} -gt 0 ]; then
  echo "-> Installing apt printing packages: ${MISSING[*]}"
  sudo apt-get update
  sudo apt-get install -y "${MISSING[@]}"
else
  echo "-> apt printing packages: all already installed"
fi

# Build & install patched epson-inkjet-printer-escpr2 from Epson upstream source
if [ -x /usr/lib/cups/filter/epson-escpr-wrapper2 ] && [ -f "$PPD_PATH" ] && [ -f "$STAMP_FILE" ]; then
  echo "-> epson-inkjet-printer-escpr2: already installed ($(cat "$STAMP_FILE"))"
else
  echo "-> Building patched epson-inkjet-printer-escpr2..."
  BUILD_DIR="$(mktemp -d)"
  trap 'rm -rf "$BUILD_DIR"' EXIT

  git clone --depth=1 https://aur.archlinux.org/epson-inkjet-printer-escpr2.git "$BUILD_DIR/aur"
  PKGVER="$(awk -F= '/^pkgver=/{print $2; exit}' "$BUILD_DIR/aur/PKGBUILD")"
  PKGREL="$(awk -F= '/^pkgrel=/{print $2; exit}' "$BUILD_DIR/aur/PKGBUILD")"
  SRC_URL="$(grep -oP "https://[^'\"]+epson-inkjet-printer-escpr2-[^'\"]+\\.tar\\.gz" "$BUILD_DIR/aur/PKGBUILD" | head -n 1)"

  curl -fsSL --user-agent Firefox "$SRC_URL" -o "$BUILD_DIR/src.tar.gz"
  tar -xzf "$BUILD_DIR/src.tar.gz" -C "$BUILD_DIR"

  cd "$BUILD_DIR/epson-inkjet-printer-escpr2-${PKGVER}"
  patch -p1 < "$BUILD_DIR/aur/bug_x86_64.patch"
  patch -p1 < "$PATCH_FILE"

  autoreconf -f -i
  ./configure --prefix=/usr \
              --with-cupsfilterdir=/usr/lib/cups/filter \
              --with-cupsppddir=/usr/share/ppd
  make -j"$(nproc)"
  sudo make install
  sudo ldconfig
  echo "${PKGVER}-${PKGREL}.cupsfix" | sudo tee "$STAMP_FILE" >/dev/null
fi

sudo systemctl enable --now avahi-daemon.service
sudo systemctl enable --now cups.service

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
