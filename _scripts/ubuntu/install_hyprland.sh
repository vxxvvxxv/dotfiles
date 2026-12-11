#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Ubuntu (amd64 / arm64) installer for Hyprland 0.57+ (Lua config support)
# and the full desktop ecosystem matching _scripts/arch/install.sh.
#
# Installs Hyprland + fresh hypr* libs self-contained into /opt/hyprland
# (so Ubuntu's system apt libraries remain untouched and conflict-free),
# symlinks binaries to /usr/local/bin, and registers the GDM/SDDM Wayland session.
#
# Usage:
#   bash _scripts/ubuntu/install_hyprland.sh [--rebuild]
# ==============================================================================

FORCE_REBUILD=false
if [[ "${1:-}" == "--rebuild" ]]; then
    FORCE_REBUILD=true
fi

PREFIX="/opt/hyprland"
JOBS="$(nproc)"

# Compatible release set for Hyprland 0.57.x (native Lua config hl.*)
WAYLAND_PROTOCOLS_TAG="${WAYLAND_PROTOCOLS_TAG:-1.49}"
HYPRLAND_PROTOCOLS_TAG="${HYPRLAND_PROTOCOLS_TAG:-v0.8.0}"
HYPRWAYLAND_SCANNER_TAG="${HYPRWAYLAND_SCANNER_TAG:-v0.4.6}"
HYPRUTILS_TAG="${HYPRUTILS_TAG:-v0.14.4}"
HYPRLANG_TAG="${HYPRLANG_TAG:-v0.6.8}"
HYPRCURSOR_TAG="${HYPRCURSOR_TAG:-v0.1.14}"
HYPRGRAPHICS_TAG="${HYPRGRAPHICS_TAG:-v0.8.0}"
HYPRWIRE_TAG="${HYPRWIRE_TAG:-v0.3.1}"
AQUAMARINE_TAG="${AQUAMARINE_TAG:-v0.16.0}"
HYPRTOOLKIT_TAG="${HYPRTOOLKIT_TAG:-v0.7.0}"
HYPRLAND_GUIUTILS_TAG="${HYPRLAND_GUIUTILS_TAG:-v0.2.2}"
HYPRLAND_TAG="${HYPRLAND_TAG:-v0.57.2}"
HYPRLAND_VER="${HYPRLAND_TAG#v}"
DARKMAN_TAG="${DARKMAN_TAG:-v2.3.1}"
FOOT_TAG="${FOOT_TAG:-1.26.1}"

# Authenticate sudo upfront once and keep the credential alive during compilation
sudo -v
while true; do sudo -n true; sleep 50; kill -0 "$$" || exit; done 2>/dev/null &
SUDO_KEEPALIVE_PID=$!
cleanup_all() {
    kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true
    if [ -n "${BUILD_ROOT:-}" ] && [ -d "${BUILD_ROOT:-}" ]; then
        rm -rf "$BUILD_ROOT"
    fi
}
trap cleanup_all EXIT

install_missing_apt() {
    local label="$1"
    shift
    local missing=()
    for pkg in "$@"; do
        if ! dpkg -s "$pkg" &>/dev/null; then
            missing+=("$pkg")
        fi
    done
    if [ "${#missing[@]}" -gt 0 ]; then
        echo "-> $label: installing ${missing[*]}"
        sudo apt-get update
        sudo apt-get install -y "${missing[@]}"
    else
        echo "-> $label: all already installed"
    fi
}

install_available_apt() {
    local label="$1"
    shift
    local missing=()
    local checked_update=false
    for pkg in "$@"; do
        if dpkg -s "$pkg" &>/dev/null; then
            continue
        fi
        if ! apt-cache show "$pkg" &>/dev/null; then
            if ! $checked_update; then
                sudo apt-get update >/dev/null 2>&1 || true
                checked_update=true
            fi
        fi
        if apt-cache show "$pkg" &>/dev/null; then
            missing+=("$pkg")
        else
            echo "   [apt] $pkg not available in current Ubuntu repos (will use fallback if configured)"
        fi
    done
    if [ "${#missing[@]}" -gt 0 ]; then
        echo "-> $label: installing ${missing[*]}"
        if ! $checked_update; then
            sudo apt-get update
        fi
        sudo apt-get install -y "${missing[@]}"
    else
        echo "-> $label: all available apt packages already installed"
    fi
}

