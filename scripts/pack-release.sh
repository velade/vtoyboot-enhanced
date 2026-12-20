#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="${1:-$(cat "$REPO_ROOT/VERSION" 2>/dev/null || git -C "$REPO_ROOT" describe --tags --always 2>/dev/null || date +%Y.%m.%d)}"
DIST_DIR="$REPO_ROOT/dist"
TOOLS_BIN_DIR="$DIST_DIR/tools"
PKG_NAME="vtoyboot-enhanced-${VERSION}"
STAGE_DIR="$DIST_DIR/$PKG_NAME"
OUT_TAR="$DIST_DIR/${PKG_NAME}.tar.zst"

# 若尚未編譯上游工具，先自動執行 build-tools.sh
for bin in vtoydump64 vtoytool_64 vtoypartx64; do
    if [[ ! -f "$TOOLS_BIN_DIR/$bin" ]]; then
        "$REPO_ROOT/scripts/build-tools.sh"
        break
    fi
done

rm -rf "$STAGE_DIR"
mkdir -p "$STAGE_DIR/tools"

# 複製你維護的核心腳本與資料夾（不覆蓋）
cp -a "$REPO_ROOT/README.md" "$REPO_ROOT/vtoyboot.sh" "$REPO_ROOT/distros" "$STAGE_DIR/"
[[ -f "$REPO_ROOT/LICENSE" ]] && cp -a "$REPO_ROOT/LICENSE" "$STAGE_DIR/"
[[ -f "$REPO_ROOT/VERSION" ]] && cp -a "$REPO_ROOT/VERSION" "$STAGE_DIR/"

for f in 01_linuxefi bootbin efi_legacy_grub.sh embedcfg grub-editenv.sh grub-probe.sh grubmodules vtoydrivers vtoygrub; do
    [[ -f "$REPO_ROOT/tools/$f" ]] && cp -a "$REPO_ROOT/tools/$f" "$STAGE_DIR/tools/"
done

# 複製剛由上游編譯好的二進制工具
cp -a "$TOOLS_BIN_DIR"/vtoydump64 "$TOOLS_BIN_DIR"/vtoytool_64 "$TOOLS_BIN_DIR"/vtoypartx64 "$STAGE_DIR/tools/"

# 暫時保留尚未確認上游的 vtoycheck64
if [[ -f "$REPO_ROOT/tools/vtoycheck64" ]]; then
    echo "WARN: Including legacy vtoycheck64 from tools/"
    cp -a "$REPO_ROOT/tools/vtoycheck64" "$STAGE_DIR/tools/"
fi

chmod +x "$STAGE_DIR/vtoyboot.sh" "$STAGE_DIR/tools/vtoydump64" "$STAGE_DIR/tools/vtoytool_64" "$STAGE_DIR/tools/vtoypartx64"
[[ -f "$STAGE_DIR/tools/vtoycheck64" ]] && chmod +x "$STAGE_DIR/tools/vtoycheck64"

tar --zstd -cf "$OUT_TAR" -C "$DIST_DIR" "$PKG_NAME"
(
    cd "$DIST_DIR"
    sha256sum "${PKG_NAME}.tar.zst" > "${PKG_NAME}.tar.zst.sha256"
)

echo "==> Release packed: $OUT_TAR"
