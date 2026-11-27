# nx2a-dd-payload 运行环境：source 本文件后 porter / build / cs-tools 全部可用。
# 用法：. /root/.local/share/nx2a/roots/dd/rootfs/opt/nx2a/bin/nx2a-env.sh
#
# 每个 ELF 的 PT_INTERP 已在组装期改写为树内 loader：子进程直接 execve 即落在
# 一致的补丁 glibc（2.41）上，无 loader/libc 错配，无需 NX2A_LOADER 前缀。

NX2A_PAYLOAD=${NX2A_PAYLOAD:-/root/.local/share/nx2a/roots/dd/rootfs/opt/nx2a}
NXROOT=${NXROOT:-/root/.local/share/nx2a/roots/dd/rootfs}

export LD_LIBRARY_PATH=$NXROOT/usr/lib/aarch64-linux-gnu:$NXROOT/usr/lib
export PYTHONHOME=$NXROOT/usr
export PYTHONPATH=$NX2A_PAYLOAD/pylibs
export PATH=$NX2A_PAYLOAD/wrappers:$NX2A_PAYLOAD/toolchain/clang/bin:$NX2A_PAYLOAD/toolchain/bin:$NXROOT/usr/bin:$PATH

export TMPDIR=${TMPDIR:-/root/.local/share/nx2a/tmp}
mkdir -p "$TMPDIR" /root/.local/share/nx2a/runtimes /root/.local/share/nx2a/nxhome/nuget

export NX2A_HOME=/root/.local/share/nx2a/nxhome
export NX2A_REPO=$NX2A_PAYLOAD
export NX2A_TOOLCHAIN=$NX2A_PAYLOAD/toolchain
export NX2A_PACK_DIR=${NX2A_PACK_DIR:-/root/.local/share/nx2a/library}
export NX2A_WORK=${NX2A_WORK:-/root/.local/share/nx2a/work}
export NX2A_HOST_OS=linux
export NX2A_ON_DEVICE=1
export NX2A_NX_EXTRACT=$NX2A_PAYLOAD/cs-tools/nx_extract
export NX2A_DMSH_XLATE=$NX2A_PAYLOAD/cs-tools/dmsh_xlate
export NX2A_PLAYER_API_REVISION=9
export NUGET_PACKAGES=$NX2A_HOME/nuget
export PYTHONUNBUFFERED=1
export PYTHONIOENCODING=utf-8
export DOTNET_ROOT=$NX2A_PAYLOAD/dotnet
export DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1
export DOTNET_EnableWriteXorExecute=0
export DOTNET_CLI_TELEMETRY_OPTOUT=1
export DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1
