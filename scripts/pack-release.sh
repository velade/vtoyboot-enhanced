#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${1:-$(cat "$REPO_ROOT/VERSION" 2>/dev/null || git -C "$REPO_ROOT" describe --tags --always 2>/dev/null || date +%Y.%m.%d)}"
DIST_DIR="$REPO_ROOT/dist"
TOOLS_BIN_DIR="$DIST_DIR/tools"
PKG_NAME="vtoyboot-enhanced-${VERSION}"
STAGE_DIR="$DIST_DIR/$PKG_NAME"
OUT_TAR="$DIST_DIR/${PKG_NAME}.tar.gz"

# 始終重新執行 build-tools.sh，確保所有工具都是最新編譯的
"$REPO_ROOT/scripts/build-tools.sh"

rm -rf "$STAGE_DIR"
mkdir -p "$STAGE_DIR/tools"

# 複製核心腳本與資料夾
cp -a "$REPO_ROOT/README.md" "$REPO_ROOT/vtoyboot.sh" "$REPO_ROOT/distros" "$STAGE_DIR/"
[[ -f "$REPO_ROOT/LICENSE" ]] && cp -a "$REPO_ROOT/LICENSE" "$STAGE_DIR/"
[[ -f "$REPO_ROOT/VERSION" ]] && cp -a "$REPO_ROOT/VERSION" "$STAGE_DIR/"

for f in 01_linuxefi bootbin efi_legacy_grub.sh embedcfg grub-editenv.sh grub-probe.sh grubmodules vtoydrivers vtoygrub; do
    [[ -f "$REPO_ROOT/tools/$f" ]] && cp -a "$REPO_ROOT/tools/$f" "$STAGE_DIR/tools/"
done

# 複製由源碼編譯好的四個二進制工具
cp -a "$TOOLS_BIN_DIR"/vtoydump64 "$TOOLS_BIN_DIR"/vtoytool_64 "$TOOLS_BIN_DIR"/vtoypartx64 "$TOOLS_BIN_DIR"/vtoycheck64 "$STAGE_DIR/tools/"

chmod +x "$STAGE_DIR/vtoyboot.sh" \
    "$STAGE_DIR/tools/vtoydump64" \
    "$STAGE_DIR/tools/vtoytool_64" \
    "$STAGE_DIR/tools/vtoypartx64" \
    "$STAGE_DIR/tools/vtoycheck64"

tar -czf "$OUT_TAR" -C "$DIST_DIR" "$PKG_NAME"
(
    cd "$DIST_DIR"
    sha256sum "${PKG_NAME}.tar.gz" > "${PKG_NAME}.tar.gz.sha256"
)

echo "==> Release packed: $OUT_TAR"
