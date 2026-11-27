#!/bin/sh
# 重编 host（linux 线）：nx2a-build.sh [game id]
HERE=$(cd "$(dirname "$0")" && pwd)
export NX2A_PAYLOAD=${NX2A_PAYLOAD:-/opt/nx2a}
. "$HERE/nx2a-env.sh"
GAME=${1:-0100B99019412000}
OUT=${NX2A_WORK:-/opt/nx2a-data/work}/${GAME}_build/host
exec python3 "$NX2A_PAYLOAD/nxnative/dm/android/build.py" --game "$GAME" --out "$OUT" --jobs 8 \
  --os linux --gfx null