export PATH="$HOME/.cargo/bin:$HOME/go/bin:$PATH"

echo "=== Installing Hyprland ecosystem runtime packages ==="
RUNTIME_PACKAGES=(
    hyprlock
    hypridle
    hyprpaper
    xdg-desktop-portal-hyprland
    xdg-desktop-portal-gtk
    waybar
    foot
    sway-notification-center
    swayosd
    wl-clipboard
    socat
    playerctl
    ddcutil
    brightnessctl
    grim
    slurp
    jq
    libnotify-bin
    pavucontrol
    dolphin
    kio-extras
    qt6-wayland
    polkit-kde-agent-1
    hyprpolkitagent
    breeze-gtk-theme
    breeze-icon-theme
    kde-cli-tools
    libkf6config-bin
    sound-theme-freedesktop
    fonts-font-awesome
    fonts-firacode
    fonts-jetbrains-mono
    network-manager-gnome
    blueman
    python3-gi
    python3-gi-cairo
    python3-cairo
    gir1.2-gtk-4.0
    gir1.2-adw-1
    tesseract-ocr
    tesseract-ocr-rus
    tesseract-ocr-eng
)
install_missing_apt "hyprland runtime packages" "${RUNTIME_PACKAGES[@]}"

EXTRA_APT_PACKAGES=(
    fuzzel
    cliphist
    rofimoji
    wtype
    wf-recorder
    kanshi
    hyprpicker
    hyprsunset
)
install_available_apt "hyprland productivity utilities" "${EXTRA_APT_PACKAGES[@]}"

# --- Build Hyprland 0.57+ & hyprland-guiutils into /opt/hyprland ---
echo "=== Checking Hyprland ($HYPRLAND_TAG) & hyprland-guiutils ($HYPRLAND_GUIUTILS_TAG) ==="
NEED_BUILD=true
if ! $FORCE_REBUILD && [ -x "$PREFIX/bin/Hyprland" ] && [ -x "$PREFIX/bin/hyprland-dialog" ]; then
    INSTALLED_VER="$("$PREFIX/bin/Hyprland" --version 2>/dev/null | head -n1 || true)"
    if [[ "$INSTALLED_VER" == *"$HYPRLAND_VER"* ]]; then
        echo "   already installed: $INSTALLED_VER (+ hyprland-guiutils)"
        NEED_BUILD=false
    fi
fi

