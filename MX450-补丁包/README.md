# MX450 无头 Metal 补丁包（v3.4.1 专用）

面向机器：**TIMI A34R（i7-11390H + Iris Xe `8086:9A49` + GeForce MX450 `10DE:1F97` / TU117 / 2 GB 显存）**，目标系统 **macOS Tahoe 26.7.5**（同时兼容脚本内的 macOS 15 分支）。

配套主教程（**先读教程再动手，所有分阶段顺序、分支判断和回退步骤都在里面**）：
**`D:\Desktop\黑苹果\MX450-补丁与上手教程.md`**

离线源码与固件在同级目录：`D:\Desktop\黑苹果\MX450-离线源码与固件\`（内含使用说明 `说明.txt`）。

---

## 1. 补丁到底是什么、解决什么问题

- **补丁文件**：`patches/0001-nvrmfb-headless-n0.patch`（标准 `-p1` unified diff）
  - SHA-256：`5d3b5604a8f6cac374f4e2c24db767314d92d805f205fe964f48cba07f03a9bb`
  - 只改一个文件：`kexts/NVRMFB/fb/nvrm-fb.cpp` 的 `NVRMNVDAFramebuffer::kapiInit()`，基于 **v3.4.1 tag**（原文件 SHA-256 `3c6276ff507966a8b72c64486a2c3bf5fe3d760aab23aa3019948f66a8c6d9b1`）。
- **预打补丁的完整源码**：`prepatched/nvrm-fb.cpp`
  - SHA-256：`494e12884fe6d9d90fc815efa6e43dd3013d28898b1c061c10edc4d6a5c5ffe6`
  - 不想跑 `patch` 时直接把它覆盖到 `nvidia-macos-driver-3.4.1/kexts/NVRMFB/fb/nvrm-fb.cpp` 即可，效果与 `patch -p1` **逐字节一致**（已在 Windows 侧双向比对验证）。
- **做了什么**：原版 `kapiInit()` 遇到 `getDisplays` 返回 `n == 0`（MX450 没有任何显示输出接在显卡上，属于正常现象）时只打印 `getDisplays: none` 然后 `return false`，既不往显示 nub 写 `connected-displays` 属性，也不清除启动守卫计数。结果是：
  1. `NVRM` 等满 20 秒显示头超时；
  2. 在 `boot hold` 期间做 10 轮（约 10 秒）显示加速栈 arm 重试，**拖住 WindowServer 的 `IOKitWaitQuiet`**，最后打 `boot hold RELEASED (display PARTIAL)`；
  3. `NVAccel` 的无头检查虽然能发现“没有 N 卡头、另一块核显在显示桌面”，但因 `headlessNoDisplayHere()` 读不到 `connected-displays` 而走不到 `early` 分支，白白等到 **70 秒** deadline（`60 + 10s settle`）才恢复 `MetalPluginName`；
  4. 启动守卫 `nullmoth-nv-starts` 只能靠用户态 `bootguard.sh`（桌面稳定 45 秒后）清掉；若期间断电两次计数到 2，或 macOS 26 用户态 `nvram` 写入触发 `#590` 静默失败，就会触发**启动守卫自锁**（驱动下次开机直接拒绝启动）。
- **打补丁后**：`getDisplays` 调用成功但 `n == 0` 时，在**当前这个 nub（`getProvider()`）**上写 `connected-displays = 0`，调用现成的 `fbGuardCleared("NVKMS enumerated zero display handles on a headless GPU")`（内核态直接删 `nullmoth-nv-starts`、写 `nullmoth-nv-ok=1`、设 `debug.nvrmfb_guard_cleared=1` 并请求立即同步 NVRAM），打印 `NVRM-fb: ENUMERATED: 0 connected display(s) of 0 handle(s) -- headless nub`，然后照旧 `return false`（**NVRMFB 本来就不该在无头卡上启动显示头**）。
  - `gNDpy` **保持 `-1` 不动**，这样串行发布的其余 3 个 nub（`nvfbheads=4`）都会进入 `if (gNDpy < 0)` 并在各自 nub 上写好 `connected-displays = 0`。
  - `NVRM` 等头循环第 0 秒即命中 `nvrmNoDisplayAnywhere()` 为真 → `earlyRelease` 为真 → **在 arm 之前**放行 `boot hold`，WindowServer 立刻在核显上起来；随后仍在后台跑 arm 重试不影响桌面。
  - `NVAccel` 下一轮 2 秒轮询即满足 `early = other && headlessNoDisplayHere()`，几秒内恢复 `MetalPluginName`，不需要再等 70 秒。
  - `NVRM`、`NVAccel`、`NVRMAGDC` 以及 `NVRMFB` 的 ABI（`OSBundleLibraries` / `IOKitPersonalities` / 两个 ABI 头）全都没动，**只需重编 `NVRMFB` 一个 kext**，版本号 `Info.plist` 沿用官方包里的 `3.4.1`（源码树里的 `0.1` 不能用，否则版本倒退）。

---

## 2. 目录与文件清单

