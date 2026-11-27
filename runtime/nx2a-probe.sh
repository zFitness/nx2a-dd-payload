#!/bin/sh
# 验证阶梯：dotnet → clang → nx_extract → build.py → porter 全 7 阶段。
# 用法：nx2a-probe.sh [游戏文件]
GAME=${1:-/root/Storage/Download/games/test/maliao1.xci}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/nx2a-env.sh"

echo "== 阶梯 1: dotnet --list-runtimes =="
"$DOTNET_ROOT/dotnet" --list-runtimes 2>&1 | head -2
echo "== 阶梯 2: clang --version =="
"$NX2A_TOOLCHAIN/clang/bin/clang" --version 2>&1 | head -1
echo "== 阶梯 3: nx_extract（usage 输出即活）=="
"$NX2A_NX_EXTRACT/nx_extract" 2>&1 | head -1
echo "== 阶梯 4: build.py --help =="
"$NX2A_PAYLOAD/nxnative/dm/android/build.py" --help 2>&1 | head -1
echo "== 阶梯 5: porter 全 7 阶段 =="
"$NXROOT/usr/lib/aarch64-linux-gnu/ld-linux-aarch64.so.1" \
  "$NXROOT/usr/bin/python3.13" "$NX2A_PAYLOAD/porter/phone_cli.py" port "$GAME" \
  --app --progress json --firmware /root/.local/share/nx2a/firmware
echo "== probe-exit=$? =="
