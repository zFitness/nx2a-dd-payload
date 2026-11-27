#!/bin/sh
# Assemble the plain aarch64 Linux payload: ordinary Linux binaries (clang
# toolchain + glibc sysroot + dotnet + cs-tools + porter), unpack-and-run.
# No rootfs runtime, no PT_INTERP rewriting — the host's own loader/libc/Vulkan
# are used (glibc >= 2.41: trixie-built; DroidDeck's Ubuntu 2.43 ✓).
#
# Usage (on the target, or on any machine with the pieces):
#   assemble.sh [SRC] [DST]
#     SRC  the proven component source (the AppImage pack usr dir)
#     DST  payload staging/install dir
set -eu

SRC=${1:-/opt/appimages/user/nx2androidx-arm64-toolchain-full/app/usr}
DST=${2:-/root/.local/share/nx2a/dd-payload}
THIS_DIR=$(cd "$(dirname "$0")/.." && pwd)

echo "== nx2a-dd-payload assemble (plain linux) =="
echo "SRC=$SRC"; echo "DST=$DST"
[ -d "$SRC" ] || { echo "missing component dir: $SRC" >&2; exit 1; }

rm -rf "$DST"
mkdir -p "$DST/toolchain" "$DST/cs-tools" "$DST/bin"

# ---- toolchain: clang + glslc/llvm-strip/lld + libshaderc + glibc sysroot ----
cp -a "$SRC/toolchain/clang" "$DST/toolchain/clang"
cp -a "$SRC/toolchain/bin"   "$DST/toolchain/bin"
cp -a "$SRC/toolchain/lib"   "$DST/toolchain/lib"
cp -a "$SRC/toolchain/glibc" "$DST/toolchain/glibc"
# Vulkan 链接件进 sysroot：链接期 -lvulkan 用它；运行期用宿主机自己的 Vulkan 栈。
mkdir -p "$DST/toolchain/glibc/usr/lib/aarch64-linux-gnu"
cp -a /usr/lib/aarch64-linux-gnu/libvulkan.so.1 \
      "$DST/toolchain/glibc/usr/lib/aarch64-linux-gnu/libvulkan.so.1"
ln -sf libvulkan.so.1 "$DST/toolchain/glibc/usr/lib/aarch64-linux-gnu/libvulkan.so"

# ---- dotnet runtime + cs-tools + porter ---------------------------------------
cp -a "$SRC/dotnet" "$DST/dotnet"
cp -a "$SRC/cs-tools/nx_extract" "$DST/cs-tools/nx_extract"
cp -a "$SRC/cs-tools/dmsh_xlate" "$DST/cs-tools/dmsh_xlate"
cp -a "$SRC/porter"   "$DST/porter"
cp -a "$SRC/nxnative" "$DST/nxnative"
cp -a "$SRC/pylibs"   "$DST/pylibs"

# ---- runtime scripts ride along -----------------------------------------------
if [ -d "$THIS_DIR/runtime" ]; then
  cp -a "$THIS_DIR/runtime/." "$DST/bin/"
fi

# ---- pack ----------------------------------------------------------------------
mkdir -p "$DST/../dist"
tar -C "$(dirname "$DST")" -czf "$(dirname "$DST")/dist/nx2a-dd-payload.tar.gz" "$(basename "$DST")"
echo "== done: $(dirname "$DST")/dist/nx2a-dd-payload.tar.gz =="
du -sm "$DST" "$DST/../dist/nx2a-dd-payload.tar.gz"
