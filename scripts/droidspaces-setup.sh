#!/bin/sh
# DroidSpaces 容器内：数据准备（固件/keys 配置）+ 全 7 阶段移植。
# 前置：payload 已组装在 /opt/nx2a；桥上有 nx2a-fw.tar；游戏与 keys 在 FUSE 存储里。
# 用法：droidspaces run -- sh -c 'cp /storage/emulated/0/Download/dd-setup.sh /opt/setup.sh'
#       droidspaces run -- sh -c '/opt/setup.sh'
set -eu
mkdir -p /opt/nx2a-data/firmware /opt/nx2a-data/nxhome/nuget /opt/nx2a-data/library \
         /opt/nx2a-data/work /opt/nx2a-data/tmp
[ -d /opt/nx2a-data/firmware/000b ] || tar -xf /storage/emulated/0/Download/nx2a-fw.tar -C /opt/nx2a-data/
python3 - <<'PY'
import json, pathlib
pathlib.Path('/opt/nx2a-data/nxhome/config.json').write_text(json.dumps({
    'keys': '/storage/emulated/0/Download/games/test/prod.keys',
    'firmware': '/opt/nx2a-data/firmware',
}))
print('config.json ok')
PY
export NX2A_PAYLOAD=/opt/nx2a
export NX2A_HOME=/opt/nx2a-data/nxhome
export NX2A_PACK_DIR=/opt/nx2a-data/library
export NX2A_WORK=/opt/nx2a-data/work
export TMPDIR=/opt/nx2a-data/tmp
export NX2A_REPO=/opt/nx2a
export NX2A_TOOLCHAIN=/opt/nx2a/toolchain
export NX2A_HOST_OS=linux
export NX2A_ON_DEVICE=1
export NX2A_NX_EXTRACT=/opt/nx2a/cs-tools/nx_extract
export NX2A_DMSH_XLATE=/opt/nx2a/cs-tools/dmsh_xlate
export NX2A_PLAYER_API_REVISION=9
export NUGET_PACKAGES=/opt/nx2a-data/nxhome/nuget
export DOTNET_ROOT=/opt/nx2a/dotnet
export DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1
export DOTNET_EnableWriteXorExecute=0
export DOTNET_CLI_TELEMETRY_OPTOUT=1
export DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1
export LD_LIBRARY_PATH=/opt/nx2a/pylibs
export PYTHONPATH=/opt/nx2a:/opt/nx2a/pylibs
export PATH=/opt/nx2a/toolchain/clang/bin:/opt/nx2a/toolchain/bin:/opt/nx2a/dotnet:/usr/bin:/bin
cd /opt/nx2a
exec python3 /opt/nx2a/bin/port-run-dd.py
