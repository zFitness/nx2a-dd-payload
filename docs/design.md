# 设计与实证（2026-11-27）

## DroidDeck 会话树的执行模型（读源码实证）

DroidDeck **没有 proot**（`tools/nativeguest` 原话 "no proot"）：与手机线同构——
rootfs 的 glibc loader 直启 + LD_PRELOAD hook 翻译路径/exec/被禁系统调用。

会话树带**安卓 app seccomp 过滤器**，致命三件套（ElfSeccompPatch.kt 注原文）：
`set_robust_list` / `rseq` / `clone3`。glibc 的 ld.so 在任何 preload（hook）之前就发
前两个 → DroidDeck 对自家 ld.so/libc 做了二进制补丁；nixport-rootfs 则在源码级做了
同样的事（`patches/glibc/0001`：set_robust_list 删除、rseq=false；0003：syscall wrapper）。

## 实证的死因链（为什么必须"树内一致配对"）

| 现象 | 根因 |
|---|---|
| payload 二进制（PT_INTERP=`/lib/ld-linux`）直接 execve → SIGBUS | 会话命名空间里 `/lib`、`/usr` 解析到 **linuxfs 的 ld.so（glibc 2.43）**，`LD_LIBRARY_PATH` 喂 nixport libc（2.41）→ **loader/libc 错配** |
| rootfs loader 显式调用树外程序 → SIGILL "cannot execute … when renamed" | fxd 守卫：loader 只认自己树内的程序 |
| rootfs python 栈（一致配对）| **健康**：移植 stage 1–5 全过、线程池/文件操作/探针全过 |

porter 本体（rootfs python，显式 loader 启动）= 一致配对 → 会话树里 stages 1–5 全绿。
stage 6 build.py（经 PT_INTERP 落到错配栈）→ -31。poolmatrix 对照：
rootfs libc 栈全过、linuxfs 栈 Bus error——**栈决定生死**。

## 结论：payload = rootfs 树内一致配对

- 全部组件（toolchain/dotnet/cs-tools/porter）装进 `rootfs/opt/nx2a/`
- 组装期把**每个 ELF 的 PT_INTERP 改写为树内 loader**（patchelf）
- 运行期 libc/libloader 全部来自树内（`LD_LIBRARY_PATH` = 树内库目录）
- seccomp 三件套由 nixport 源码补丁免疫；其余被禁调用由 DroidDeck hook 模拟
  （hook 与 rootfs 栈的兼容性已由 stage 1–5 实证）

## 已知边界

- DroidDeck hook + 线程的 Bus error（poolmatrix C：DroidDeck 自家 python + 自家 hook
  + 线程池 = Bus error）是 **DroidDeck 侧问题**（证据链已备，可提 issue）。
  adb root 树无此过滤器，全 7 阶段已实证 ✓；真 ARM Linux 盒子无 seccomp，原生可用。
- 会话树内点"构建"等 hook 修复或常驻构建服务；adb root 树构建今天已交付。

## 与 nixport-rootfs 上游的关系

- 继承：base 树机制、补丁 glibc（0001–0004）、fix-elf.py、配置参数化（FXD_PACKAGE）
- 裁剪：FEX / Mesa / fxshmd / x86 multilib / 安卓 flavor 暂不构建
- payload 二进制（dotnet/clang/cs-tools）的 PT_INTERP 改写是**新增步骤**
  （手机线靠"设备无 /lib → wrapper 改写"；DroidDeck 会话 /lib 存在，必须显式改写）


## 最终决定（2026-11-27 深夜）

FEX/x64-.NET 路线与 rootfs-借驻路线均放弃。定论：

1. 会话树的死因分层：PT_INTERP 错配（apphost SIGBUS）、fxd 守卫（loader 拒绝树外
   程序）、hook+python 组合缺陷（Bus error，DroidDeck 自家 python 也中招）、
   未定位的被禁调用（linuxfs libc 在 copytree 路径上，hook off 也死）。
2. adb root 树无过滤器：普通 payload 全 7 阶段实证 ✓（maliao1 → 包落库）。
3. payload 定形 = 普通 aarch64 Linux 程序（本文 README）：root 树 ✓、任何
   glibc ≥ 2.41 的盒子 ✓。DroidDeck 会话内点击构建待 DroidDeck 侧修复
   （hook+python 证据链已备）或常驻构建服务。
