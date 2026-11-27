#!/bin/bash
# 启动一个已构建的包：nx2a-run.sh <包目录>（默认库目录里第一个）
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/nx2a-env.sh"
PACK=${1:-$(ls -d $NX2A_PACK_DIR/*-data 2>/dev/null | head -1)}
[ -d "$PACK" ] || { echo "no pack dir"; exit 1; }
echo "== run: $PACK =="
cd "$PACK"
while IFS= read -r l; do
  case "$l" in ''|\#*) ;; *=*) export "${l?}";; esac
done < env.txt
export DM_ROOT="$PACK"
[ -n "${DM_LANG:-}" ] && export DM_LANG
# work 目录可能被整体搬过家：env.txt 里烘焙的旧前缀映射到现路径
case "${DM_ROMFS:-}" in /opt/nx2a-data/*) DM_ROMFS=/root/.local/share/nx2a/${DM_ROMFS#/opt/nx2a-data/}; export DM_ROMFS;; esac
mkdir -p "$PACK/run/platform/temp"
# dmhost 的参数 = 模块目录（<模块>.fixups.tsv 所在处）；数据根走 DM_ROOT env。
# 包自包含：mods/ 里就是全套（main/subsdk0/sdk）；work 里的是移植中间产物（备用）。
MODS="$PACK/mods"
[ -f "$MODS/main.fixups.tsv" ] || MODS=$(ls -d ${NX2A_WORK:-/opt/nx2a-data/work}/*_build/android/patched_* 2>/dev/null | head -1)
[ -f "$MODS/main.fixups.tsv" ] || { echo "no fixups dir (先跑 nx2a-build/移植)"; exit 1; }
exec -a game "$PACK/host/dmhost" "$MODS"
