# nx2a-dd-payload

DroidDeck 上 nx2androidX 启动器的**自包含构建 payload**：一棵 rootfs 树 + 全部构建/运行
组件装在树内（`rootfs/opt/nx2a/`），**每个 ELF 的 PT_INTERP 改写为树自己的 loader**。

产物是一个普通 aarch64 Linux 程序包：解压到约定路径即可运行，链接/运行全部落在
**同一份补丁 glibc**（nixport 源码补丁：免疫安卓 app seccomp 的 `set_robust_list` /
`rseq` / `clone3`），Vulkan 使用 DroidDeck Ubuntu 自带的栈（无捆绑 Mesa/Turnip）。

## 为什么是这个形态（设计因果，详见 docs/design.md）

DroidDeck 的桌面会话树带安卓 app seccomp 过滤器，且 `/lib`、`/usr` 解析到 DroidDeck
自己的 Ubuntu（glibc 2.43）。任何"普通 Linux 二进制 + 外来 libc"的组合都会错配：

- payload 二进制 PT_INTERP=`/lib/ld-linux` → 会话里解析到 DroidDeck ld.so（2.43）
  + `LD_LIBRARY_PATH` 喂 nixport libc（2.41）→ **loader/libc 错配 → SIGBUS**
- rootfs loader 显式调用树外程序 → fxd 守卫拒绝（"cannot execute … when renamed"）

解法：**运行时唯一的 glibc 生态 = payload 自带的 rootfs**。PT_INTERP 改写后，内核直接
加载树内 loader + 树内 libc（一致配对），fxd 守卫（只认树内程序）反而全程满足，
hook（DroidDeck 的 LD_PRELOAD）继续模拟剩余被禁调用。已实证：rootfs python 栈在
会话树里跑过移植 stage 1–5。

## 布局

```
scripts/assemble.sh     在 DroidDeck 上运行（adb root）：从现有组件组装 dist/
runtime/nx2a-env.sh     运行环境（source 后 porter/build 可用）
runtime/nx2a-probe.sh   验证阶梯：dotnet → clang → nx_extract → build.py → 全 7 阶段
scripts/lib/fix-elf.py  继承自 nixport-rootfs（后续 sysroot 工作可用）
docs/design.md          设计与今晚全部实证
```

## 产物布局（安装到 /root/.local/share/nx2a/roots/dd/）

```
rootfs/                                  # 可重定位 Debian rootfs（补丁 glibc 2.41）
├── usr/lib/aarch64-linux-gnu/ld-linux-aarch64.so.1   # ← 所有 ELF 的 PT_INTERP 指向这里
└── opt/nx2a/
    ├── toolchain/{clang,bin,lib,glibc}  # clang/glslc/llvm-strip/lld + glibc sysroot
    │   └── glibc/usr/lib/.../libvulkan.so(.1)   # 链接件（运行期用 DroidDeck 自己的 Vulkan）
    ├── dotnet/                          # .NET runtime（跑 cs-tools）
    ├── cs-tools/{nx_extract,dmsh_xlate}
    ├── porter/  nxnative/  pylibs/      # porter 代码 + 依赖
    └── bin/{nx2a-env.sh,…}              # 运行脚本
```

## 构建

```sh
# 在 DroidDeck 上（adb root 或会话内均可，纯文件操作）：
./scripts/assemble.sh
# 产物：/root/.local/share/nx2a/roots/dd/nx2a-dd-payload.tar.gz
```

前置：patchelf（aarch64 静态，放在 `/root/.local/share/nx2a/tools/patchelf`）、
现有组件源（/opt 的 AppImage pack + roots/phone/rootfs，见 assemble.sh 头部参数）。

## 验证

```sh
source runtime/nx2a-env.sh
nx2a-probe.sh    # 阶梯：dotnet → clang → nx_extract → build.py → porter 全 7 阶段
```