4. nexus：NX2A_LOADER/--library-path 方案已撤销（phone_port.py 回退）；
   fex 探针产物（x64 runtime、IL 构建思路）记录在案备查。


## 会话树探针数据（2026-11-27 深夜，全部一次点击实测）

| 探针 | 配置 | 结果 | 结论 |
|---|---|---|---|
| hook-test | 系统 python + hook on/off + 包内 dotnet --info | on: 死（历史）；off: 活 | 系统跑得了 --info， porter stage 1 仍死 |
| poolmatrix C | 系统 python + hook + 线程池 | **Bus error** | DroidDeck 自家 python + 自家 hook 也崩（他们的 bug）|
| pool_inner（dd-loader 探针 6）| rootfs python + 显式 loader + hook | **rc=0** | rootfs 栈 + hook 兼容 |
| dd-matrix v3 | dd 树全部组件 × hook on/off，**PT_INTERP 直接 execve** | 10/10 SIGBUS | PT_INTERP 模式会话不可用 |
| dd-loader 六连 | 全部组件 × **显式 loader** | clang ✓ buildpy ✓ pool ✓ py ✓（imports 需 pylibs）；dotnet ✗ SIGILL（apphost /proc/self/exe 拒绝）；nx ✗（DLL 在 loader 目录找）| 显式 loader 对非 apphost 全通 |
| plain-port | hook off + 系统 python + pack 原样 | stage 1 "Bad system call" | linuxfs libc 在 copytree 路径有未覆盖被禁调用 |

## 最终配置 = plain-port.sh（已交付）

hook off（不需要）+ 系统 python + LD_LIBRARY_PATH=pylibs + pack 原样。
adb root 树运行全 7 阶段 ✓（maliao1 包落库）；会话内点击构建不可解（见上表），
待 DroidDeck 修复（自家 python + 自家 hook 的 Bus error 证据已备）或 root 侧常驻构建服务。

## DroidSpaces 容器验证（最终交付形态）

2026-11-27 深夜：整个 payload 在 DroidSpaces 容器（Ubuntu 26.04 root 容器，
`/data/local/Droidspaces`）内**原生全速**完成全 7 阶段（全新无缓存）：
extract 1.3GB / rewrite / shader split / 12,691 Vulkan 着色器翻译 / clang 181 源 /
pack 0.1GB，总耗时 ≈ 60 秒，exit=0。包经 FUSE 桥回启动器库页 ✓。

容器内运行方式：系统 python 3.14 + 容器 glibc 2.43 + payload 二进制（2.41 构建 ⊂
兼容）+ 容器自带 Vulkan 栈（sysroot 只放链接件）。见 scripts/assemble.sh 与
runtime/nx2a-env.sh（容器与普通 Linux 盒子同一套）。


## 里程碑 0：显示 + GPU 链贯通（SDL3 + Vulkan，已实证）

容器内（Ubuntu 26.04 + anland Wayland 桥 + Mesa freedreno + /dev/dri/renderD128）：
`probe/sdl3_vk_clear.c` —— SDL3 wayland 窗口 + Vulkan swapchain 清屏 180 帧，exit=0。

- 窗口/表面：SDL3 wayland（`WAYLAND_DISPLAY=wayland-0`，`XDG_RUNTIME_DIR=/run/user/1000`，
  socket 由 anland 桥提供，uid 1000）
- GPU：`gpu: Adreno (TM) 830v1`（Mesa freedreno ICD + render node，原生渲染，非 virgl）
- 坑：①Ubuntu 26.04 的 libvulkan-dev 头文件缺 KHR surface 枚举项（Vulkan-Headers 新版
  拆分所致）→ 用 nxnative vendored 头（但注意 vendored 头也缺
  `VK_STRUCTURE_TYPE_SURFACE_CAPABILITIES_KHR` = 公开稳定值 1000000000，缺项自行补 define）
  ②Wayland 的 `currentExtent` = 0xFFFFFFFF → 必须回退用 SDL 窗口尺寸
  ③SDL3 的 `SDL_Vulkan_GetInstanceExtensions` 直接返回数组（与 SDL2 双调用不同）
- 编译器：容器 apt gcc 15（payload clang 在容器内 cc1 段错误，未解，不影响交付线——
  port 编译用的 payload clang 在容器里正常（stage 6 ✓），单跑 cc1 前端才崩）
