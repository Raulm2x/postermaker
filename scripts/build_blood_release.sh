#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

export PATH="$HOME/.blood/bin:$PATH"
export BLOOD_CPU="${BLOOD_CPU:-generic}"

VERSION="${VERSION:-$(sed -n 's/^version = "\(.*\)"/\1/p' pyproject.toml | head -n 1)}"
WGPU_NATIVE_DIR="${WGPU_NATIVE_DIR:-$HOME/.local/wgpu-native}"
DIST_DIR="$ROOT_DIR/dist"
STAGE_ROOT="$DIST_DIR/.stage"

if ! command -v blood >/dev/null 2>&1; then
    echo "ERROR: Blood no está en PATH (export PATH=\"\$HOME/.blood/bin:\$PATH\")" >&2
    exit 1
fi
if [ ! -f "$WGPU_NATIVE_DIR/lib/libwgpu_native.so" ]; then
    echo "ERROR: falta $WGPU_NATIVE_DIR/lib/libwgpu_native.so (wgpu-native v29)" >&2
    exit 1
fi
if ! command -v zstd >/dev/null 2>&1; then
    echo "ERROR: falta zstd (necesario para .tar.zst)" >&2
    exit 1
fi

TMP_DIR="$(mktemp -d)"
cleanup() {
    rm -rf "$TMP_DIR" "$STAGE_ROOT"
}
trap cleanup EXIT

cat > "$TMP_DIR/wgpu-clang-test" <<WRAPPER
#!/bin/sh
exec clang -DUI_LINUX_HAS_WGPU=1 -L"$WGPU_NATIVE_DIR/lib" -Wl,-rpath,"$WGPU_NATIVE_DIR/lib" "\$@"
WRAPPER
cat > "$TMP_DIR/wgpu-clang-release" <<WRAPPER
#!/bin/sh
exec clang -DUI_LINUX_HAS_WGPU=1 -L"$WGPU_NATIVE_DIR/lib" -Wl,-rpath,'\$ORIGIN/../lib' "\$@"
WRAPPER
chmod +x "$TMP_DIR/wgpu-clang-test" "$TMP_DIR/wgpu-clang-release"

mkdir -p "$DIST_DIR" "$STAGE_ROOT"
STAGE_WEB="$STAGE_ROOT/postermaker-blood-linux-x86_64"
STAGE_GUI="$STAGE_ROOT/postermaker-gui-linux-x86_64"
mkdir -p "$STAGE_WEB" "$STAGE_GUI/bin" "$STAGE_GUI/lib" \
    "$STAGE_GUI/share/applications" \
    "$STAGE_GUI/share/icons/hicolor/scalable/apps" \
    "$STAGE_GUI/share/icons/hicolor/256x256/apps"

if [ -x "$ROOT_DIR/.venv/bin/pytest" ]; then
    echo "=== Pruebas Python ==="
    "$ROOT_DIR/.venv/bin/pytest" -q
fi

echo "=== Verificando y compilando Blood $VERSION ==="
(
    cd "$ROOT_DIR/blood"
    blood check .
    BLOOD_CC="$TMP_DIR/wgpu-clang-test" blood test
    BLOOD_CC="$TMP_DIR/wgpu-clang-release" blood build --release postermaker.main -o "$STAGE_WEB/postermaker-blood"
    BLOOD_CC="$TMP_DIR/wgpu-clang-release" blood build --release postermaker_gui.main -o "$STAGE_GUI/bin/postermaker-gui"
)

cp -R "$ROOT_DIR/blood/static" "$STAGE_WEB/static"
cp -f "$ROOT_DIR/blood/README.md" "$STAGE_WEB/README.md"
cp -f "$ROOT_DIR/scripts/install_blood.sh" "$STAGE_WEB/install.sh"
chmod +x "$STAGE_WEB/install.sh"

cp -f "$WGPU_NATIVE_DIR/lib/libwgpu_native.so" "$STAGE_GUI/lib/libwgpu_native.so"
cp -f "$ROOT_DIR/blood/postermaker-gui.desktop" "$STAGE_GUI/share/applications/postermaker-gui.desktop"
cp -f "$ROOT_DIR/postermaker.svg" "$STAGE_GUI/share/icons/hicolor/scalable/apps/postermaker.svg"
cp -f "$ROOT_DIR/blood/gui/postermaker.png" "$STAGE_GUI/share/icons/hicolor/256x256/apps/postermaker.png"
cp -f "$ROOT_DIR/blood/README.md" "$STAGE_GUI/README.md"
cp -f "$ROOT_DIR/scripts/install_blood.sh" "$STAGE_GUI/install.sh"
chmod +x "$STAGE_GUI/install.sh"