if $NEED_BUILD; then
    BUILD_PACKAGES=(
        cmake
        ninja-build
        meson
        pkgconf
        gcc
        g++
        python3
        git
        xxd
        scdoc
        hwdata
        libgl1-mesa-dev
        libgles-dev
        libegl-dev
        libgbm-dev
        glslang-dev
        glslang-tools
        libxkbcommon-dev
        uuid-dev
        libwayland-dev
        libwayland-bin
        libcairo2-dev
        libpango1.0-dev
        libpixman-1-dev
        libdrm-dev
        libudev-dev
        libinput-dev
        libseat-dev
        libdisplay-info-dev
        libeis-dev
        libxcb1-dev
        libxcb-render0-dev
        libxcb-xfixes0-dev
        libxcb-icccm4-dev
        libxcb-composite0-dev
        libxcb-res0-dev
        libxcb-errors-dev
        libxcb-ewmh-dev
        libxcb-shm0-dev
        libxcursor-dev
        libtomlplusplus-dev
        libre2-dev
        libreadline-dev
        libmuparser-dev
        liblcms2-dev
        libglaze-dev
        liblua5.5-dev
        libcanberra-dev
        libudis86-dev
        libzip-dev
        librsvg2-dev
        libjpeg-dev
        libwebp-dev
        libjxl-dev
        libmagic-dev
        libpng-dev
        libheif-dev
        libgif-dev
        libpugixml-dev
        libffi-dev
        libglib2.0-dev
        libiniparser-dev
        libabsl-dev
        libfontconfig-dev
    )
    install_missing_apt "hyprland build dependencies" "${BUILD_PACKAGES[@]}"

    sudo mkdir -p "$PREFIX"
    sudo chown -R "$USER:$(id -gn)" "$PREFIX"
    mkdir -p "$PREFIX/.stamps"
    if $FORCE_REBUILD; then
        rm -f "$PREFIX/.stamps/"*
    fi

    BUILD_ROOT="$(mktemp -d /tmp/hyprland-build.XXXXXX)"

    export PATH="$PREFIX/bin:$PATH"
    export PKG_CONFIG_PATH="$PREFIX/lib/pkgconfig:$PREFIX/share/pkgconfig:${PKG_CONFIG_PATH:-}"
    export LD_LIBRARY_PATH="$PREFIX/lib:${LD_LIBRARY_PATH:-}"

    # Remove --strict from wayland-protocols enum-header generation (wayland-scanner 1.24 DTD vs 1.49 XML)
    build_meson() {
        local name="$1" url="$2" tag="$3"
        shift 3
        local stamp="$PREFIX/.stamps/${name}-${tag}"
        if [ -f "$stamp" ]; then
            echo "-> [build] $name ($tag): cached"
            return
        fi
        echo "-> [build] $name ($tag)"
        git -c advice.detachedHead=false clone --depth 1 --branch "$tag" "$url" "$BUILD_ROOT/$name"
        if [ -f "$BUILD_ROOT/$name/include/wayland-protocols/meson.build" ]; then
            sed -i "/'--strict',/d" "$BUILD_ROOT/$name/include/wayland-protocols/meson.build"
        fi
        meson setup "$BUILD_ROOT/$name/build" "$BUILD_ROOT/$name" \
            --prefix="$PREFIX" \
            --libdir=lib \
            --buildtype=release \
            "$@"
        ninja -C "$BUILD_ROOT/$name/build" -j"$JOBS" install
        touch "$stamp"
    }

    build_cmake() {
        local name="$1" url="$2" tag="$3"
        shift 3
        local stamp="$PREFIX/.stamps/${name}-${tag}"
        if [ -f "$stamp" ]; then
            echo "-> [build] $name ($tag): cached"
            return
        fi
        echo "-> [build] $name ($tag)"
        git -c advice.detachedHead=false clone --depth 1 --branch "$tag" --recursive "$url" "$BUILD_ROOT/$name"
        if [ "$name" = "Hyprland" ]; then
            # GCC 15 libstdc++ compatibility for C++23/26 std::ranges::starts_with & std::string::subview
            python3 - "$BUILD_ROOT/$name" <<'PY'
import pathlib, sys
root = pathlib.Path(sys.argv[1])
mf = root / "src/helpers/MiscFunctions.cpp"
if mf.exists():
    txt = mf.read_text()
    if "#include <algorithm>" not in txt:
        txt = txt.replace("#include <fstream>\n", "#include <fstream>\n#include <algorithm>\n", 1)
    txt = txt.replace(
        "std::ranges::starts_with(str_view, prefixes)",
        "(std::ranges::mismatch(str_view, prefixes).in2 == std::ranges::end(prefixes))",
    )
    mf.write_text(txt)
s1 = root / "src/ipc/s1/S1.cpp"
if s1.exists():
    txt = s1.read_text()
    txt = txt.replace("request.subview(i, 2)", "std::string_view(request).substr(i, 2)")
    s1.write_text(txt)
PY
        fi
        if [ "$name" = "hyprtoolkit" ]; then
            # Ubuntu packages libiniparser without a pkg-config .pc file + GCC 15 optional<Vector2D>::value_or fix
            python3 - "$BUILD_ROOT/$name" <<'PY'
import pathlib, sys
root = pathlib.Path(sys.argv[1])
cm = root / "CMakeLists.txt"
if cm.exists():
    txt = cm.read_text()
    txt = txt.replace("\n    iniparser\n", "\n")
    txt = txt.replace("PkgConfig::deps)", "PkgConfig::deps iniparser)\ntarget_include_directories(hyprtoolkit PRIVATE /usr/include/iniparser)")
    cm.write_text(txt)
for rel in ("src/element/columnLayout/ColumnLayout.cpp", "src/element/rowLayout/RowLayout.cpp"):
    f = root / rel
    if f.exists():
        f.write_text(f.read_text().replace(".value_or({ 0, 0 })", ".value_or(Hyprutils::Math::Vector2D{ 0, 0 })"))
PY
        fi
        cmake -S "$BUILD_ROOT/$name" -B "$BUILD_ROOT/$name/build" -G Ninja \
            -DCMAKE_BUILD_TYPE=Release \
            -DCMAKE_INSTALL_PREFIX="$PREFIX" \
            -DCMAKE_INSTALL_LIBDIR=lib \
            -DCMAKE_PREFIX_PATH="$PREFIX" \
            -DCMAKE_INSTALL_RPATH="$PREFIX/lib" \
            -DCMAKE_BUILD_WITH_INSTALL_RPATH=ON \
            -DBUILD_TESTING=OFF \
            "$@"
        cmake --build "$BUILD_ROOT/$name/build" -j"$JOBS"
        cmake --install "$BUILD_ROOT/$name/build"
        touch "$stamp"
    }

    build_meson "wayland-protocols"   "https://gitlab.freedesktop.org/wayland/wayland-protocols.git" "$WAYLAND_PROTOCOLS_TAG" -Dtests=false
    build_cmake "hyprland-protocols"  "https://github.com/hyprwm/hyprland-protocols.git"             "$HYPRLAND_PROTOCOLS_TAG"
    build_cmake "hyprwayland-scanner" "https://github.com/hyprwm/hyprwayland-scanner.git"            "$HYPRWAYLAND_SCANNER_TAG"
    build_cmake "hyprutils"           "https://github.com/hyprwm/hyprutils.git"                      "$HYPRUTILS_TAG"
    build_cmake "hyprlang"            "https://github.com/hyprwm/hyprlang.git"                       "$HYPRLANG_TAG"
    build_cmake "hyprcursor"          "https://github.com/hyprwm/hyprcursor.git"                     "$HYPRCURSOR_TAG"
    build_cmake "hyprgraphics"        "https://github.com/hyprwm/hyprgraphics.git"                   "$HYPRGRAPHICS_TAG"
    build_cmake "hyprwire"            "https://github.com/hyprwm/hyprwire.git"                       "$HYPRWIRE_TAG"
    build_cmake "aquamarine"          "https://github.com/hyprwm/aquamarine.git"                     "$AQUAMARINE_TAG"
    build_cmake "hyprtoolkit"         "https://github.com/hyprwm/hyprtoolkit.git"                    "$HYPRTOOLKIT_TAG"
    build_cmake "hyprland-guiutils"   "https://github.com/hyprwm/hyprland-guiutils.git"              "$HYPRLAND_GUIUTILS_TAG"
    build_cmake "Hyprland"            "https://github.com/hyprwm/Hyprland.git"                       "$HYPRLAND_TAG" -DNO_TESTS=ON
