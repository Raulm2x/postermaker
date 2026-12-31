#!/bin/sh
# Instalador de los binarios Blood de PosterMaker (CLI/web y app nativa).
set -eu

PREFIX="${PREFIX:-$HOME/.local}"
BIN_DIR="$PREFIX/bin"
DATA_DIR="${XDG_DATA_HOME:-$PREFIX/share}"
OPT_DIR="$PREFIX/opt/postermaker-gui"
SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"

if [ "${1:-}" = "--uninstall" ]; then
    rm -f "$BIN_DIR/postermaker-blood" "$BIN_DIR/postermaker-gui"
    rm -rf "$OPT_DIR" "$DATA_DIR/postermaker/static"
    rm -f "$DATA_DIR/applications/postermaker-gui.desktop"
    rm -f "$DATA_DIR/icons/hicolor/scalable/apps/postermaker.svg"
    rm -f "$DATA_DIR/icons/hicolor/256x256/apps/postermaker.png"
    echo "PosterMaker Blood desinstalado de $PREFIX"
    exit 0
fi

mkdir -p "$BIN_DIR" "$DATA_DIR"

installed_any=0

if [ -f "$SCRIPT_DIR/postermaker-blood" ]; then
    mkdir -p "$DATA_DIR/postermaker"
    cp -f "$SCRIPT_DIR/postermaker-blood" "$BIN_DIR/postermaker-blood"
    chmod 755 "$BIN_DIR/postermaker-blood"
    if [ -d "$SCRIPT_DIR/static" ]; then
        rm -rf "$DATA_DIR/postermaker/static"
        cp -R "$SCRIPT_DIR/static" "$DATA_DIR/postermaker/static"
    fi
    echo "-> CLI/web instalado en: $BIN_DIR/postermaker-blood"
    installed_any=1
fi

if [ -f "$SCRIPT_DIR/bin/postermaker-gui" ]; then
    mkdir -p "$OPT_DIR/bin" "$OPT_DIR/lib"
    cp -f "$SCRIPT_DIR/bin/postermaker-gui" "$OPT_DIR/bin/postermaker-gui"
    chmod 755 "$OPT_DIR/bin/postermaker-gui"
    if [ -f "$SCRIPT_DIR/lib/libwgpu_native.so" ]; then
        cp -f "$SCRIPT_DIR/lib/libwgpu_native.so" "$OPT_DIR/lib/libwgpu_native.so"
    fi
    ln -sf "$OPT_DIR/bin/postermaker-gui" "$BIN_DIR/postermaker-gui"

    mkdir -p "$DATA_DIR/applications" "$DATA_DIR/icons/hicolor/scalable/apps" "$DATA_DIR/icons/hicolor/256x256/apps"
    if [ -f "$SCRIPT_DIR/share/applications/postermaker-gui.desktop" ]; then
        cp -f "$SCRIPT_DIR/share/applications/postermaker-gui.desktop" "$DATA_DIR/applications/postermaker-gui.desktop"
    fi
    if [ -f "$SCRIPT_DIR/share/icons/hicolor/scalable/apps/postermaker.svg" ]; then
        cp -f "$SCRIPT_DIR/share/icons/hicolor/scalable/apps/postermaker.svg" "$DATA_DIR/icons/hicolor/scalable/apps/postermaker.svg"
    fi
    if [ -f "$SCRIPT_DIR/share/icons/hicolor/256x256/apps/postermaker.png" ]; then
        cp -f "$SCRIPT_DIR/share/icons/hicolor/256x256/apps/postermaker.png" "$DATA_DIR/icons/hicolor/256x256/apps/postermaker.png"
    fi
    echo "-> App nativa instalada en: $BIN_DIR/postermaker-gui"
    installed_any=1
fi

if [ "$installed_any" -eq 0 ]; then
    echo "ERROR: no se encontraron binarios de PosterMaker Blood en $SCRIPT_DIR" >&2
    exit 1
fi

if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$DATA_DIR/applications" >/dev/null 2>&1 || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -q -t "$DATA_DIR/icons/hicolor" >/dev/null 2>&1 || true
fi

case ":$PATH:" in
    *":$BIN_DIR:"*) ;;
    *)
        echo ""
        echo "Aviso: '$BIN_DIR' no está en tu PATH."
        ;;
esac
echo "Instalación completada."