echo "=== Empaquetando Linux (.tar.zst) ==="
tar -C "$STAGE_ROOT" --zstd -cf "$DIST_DIR/postermaker-blood-linux-x86_64.tar.zst" postermaker-blood-linux-x86_64
tar -C "$STAGE_ROOT" --zstd -cf "$DIST_DIR/postermaker-gui-linux-x86_64.tar.zst" postermaker-gui-linux-x86_64

echo "=== Construyendo AppImage ==="
APPDIR="$STAGE_ROOT/AppDir"
mkdir -p "$APPDIR/usr/bin" "$APPDIR/usr/lib" "$APPDIR/usr/share/applications" \
    "$APPDIR/usr/share/icons/hicolor/scalable/apps" \
    "$APPDIR/usr/share/icons/hicolor/256x256/apps"
cp -f "$STAGE_GUI/bin/postermaker-gui" "$APPDIR/usr/bin/postermaker-gui"
cp -f "$STAGE_GUI/lib/libwgpu_native.so" "$APPDIR/usr/lib/libwgpu_native.so"
cp -f "$ROOT_DIR/postermaker.svg" "$APPDIR/postermaker.svg"
cp -f "$ROOT_DIR/blood/gui/postermaker.png" "$APPDIR/postermaker.png"
cp -f "$ROOT_DIR/postermaker.svg" "$APPDIR/usr/share/icons/hicolor/scalable/apps/postermaker.svg"
cp -f "$ROOT_DIR/blood/gui/postermaker.png" "$APPDIR/usr/share/icons/hicolor/256x256/apps/postermaker.png"
cat > "$APPDIR/postermaker.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=PosterMaker
Comment=Convierte una imagen en un póster imprimible dividido en hojas
Exec=postermaker-gui %F
Icon=postermaker
Terminal=false
Categories=Graphics;
MimeType=image/jpeg;image/png;image/webp;
DESKTOP
cp -f "$APPDIR/postermaker.desktop" "$APPDIR/usr/share/applications/postermaker.desktop"
cat > "$APPDIR/AppRun" <<'APPRUN'
#!/bin/sh
HERE="$(dirname "$(readlink -f "$0")")"
export APPDIR="$HERE"
exec "$HERE/usr/bin/postermaker-gui" "$@"
APPRUN
chmod +x "$APPDIR/AppRun" "$APPDIR/usr/bin/postermaker-gui"

resolve_appimagetool() {
    if [ -n "${APPIMAGETOOL:-}" ]; then
        printf '%s\n' "$APPIMAGETOOL"
        return
    fi
    if command -v appimagetool >/dev/null 2>&1; then
        command -v appimagetool
        return
    fi
    local cached="${XDG_CACHE_HOME:-$HOME/.cache}/postermaker/appimagetool-x86_64.AppImage"
    if [ ! -x "$cached" ]; then
        mkdir -p "$(dirname "$cached")"
        curl -fsSL -o "$cached" "https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage"
        chmod +x "$cached"
    fi
    printf '%s\n' "$cached"
}

APPIMAGETOOL_BIN="$(resolve_appimagetool)"
APPIMAGE_OUT="$DIST_DIR/PosterMaker-${VERSION}-x86_64.AppImage"
ARCH=x86_64 APPIMAGE_EXTRACT_AND_RUN=1 "$APPIMAGETOOL_BIN" "$APPDIR" "$APPIMAGE_OUT"

if [ "${SKIP_PYTHON:-0}" != "1" ]; then
    echo "=== Construyendo binario Python legacy ==="
    "$ROOT_DIR/scripts/build_standalone.sh"
fi

if [ -f "$ROOT_DIR/RELEASE_NOTES_v${VERSION}.md" ]; then
    cp -f "$ROOT_DIR/RELEASE_NOTES_v${VERSION}.md" "$DIST_DIR/RELEASE_NOTES_v${VERSION}.md"
fi

echo "=== Generando checksums ==="
(
    cd "$DIST_DIR"
    : > SHA256SUMS.txt
    for f in \
        postermaker-linux-x86_64.tar.gz \
        postermaker-blood-linux-x86_64.tar.zst \
        postermaker-gui-linux-x86_64.tar.zst \
        "PosterMaker-${VERSION}-x86_64.AppImage"; do
        if [ -f "$f" ]; then
            sha256sum "$f" >> SHA256SUMS.txt
        fi
    done
)

echo ""
echo "Artefactos en $DIST_DIR:"
ls -lh "$DIST_DIR"/postermaker-linux-x86_64.tar.gz \
       "$DIST_DIR"/postermaker-blood-linux-x86_64.tar.zst \
       "$DIST_DIR"/postermaker-gui-linux-x86_64.tar.zst \
       "$APPIMAGE_OUT" \
       "$DIST_DIR"/SHA256SUMS.txt 2>/dev/null || true