```
MX450-补丁包\
├─ README.md                              ← 本说明
├─ SHA256SUMS.txt                         ← 本包所有文件（除 SHA256SUMS.txt 自身）的 SHA-256
├─ patches\
│  └─ 0001-nvrmfb-headless-n0.patch       ← unified diff 补丁 (-p1)
├─ prepatched\
│  └─ nvrm-fb.cpp                         ← 已打好补丁的完整 nvrm-fb.cpp (v3.4.1)
└─ scripts\
   ├─ build_nvrmfb_offline.sh             ← 在 macOS 上离线编译 NVRMFB 并组装成官方格式安装包
   ├─ check_system_state.sh               ← 只读诊断收集脚本（不动系统，输出报告到桌面）
   ├─ auxkc_dryrun.sh                     ← AuxKC 干跑预演（只写临时目录，绝不碰线上 AuxKC）
   ├─ nvcard.sh                           ← 用 NVRAM 变量 nullmoth-remove 开关 N 卡（不改 config）
   └─ nmtrust_amfi.sh                     ← 可选进阶：NMTrust 两步开启 AMFI（含一键备份与恢复）
```

---

## 3. 五个脚本速查（全部在 macOS 终端运行）

> 建议先把整个 `MX450-补丁包` 从 U 盘拷到 macOS 桌面或家目录（例如 `~/MX450-补丁包`），在本地磁盘上运行脚本，避免 FAT32 U 盘权限/路径烦恼。所有 `.sh` 均已保存为 **UTF-8 无 BOM + LF 换行**，并已通过 `bash -n` 语法检查；补丁核心逻辑、ABI 一致性和脚本流程已核对源码并在模拟环境中测试，但 **kext 本体必须在 macOS + 完整 Xcode 下编译**，最终效果需在你的实机重启后按主教程「源码编译补丁版 NVRMFB.kext」一章末尾的逐条验收清单确认。

| 脚本 | 作用与用法 | 是否改系统 |
|---|---|---|
| `build_nvrmfb_offline.sh` | 普通用户运行（不要 sudo 跑编译）：<br>`bash build_nvrmfb_offline.sh --offline /Volumes/MACUSB/MX450-离线源码与固件 --work "$HOME/NullMothBuild"`<br>可选 `--method patch`（默认 `prepatch`）、`--minver 15.0`、`--allow-extra-warnings`（仅链接器 libkmod 警告触发 exit 4 且无 `error:` 时用）、`--install`（编完自动跑官方安装器）。 | 编译阶段只写 `--work` 目录和 `~/Downloads` 里一份 `.run` 副本；加 `--install` 才改系统。 |
| `check_system_state.sh` | `sudo bash check_system_state.sh` → 在桌面生成 `MX450-diag-<时间戳>.txt`（11 节状态 + 自动分支提示 A/B/C/D/E）。 | **只读**，仅写报告文件。 |
| `auxkc_dryrun.sh` | 装驱动前预演：`sudo bash auxkc_dryrun.sh --pkgroot ~/NullMothWork/pkgroot`<br>若提示缺 KDK 可加 `--kdk /Library/Developer/KDKs/KDK_...kdk`。对比 A（官方无 `-x`）/ B（官方非 `-x` 重试 `-p`）/ C（WhateverXe 官方 `-x`+`-p`）三套参数下 7 个核心 kext 是否在集合内。 | **只写临时输出目录**（默认 `~/auxkc-dryrun-*`），绝不替换线上 AuxKC。 |
| `nvcard.sh` | `sudo bash nvcard.sh off`（下次重启起 N 卡驱动整套关闭，跨重启保留）<br>`sudo bash nvcard.sh on`（恢复驱动开启，并尝试清残留计数）<br>`bash nvcard.sh status`（查看当前 NVRAM/驱动状态）<br>`bash nvcard.sh howto`（打印进不去桌面时的救援步骤） | 只写/删 `7C436110-...:nullmoth-remove` 等 3 个 NVRAM 变量（不在 `NVRAM.Delete` 里）。若遇 macOS 26 `#590` 或 SIP（如路线 1 `csr=0x0803` 缺 `0x40` NVRAM 写权限位）拒绝写 NVRAM 会明确报错并给出 Windows 改 `config.plist` 的替代办法（在 `EFI-NullMoth` 的 `0x0A43` 下写 NVRAM 权限齐全）。 |
| `nmtrust_amfi.sh` | 仅当你已在 `EFI-NullMoth` 下稳定用上 N 卡、想恢复 AMFI 全开时按教程两步执行：<br>1) `sudo bash nmtrust_amfi.sh --add --efi-oc /Volumes/EFI/OC --pkgroot ~/NullMothWork/pkgroot` → 重启验证 `routed=2, hashes>=1, allowed>=1`<br>2) `sudo bash nmtrust_amfi.sh --on --efi-oc /Volumes/EFI/OC` → 重启<br>查看状态：`bash nmtrust_amfi.sh --status [--efi-oc /Volumes/EFI/OC]`；回滚：`sudo bash nmtrust_amfi.sh --off --efi-oc /Volumes/EFI/OC`；撤掉 kext：`sudo bash nmtrust_amfi.sh --remove-kext --efi-oc /Volumes/EFI/OC`（须先 `--off`）。 | 修改 `--efi-oc` 指定的 `config.plist`（**改前自动备份 `.bak` 到同目录**）并复制/删除 `Kexts/NMTrust.kext`。**只对 U 盘上实际启动用的 EFI 操作**。若 `--on` 后黑屏，进 Windows 用同目录 `config.plist.mx450-codesign-on-*.bak` 覆盖回 `config.plist` 即可。 |

