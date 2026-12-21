#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK_DIR="$REPO_ROOT/.build-tmp"
OUT_DIR="$REPO_ROOT/dist/tools"
UTIL_LINUX_VER="v2.36"

mkdir -p "$WORK_DIR" "$OUT_DIR"

# 1) vtoydump (x86_64)
if [[ ! -d "$WORK_DIR/vtoydump" ]]; then
    git clone --depth 1 https://github.com/ventoy/vtoydump.git "$WORK_DIR/vtoydump"
fi
echo "==> Building vtoydump64..."
(
    cd "$WORK_DIR/vtoydump"
    sh build.sh
)
cp -f "$WORK_DIR/vtoydump/bin/linux/x86_64/vtoydump" "$OUT_DIR/vtoydump64"

# 2) Ventoy VtoyTool (x86_64)
if [[ ! -d "$WORK_DIR/Ventoy" ]]; then
    git clone --depth 1 https://github.com/ventoy/Ventoy.git "$WORK_DIR/Ventoy"
fi
echo "==> Building vtoytool_64..."
(
    cd "$WORK_DIR/Ventoy/VtoyTool"
    CC="gcc"
    "$CC" -Os -static -DVTOY_X86_64 -D_FILE_OFFSET_BITS=64 -Wall -DBUILD_VTOY_TOOL \
        *.c BabyISO/*.c -IBabyISO -o vtoytool_64
    strip --strip-all vtoytool_64
)
cp -f "$WORK_DIR/Ventoy/VtoyTool/vtoytool_64" "$OUT_DIR/vtoytool_64"

# 3) util-linux partx (v2.36, x86_64)
if [[ ! -d "$WORK_DIR/util-linux-${UTIL_LINUX_VER#v}" ]]; then
    echo "==> Downloading util-linux ${UTIL_LINUX_VER}..."
    curl -fL "https://codeload.github.com/karelzak/util-linux/tar.gz/${UTIL_LINUX_VER}" \
        | tar -xz -C "$WORK_DIR"
fi
echo "==> Building vtoypartx64..."
(
    cd "$WORK_DIR/util-linux-${UTIL_LINUX_VER#v}"
    [[ -f ./configure ]] || ./autogen.sh
    [[ -f ./Makefile ]] || ./configure --disable-all-programs --enable-partx --disable-shared --enable-static --enable-libblkid --enable-libsmartcols
    make -j"$(nproc)" partx LDFLAGS="-all-static"
    strip --strip-all partx
)
cp -f "$WORK_DIR/util-linux-${UTIL_LINUX_VER#v}/partx" "$OUT_DIR/vtoypartx64"

# 4) vtoycheck (x86_64)
echo "==> Building vtoycheck64..."
gcc -Os -static -Wall -Wextra "$REPO_ROOT/src/vtoycheck.c" -o "$OUT_DIR/vtoycheck64"
strip --strip-all "$OUT_DIR/vtoycheck64"

chmod +x "$OUT_DIR/vtoydump64" "$OUT_DIR/vtoytool_64" "$OUT_DIR/vtoypartx64" "$OUT_DIR/vtoycheck64"

# 強制檢查所有工具必須是真正的靜態 ELF，禁止殼腳本或動態連結混入
for bin in vtoydump64 vtoytool_64 vtoypartx64 vtoycheck64; do
    info="$(file -b "$OUT_DIR/$bin")"
    echo "    $bin: $info"
    if [[ "$info" != *"ELF"* || "$info" != *"statically linked"* ]]; then
        echo "ERROR: $bin is not a statically linked ELF binary!" >&2
        exit 1
    fi
done

echo "==> Tools ready in $OUT_DIR"
