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