fi

if [ -d "$PREFIX" ]; then
    sudo chown -R root:root "$PREFIX"
fi

# Ensure binaries & Wayland session are linked into standard system locations
echo "-> linking Hyprland binaries & Wayland session"
for bin_path in "$PREFIX"/bin/*; do
    bin="$(basename "$bin_path")"
    case "$bin" in
        Hyprland|hyprland|hyprctl|hyprpm|start-hyprland|hyprcursor-util|hyprland-*)
            sudo ln -sf "$bin_path" "/usr/local/bin/$bin"
            ;;
    esac
done

if [ -f "$PREFIX/share/wayland-sessions/hyprland.desktop" ]; then
    sudo mkdir -p /usr/share/wayland-sessions
    sudo cp -f "$PREFIX/share/wayland-sessions/hyprland.desktop" /usr/share/wayland-sessions/hyprland.desktop
fi

if [ -f "$PREFIX/share/xdg-desktop-portal/hyprland-portals.conf" ]; then
    sudo mkdir -p /usr/share/xdg-desktop-portal
    sudo cp -f "$PREFIX/share/xdg-desktop-portal/hyprland-portals.conf" /usr/share/xdg-desktop-portal/hyprland-portals.conf
fi

# --- foot 1.26+ (Ubuntu 26.04 ships 1.25.0 which lacks [colors-dark] support) ---
echo "-> foot (>= 1.26 for [colors-dark])"
FOOT_CUR_VER="$(foot --version 2>/dev/null | grep -oP 'foot version:\s*\K[0-9]+\.[0-9]+(\.[0-9]+)?' || echo 0.0.0)"
if dpkg --compare-versions "$FOOT_CUR_VER" ge "1.26.0"; then
    echo "   already installed: foot $FOOT_CUR_VER"
else
    install_missing_apt "foot build deps" \
        meson ninja-build pkgconf scdoc \
        libpixman-1-dev libwayland-dev wayland-protocols \
        libxkbcommon-dev libfontconfig-dev libutf8proc-dev \
        libtllist-dev libfcft-dev
    FOOT_TMP="$(mktemp -d /tmp/foot.XXXXXX)"
    git -c advice.detachedHead=false clone --depth 1 --branch "$FOOT_TAG" "https://codeberg.org/dnkl/foot.git" "$FOOT_TMP"
    env -u PKG_CONFIG_PATH meson setup "$FOOT_TMP/build" "$FOOT_TMP" \
        --prefix=/usr/local \
        --buildtype=release \
        -Dtests=false \
        -Dterminfo=disabled \
        -Ddocs=disabled
    ninja -C "$FOOT_TMP/build" -j"$JOBS"
    sudo ninja -C "$FOOT_TMP/build" install
    rm -rf "$FOOT_TMP"
    hash -r
fi

# --- hyprshot ---
echo "-> hyprshot"
if command -v hyprshot &>/dev/null; then
    echo "   already installed"
else
    curl -fsSL "https://raw.githubusercontent.com/Gustash/Hyprshot/main/hyprshot" -o /tmp/hyprshot
    sudo install -m 0755 /tmp/hyprshot /usr/local/bin/hyprshot
    rm -f /tmp/hyprshot
fi

# --- hyprcwd ---
echo "-> hyprcwd"
if command -v hyprcwd &>/dev/null; then
    echo "   already installed"
else
    curl -fsSL "https://raw.githubusercontent.com/vilari-mickopf/hyprcwd/master/hyprcwd" -o /tmp/hyprcwd
    sudo install -m 0755 /tmp/hyprcwd /usr/local/bin/hyprcwd
    rm -f /tmp/hyprcwd
fi

# --- darkman ---
echo "-> darkman"
if command -v darkman &>/dev/null; then
    echo "   already installed: $(darkman --version 2>/dev/null || echo ok)"
else
    install_missing_apt "darkman build deps" golang-go scdoc make
    DARKMAN_TMP="$(mktemp -d /tmp/darkman.XXXXXX)"
    git -c advice.detachedHead=false clone --depth 1 --branch "$DARKMAN_TAG" "https://gitlab.com/WhyNotHugo/darkman.git" "$DARKMAN_TMP"
    make -C "$DARKMAN_TMP"
    sudo make -C "$DARKMAN_TMP" install PREFIX=/usr
    rm -rf "$DARKMAN_TMP"
fi
if systemctl --user show-environment &>/dev/null && systemctl --user list-unit-files darkman.service &>/dev/null; then
    systemctl --user daemon-reload || true
    systemctl --user enable --now darkman.service 2>/dev/null || true
fi

# --- cliphist (fallback via Go if missing from apt) ---
echo "-> cliphist"
if command -v cliphist &>/dev/null; then
    echo "   already installed"
else
    install_missing_apt "cliphist build deps" golang-go
    GOTOOLCHAIN=auto go install go.senan.xyz/cliphist@latest
    if [ -x "$HOME/go/bin/cliphist" ]; then
        sudo install -m 0755 "$HOME/go/bin/cliphist" /usr/local/bin/cliphist
    fi
fi

# --- rofimoji (fallback via pip if missing from apt) ---
echo "-> rofimoji"
if command -v rofimoji &>/dev/null; then
    echo "   already installed"
else
    python3 -m pip install --user --break-system-packages rofimoji || true
fi

# --- satty (Wayland screenshot annotator, Rust + GTK4) ---
echo "-> satty"
if command -v satty &>/dev/null; then
    echo "   already installed: $(satty --version 2>/dev/null || echo ok)"
else
    install_missing_apt "satty build deps" libgtk-4-dev libadwaita-1-dev libepoxy-dev pkgconf build-essential
    if ! command -v cargo &>/dev/null; then
        curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
        export PATH="$HOME/.cargo/bin:$PATH"
    fi
    cargo install --locked satty
    if [ -x "$HOME/.cargo/bin/satty" ]; then
        sudo install -m 0755 "$HOME/.cargo/bin/satty" /usr/local/bin/satty
    fi
fi

# --- awww (animated / smooth-transition Wayland wallpaper daemon, successor to swww) ---
echo "-> awww"
if command -v awww &>/dev/null && command -v awww-daemon &>/dev/null; then
    echo "   already installed: $(awww --version 2>/dev/null || echo ok)"
else
    install_missing_apt "awww build deps" build-essential pkgconf libwayland-dev wayland-protocols liblz4-dev
    if ! command -v cargo &>/dev/null; then
        curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
        export PATH="$HOME/.cargo/bin:$PATH"
    fi
    AWWW_TMP="$(mktemp -d /tmp/awww.XXXXXX)"
    git -c advice.detachedHead=false clone --depth 1 "https://codeberg.org/LGFae/awww.git" "$AWWW_TMP"
    (cd "$AWWW_TMP" && cargo build --release)
    for b in awww awww-daemon; do
        if [ -x "$AWWW_TMP/target/release/$b" ]; then
            sudo install -m 0755 "$AWWW_TMP/target/release/$b" "/usr/local/bin/$b"
        fi
    done
    rm -rf "$AWWW_TMP"
fi

# --- hyprpicker & hyprsunset (build against /opt/hyprland if not packaged in apt) ---
for htool in hyprpicker hyprsunset; do
    echo "-> $htool"
    if command -v "$htool" &>/dev/null; then
        echo "   already installed"
    else
        install_missing_apt "$htool build deps" cmake ninja-build pkgconf g++ libwayland-dev libpango1.0-dev libcairo2-dev libjpeg-dev
        HTOOL_TMP="$(mktemp -d "/tmp/${htool}.XXXXXX")"
        git -c advice.detachedHead=false clone --depth 1 "https://github.com/hyprwm/${htool}.git" "$HTOOL_TMP"
        (
            export PATH="$PREFIX/bin:$PATH"
            export PKG_CONFIG_PATH="$PREFIX/lib/pkgconfig:$PREFIX/share/pkgconfig:${PKG_CONFIG_PATH:-}"
            export LD_LIBRARY_PATH="$PREFIX/lib:${LD_LIBRARY_PATH:-}"
            cmake -S "$HTOOL_TMP" -B "$HTOOL_TMP/build" -G Ninja \
                -DCMAKE_BUILD_TYPE=Release \
                -DCMAKE_INSTALL_PREFIX="$PREFIX" \
                -DCMAKE_PREFIX_PATH="$PREFIX" \
                -DCMAKE_INSTALL_RPATH="$PREFIX/lib" \
                -DCMAKE_BUILD_WITH_INSTALL_RPATH=ON
            cmake --build "$HTOOL_TMP/build" -j"$JOBS"
        )
        sudo cmake --install "$HTOOL_TMP/build"
        if [ -x "$PREFIX/bin/$htool" ]; then
            sudo ln -sf "$PREFIX/bin/$htool" "/usr/local/bin/$htool"
        fi
        rm -rf "$HTOOL_TMP"
    fi
done

# --- Catppuccin Mocha & Latte Dark cursors ---
for ccur in catppuccin-mocha-dark-cursors catppuccin-latte-dark-cursors; do
    echo "-> $ccur"
    CURSOR_DIR="$HOME/.local/share/icons/$ccur"
    if [ -d "$CURSOR_DIR" ]; then
        echo "   already installed"
    else
        mkdir -p "$HOME/.local/share/icons" "$HOME/.icons"
        CURSOR_URL=$(curl -s https://api.github.com/repos/catppuccin/cursors/releases/latest | grep -oP '"browser_download_url":\s*"\K[^"]*'"${ccur}"'\.zip')
        if [ -n "$CURSOR_URL" ]; then
            curl -fsSL "$CURSOR_URL" -o "/tmp/${ccur}.zip"
            unzip -oq "/tmp/${ccur}.zip" -d "$HOME/.local/share/icons"
            rm -f "/tmp/${ccur}.zip"
            ln -sfn "$CURSOR_DIR" "$HOME/.icons/$ccur"
        fi
    fi
done

# --- Bibata Modern cursors (for Glass, Brutalist, Light & Sci-Fi HUD themes) ---
for bibata in Bibata-Modern-Ice Bibata-Modern-Amber Bibata-Modern-Classic; do
    echo "-> $bibata"
    BIBATA_DIR="$HOME/.local/share/icons/$bibata"
    if [ -d "$BIBATA_DIR" ]; then
        echo "   already installed"
    else
        mkdir -p "$HOME/.local/share/icons" "$HOME/.icons"
        curl -fsSL "https://github.com/ful1e5/Bibata_Cursor/releases/latest/download/${bibata}.tar.xz" -o "/tmp/${bibata}.tar.xz"
        tar xf "/tmp/${bibata}.tar.xz" -C "$HOME/.local/share/icons"
        rm -f "/tmp/${bibata}.tar.xz"
        ln -sfn "$BIBATA_DIR" "$HOME/.icons/$bibata"
    fi
done

# --- Hardware permissions & background services (backlight + swayosd) ---
echo "-> configuring hardware groups & swayosd backend"
for grp in video input; do
    if getent group "$grp" >/dev/null && ! id -nG "$USER" | grep -qw "$grp"; then
        sudo usermod -aG "$grp" "$USER"
        echo "   added $USER to group '$grp' (re-login required to take effect)"
    fi
done

if systemctl list-unit-files swayosd-libinput-backend.service &>/dev/null; then
    sudo systemctl enable --now swayosd-libinput-backend.service || true
fi

# --- Hyprspace plugin (macOS Mission Control workspace overview) ---
echo "-> Hyprspace plugin"
SCRIPT_SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if $FORCE_REBUILD; then
    bash "$SCRIPT_SELF_DIR/../../hyprland/.config/hypr/build-hyprspace.sh" --rebuild
else
    bash "$SCRIPT_SELF_DIR/../../hyprland/.config/hypr/build-hyprspace.sh"
fi
