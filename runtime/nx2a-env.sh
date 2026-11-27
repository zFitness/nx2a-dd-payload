# nx2a-dd-payload 运行环境：source 后 porter / build / cs-tools 全部可用。
# 普通 Linux 语义：系统 python3 (>=3.11)、宿主机 ld.so/libc/Vulkan，无 rootfs。
# 用法：. <payload>/bin/nx2a-env.sh
NX2A_PAYLOAD=${NX2A_PAYLOAD:-/root/.local/share/nx2a/dd-payload}

export LD_LIBRARY_PATH=$NX2A_PAYLOAD/pylibs      # capstone 裸名 dlopen（宿主 libc 不受影响）
export PYTHONPATH=$NX2A_PAYLOAD:$NX2A_PAYLOAD/pylibs
export PATH=$NX2A_PAYLOAD/toolchain/clang/bin:$NX2A_PAYLOAD/toolchain/bin:$NX2A_PAYLOAD/dotnet:$PATH

export TMPDIR=${TMPDIR:-/tmp/nx2a}
mkdir -p "$TMPDIR" "${NX2A_HOME:-$HOME/.local/share/nx2a/nxhome}/nuget"

export NX2A_HOME=${NX2A_HOME:-$HOME/.local/share/nx2a/nxhome}
export NX2A_REPO=$NX2A_PAYLOAD
export NX2A_TOOLCHAIN=$NX2A_PAYLOAD/toolchain
export NX2A_PACK_DIR=${NX2A_PACK_DIR:-$HOME/.local/share/nx2a/library}
export NX2A_WORK=${NX2A_WORK:-$HOME/.local/share/nx2a/work}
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
