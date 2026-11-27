#!/bin/sh
# nx2a-dd-payload: assemble the self-consistent DroidDeck payload.
#
# Output = the rootfs tree with EVERYTHING inside it (rootfs/opt/nx2a/…), every
# ELF's PT_INTERP rewritten to the tree's own loader, packed as one tar.
#
# Usage (on the DroidDeck tablet, adb root or session — file ops only):
#   assemble.sh [SRC] [ROOTFS_SRC] [DST]
#     SRC        the proven AppImage pack usr dir (toolchain/dotnet/cs-tools/porter/…)
#     ROOTFS_SRC the relocatable rootfs tree (nixport lineage, patched glibc)
#     DST        where the payload is installed (also the baked PT_INTERP prefix)
set -eu

SRC=${1:-/opt/appimages/user/nx2androidx-arm64-toolchain-full/app/usr}
ROOTFS_SRC=${2:-/root/.local/share/nx2a/roots/phone/rootfs}
DST=${3:-/root/.local/share/nx2a/roots/dd}
PATCHELF=${PATCHELF:-/root/.local/share/nx2a/tools/patchelf}
ROOT="$DST/rootfs"
N2A="$ROOT/opt/nx2a"
INTERP="$ROOT/usr/lib/aarch64-linux-gnu/ld-linux-aarch64.so.1"

echo "== nx2a-dd-payload assemble =="
echo "SRC=$SRC"; echo "ROOTFS_SRC=$ROOTFS_SRC"; echo "DST=$DST"

for d in "$SRC" "$ROOTFS_SRC"; do
  [ -d "$d" ] || { echo "missing component dir: $d" >&2; exit 1; }
done
[ -x "$PATCHELF" ] || { echo "missing patchelf: $PATCHELF" >&2; exit 1; }

# ---- 1) the rootfs tree ------------------------------------------------------
rm -rf "$ROOT"
mkdir -p "$ROOT/opt/nx2a" "$(dirname "$PATCHELF")" "$DST/dist"
cp -a "$ROOTFS_SRC/." "$ROOT/"

# ---- 2) the payload components, INSIDE the tree ------------------------------
mkdir -p "$N2A/toolchain" "$N2A/cs-tools" "$N2A/bin"
cp -a "$SRC/toolchain/clang" "$N2A/toolchain/clang"
cp -a "$SRC/toolchain/bin"   "$N2A/toolchain/bin"
cp -a "$SRC/toolchain/lib"   "$N2A/toolchain/lib"
cp -a "$SRC/toolchain/glibc" "$N2A/toolchain/glibc"
cp -a "$SRC/dotnet"          "$N2A/dotnet"
cp -a "$SRC/cs-tools/nx_extract"  "$N2A/cs-tools/nx_extract"
cp -a "$SRC/cs-tools/dmsh_xlate"  "$N2A/cs-tools/dmsh_xlate"
cp -a "$SRC/porter"   "$N2A/porter"
cp -a "$SRC/nxnative" "$N2A/nxnative"
cp -a "$SRC/pylibs"   "$N2A/pylibs"

# Vulkan 链接件进 sysroot：链接期 -lvulkan 用它；运行期用 DroidDeck 自己的 Vulkan 栈。
mkdir -p "$N2A/toolchain/glibc/usr/lib/aarch64-linux-gnu"
cp -a /usr/lib/aarch64-linux-gnu/libvulkan.so.1 \
      "$N2A/toolchain/glibc/usr/lib/aarch64-linux-gnu/libvulkan.so.1"
ln -sf libvulkan.so.1 "$N2A/toolchain/glibc/usr/lib/aarch64-linux-gnu/libvulkan.so"

# ---- 3) runtime scripts ride along -------------------------------------------
THIS_DIR=$(cd "$(dirname "$0")/.." && pwd)
if [ -d "$THIS_DIR/runtime" ]; then
  cp -a "$THIS_DIR/runtime/." "$N2A/bin/"
fi

# ---- 4) PT_INTERP rewrite: every ELF executable → the tree's own loader ------
# (rootfs tree binaries AND payload binaries; the tree's ld.so itself has no
#  PT_INTERP and is skipped naturally. Loader/libc now always pair 2.41+2.41.)
n=0; skipped=0
for f in $(find "$ROOT" -type f -perm -u+x); do
  [ "$(head -c 4 "$f" 2>/dev/null)" = "$(printf '\177ELF')" ] || continue
  if "$PATCHELF" --print-interpreter "$f" >/dev/null 2>&1; then
    "$PATCHELF" --set-interpreter "$INTERP" "$f" && n=$((n + 1)) || skipped=$((skipped + 1))
  fi
done
echo "PT_INTERP rewritten: $n (skipped $skipped)"

# ---- 5) pack ------------------------------------------------------------------
tar -C "$DST" -czf "$DST/dist/nx2a-dd-payload.tar.gz" rootfs
echo "== done: $DST/dist/nx2a-dd-payload.tar.gz =="
du -sm "$DST/dist/nx2a-dd-payload.tar.gz" "$ROOT"
