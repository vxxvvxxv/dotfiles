#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Cross-distro (Arch & Ubuntu) builder for KZDKM/Hyprspace plugin.
# Installs Hyprspace.so into ~/.local/share/hypr/plugins/Hyprspace.so
# against either /opt/hyprland (Ubuntu custom build) or system /usr (Arch).
# ==============================================================================

AUTO_MODE=false
FORCE_REBUILD=false
for arg in "$@"; do
    case "$arg" in
        --auto)            AUTO_MODE=true ;;
        --rebuild|--force) FORCE_REBUILD=true ;;
    esac
done

PLUGIN_DIR="$HOME/.local/share/hypr/plugins"
PLUGIN_SO="$PLUGIN_DIR/Hyprspace.so"
LOCK_FILE="${XDG_RUNTIME_DIR:-/tmp}/build-hyprspace.lock"

exec 9>"$LOCK_FILE"
flock -n 9 || exit 0

if [ -d "/opt/hyprland/lib/pkgconfig" ]; then
    export PATH="/opt/hyprland/bin:$PATH"
    export PKG_CONFIG_PATH="/opt/hyprland/lib/pkgconfig:/opt/hyprland/share/pkgconfig:${PKG_CONFIG_PATH:-}"
fi

if ! pkg-config --exists hyprland; then
    echo "build-hyprspace: hyprland pkg-config headers not found, skipping" >&2
    exit 1
fi

HYPR_VER="$(pkg-config --modversion hyprland)"
STAMP_FILE="$PLUGIN_DIR/.hyprspace-built-for-${HYPR_VER}"

BUILT=false
if $FORCE_REBUILD || [ ! -f "$PLUGIN_SO" ] || [ ! -f "$STAMP_FILE" ]; then
    echo "-> Building Hyprspace.so for Hyprland ${HYPR_VER}..."
    mkdir -p "$PLUGIN_DIR"

    LUA_PKG=""
    for candidate in lua lua5.5 lua-5.5 lua55 lua5.4; do
        if pkg-config --exists "$candidate"; then
            LUA_PKG="$candidate"
            break
        fi
    done
    if [ -z "$LUA_PKG" ]; then
        echo "build-hyprspace: lua pkg-config not found" >&2
        exit 1
    fi

    TMP_SRC="$(mktemp -d /tmp/hyprspace-src.XXXXXX)"
    trap 'rm -rf "$TMP_SRC"' EXIT

    git -c advice.detachedHead=false clone --depth 1 "https://github.com/KZDKM/Hyprspace.git" "$TMP_SRC"

    # shellcheck disable=SC2046
    g++ -shared -fPIC --no-gnu-unique -Wall -DWLR_USE_UNSTABLE -std=c++26 -O2 \
        $(pkg-config --cflags pixman-1 libdrm hyprland pangocairo libinput libudev wayland-server xkbcommon "$LUA_PKG") \
        "$TMP_SRC"/src/*.cpp \
        -o "${PLUGIN_SO}.new"

    mv -f "${PLUGIN_SO}.new" "$PLUGIN_SO"
    rm -f "$PLUGIN_DIR"/.hyprspace-built-for-*
    touch "$STAMP_FILE"
    BUILT=true
    echo "   installed: $PLUGIN_SO"
else
    echo "   already built for Hyprland ${HYPR_VER}: $PLUGIN_SO"
fi

if ($BUILT || $AUTO_MODE) && [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null 2>&1; then
    hyprctl plugin unload "$PLUGIN_SO" >/dev/null 2>&1 || true
    hyprctl plugin load "$PLUGIN_SO" >/dev/null 2>&1 || true
    if $AUTO_MODE; then
        hyprctl reload >/dev/null 2>&1 || true
    fi
fi
