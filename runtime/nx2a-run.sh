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
mkdir -p "$PACK/run/platform/temp"
exec -a game "$PACK/host/dmhost" "$PACK"