---

## 4. 必须记住的 10 条避坑规则

1. **OpenCore 1.0.5 按 Space 不能编辑 boot-args！** Space 的作用只是“显示隐藏的辅助条目”（如 Recovery、Reset NVRAM）。想临时让 N 卡不启动，用 `sudo bash nvcard.sh off`（改 `nullmoth-remove`），或在 Windows 改 U 盘 `EFI\OC\config.plist` 的 `boot-args` 末尾加 ` -nvoff`。
2. **路线 1 的 `disable-gpu` 在本机管不住 N 卡驱动！** `disable-gpu` 是 **WhateverGreen** 读取后调用 **Lilu** `processSwitchOff()` 终止独显 PCI 设备的属性；NullMoth 任何 kext（含 `NVRM`）都不读它。而**本机路线 1 `EFI` 没有加载 WhateverGreen**、也没给 MX450 写伪装 `class-code`（issue `#104` 里真正让 NVRM 匹配失败的是 `class-code=FFFFFFFF`），所以单独这个 `disable-gpu` 不会拦下 `NVRM`。只要驱动装进过 `/Library/Extensions`，切回路线 1 EFI 后 `NVRM` 主 kext 仍会去认领 MX450、跑 `go(2)`、加 `nullmoth-nv-starts`（只是缺 `nvfb=1`/`nvaccel=1` 导致 NVRMFB 和 NVAccel 不启动，桌面留在核显上）。想真正让整套 N 卡驱动休眠：在切走 `EFI-NullMoth` 前先执行 `sudo bash nvcard.sh off`（注意路线 1 的 `csr-active-config=0x0803` 不含 `0x40` NVRAM 写权限位，`nvram` 写删可能被 SIP 拒绝，设好后再切 EFI 最稳），或在路线 1 `config.plist` 的 `boot-args` 里也加 ` -nvoff`。
3. **`boot-args` 用 `sudo nvram boot-args=...` 改了下次必丢！** 本机两套 EFI 都把 `boot-args` 放在 `NVRAM.Delete` 里，OpenCore 在进 Picker **之前**就会删掉并用 `config.plist` 的值重写。改 `boot-args` 只能改 `config.plist`（或用脚本改 NVRAM 里不在 Delete 列表的 `nullmoth-remove`）。
4. **`CHECK=1` 通过 ≠ 可以放心实装。** 官方 `install.sh` 在第 441 行 `CHECK PASS (nothing changed)` 就退出了，此时还没检查 SIP 是否关闭、还没检查固件、还没做 `kexts_lost`（不保证不丢 `AppleIntelTGL*`）。提前用 `auxkc_dryrun.sh --pkgroot ...` 预演更准。
5. **不要在 Finder 里打开 `pkgroot` 文件夹！** 只要 Finder 进去看一眼就会生成 `.DS_Store`，`install.sh` 的 `sums_complete.sh` 会因“包内出现未列入 SHA256SUMS 的文件”直接 `die`。误开就用 `find <pkgroot路径> -name .DS_Store -type f -delete` 清理。
6. **所有解压与安装都在 APFS 上做**（如 `~/NullMothWork`、`~/NullMothBuild`），绝不在 FAT32 U 盘上解压源码或运行 `install.sh`。
7. **`NVIDIA-Linux-x86_64-620.70.06.run` 永远只当数据解压、绝不执行**，且绝不放进 `pkgroot` 里。安装时显式传 `NULLMOTH_FW_RUN=<.run 的绝对路径>`（或先拷一份到 `~/Downloads/`），因为 `install.sh` 会在 `/var/tmp` 私有副本里运行。
8. **给 2 GB 的 MX450 关掉 AI 依赖 staging**：实装时带上 `NULLMOTH_AI=0`（脚本会自动带上），避免把几 GB 的 CUDA/AI 环境塞进 `/Library/NullMoth`。
9. **N 卡 Metal 不会让内屏变快，也没有 Optimus/CUDA/DLSS**：内屏永远由 Intel 核显显示；只有主动通过 `MTLCopyAllDevices()` 挑到 N 卡（或自己通过列表放行的应用）才会用到 MX450。`nvmtl-allow.txt` 必须保持 `root:wheel`、`644`（让 `_windowserver` 可读，否则 CoreDisplay 会陷入 `Failed to create MetalDevice` 崩溃循环）。
10. **睡眠/重启风险**：TU117 在 macOS 上的睡眠唤醒（`#159`）与后台空闲断电（`#672`）在官方记录中并未完全修好。实验阶段建议 `sudo pmset -a sleep 0 disksleep 0`，需要长续航办公时用 `sudo bash nvcard.sh off` 彻底关掉 N 卡驱动。
