# nx2a-dd-payload

DroidSpaces 容器（以及任何 aarch64 Linux）上 nx2androidX 启动器的**构建 payload**：
普通 aarch64 Linux 程序的集合——clang 交叉工具链 + glibc sysroot + .NET runtime +
cs-tools + porter，解压即用，无 rootfs 运行时、无 PT_INTERP 改写、无 seccomp 补丁。

运行时依赖宿主机的：glibc ≥ 2.41（trixie 构建）、`/lib/ld-linux-aarch64.so.1`、
python3 ≥ 3.11、Vulkan 栈（链接期用 sysroot 里的 `libvulkan`，运行期用宿主机自己的）。
DroidSpaces 容器的 Ubuntu（glibc 2.43 + freedreno Vulkan）✓。

## 布局

```
toolchain/{clang,bin,lib,glibc}   # clang/glslc/llvm-strip/lld + libshaderc
│                                 #   + glibc sysroot（headers/crt/libs，编译期专用）
│                                 #   + libvulkan 链接件（运行期用宿主机的）
dotnet/                           # .NET runtime（跑 cs-tools）
cs-tools/{nx_extract,dmsh_xlate}  # C# 工具（LLVM-... 普通语义）
porter/ nxnative/ pylibs/         # porter 代码 + 依赖（宿主机 python3 运行）
bin/nx2a-env.sh                   # 运行环境
```

## 构建（DroidSpaces 容器内）

```sh
# 1) payload 组件经 /sdcard 桥进容器解到 /opt/nx2a（见 scripts/droidspaces-setup.sh 头注释）
# 2) 数据准备 + 全 7 阶段移植：
droidspaces run -- sh /opt/setup.sh      # scripts/droidspaces-setup.sh
# 产物：/opt/nx2a-data/library/<游戏>-data；经 /sdcard 桥回启动器库页
```

## 验证

```sh
. <payload>/bin/nx2a-env.sh
nx2a-probe.sh [游戏文件]    # dotnet → clang → nx_extract → build.py → porter 全 7 阶段
nx2a-build.sh [游戏ID]      # 重编 host（front_linux / dm 改动后的迭代循环）
nx2a-run.sh <包目录>         # 启动已构建的包
```

## 已知边界

- DroidDeck 桌面会话树的 hook + python 组合有 Bus error/被禁调用问题
  （DroidDeck 侧问题，证据见 docs/design.md）；构建在 adb root 树运行已全流程
  实证 ✓，真 ARM Linux 盒子无 seccomp 问题。
