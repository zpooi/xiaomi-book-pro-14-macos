# EFI-NullMoth 详细教程 —— 把 MX450 当作第二块 Metal 设备（实验路线）

> 交付位置：
> - `D:\Desktop\黑苹果\EFI-NullMoth\`（96 个文件，39,459,543 字节，约 38 MB）—— 本教程使用的独立 EFI
> - `D:\Desktop\黑苹果\EFI\`（98 个文件，48,806,113 字节，约 47 MB）—— 路线一 EFI（同样已按 Tahoe 26.7.5 更新，2026-12-24 加入 SimpleHDA 1.0.3 等基础适配；2026-12-25 两套 EFI 同步加入 SSDT-PL1/SSDT-PL2 温控，见路线一指南 §5.11；2026-12-25 晚路线一又加入 IntelSSTDMIC 1.0.8 内麦尝试，见路线一指南 §5.12；回退备份在 `回退备份-20261224\`、`回退备份-20261225-温控\`、`回退备份-20261225-温控-PL2\` 与 `回退备份-20261225-未适配尝试\`）
> - `D:\Desktop\黑苹果\macOS-Tahoe-26.7.5-Recovery\`（960,530,321 字节，约 916 MB）—— macOS Tahoe 26.7.5（25G450）恢复镜像（已校验）；旧 Sequoia 15.8.5 镜像仍在 `macOS-Sequoia-15.8-Recovery\`，保留作回退
> - `D:\Desktop\黑苹果\软件\` —— **本教程用到的全部软件**（约 600 MB，26 个受校验文件 + README/校验清单共 28 个文件：`macOS\` 下的核显/显卡驱动包、SimpleHDA、IntelSSTDMIC、Tahoe 版 Wi-Fi/蓝牙 kext 归档、1401 与 2 个自带工具脚本，`Windows\` 下的格式化工具 Rufus/DiskGenius、一键制作 U 盘脚本、校验/解压/配置工具），已全部下载并核对 SHA-256；清单与用途见 `软件\README-软件清单.md`、校验值见 `软件\SHA256SUMS.txt`
> - `D:\Desktop\黑苹果\EFI-NullMoth-SHA256.txt` —— EFI-NullMoth 全部 96 个文件的 SHA-256 清单
> - `D:\Desktop\黑苹果\EFI-使用说明.md` —— 路线一（只用核显）的说明书；本教程阶段 1、2 会用到它
>
> 校验状态：`ocvalidate`（OpenCore 1.0.8）对 `EFI-NullMoth/OC/config.plist` 校验 **0 问题**；13 个 ACPI（24 个 .aml：11 张启用的基础 SSDT + 13 张 PL1/PL2 含备选）、3 个驱动、32 个 Kext 条目与磁盘文件逐项核对 **0 错误 0 警告**。
>
> **性质：纯实验，没有任何同型号先例。** 本教程的目标是：内屏和桌面继续由 Iris Xe 核显驱动（WhateverXe），同时让 N 卡驱动 **NullMoth 3.4.1** 把 MX450 加载成一块“无显示输出、可被应用选择的第二块 Metal 3 设备”。**不是**让 MX450 接管内屏，也**没有**“核显不够用时自动切换”的功能（macOS 没有这种机制，Windows 的 Optimus 也不是按负载切换的）。NullMoth 官方支持表把移动版 Turing 标为 Pending；MX450（10DE:1F97）在 NullMoth 仓库里 **0 条报告**；2 GB 显存/小 BAR 的 Turing 移动卡也没有先例。**可能成功，也可能黑屏、花屏、panic 或应用崩溃。请不要把它当作唯一系统或用于存放重要数据，并按 §11 准备好回退。**

---

## 目录

1. 原理与预期（先看懂再动手）
2. 这份 EFI 改了什么
3. 需要准备的东西（清单 + 下载地址 + 校验值）
4. 阶段 0：Windows 侧准备（备份、BIOS）
5. 阶段 1：从零制作 macOS 安装 U 盘（系统盘）并安装 macOS Tahoe 26.7.5（使用路线一 `EFI\`）
6. 阶段 2：安装 WhateverXe Graphics 0.4.6（核显加速）
7. 阶段 3：切换到 `EFI-NullMoth` 并确认能进桌面
8. 阶段 4：安装 NullMoth 驱动 3.4.1
9. 阶段 5：验证 MX450 是否加载成功
10. 使用说明（装好之后怎么用、性能与限制）
11. 故障排查（黑屏 / panic / 不加载 / 找不到启动项等）
12. 回退与卸载（完整步骤）
13. 附录：命令速查、文件清单、校验值、参考来源

---

## 1. 原理与预期（先看懂再动手）

### 1.1 本机的实际情况

| 项目 | 情况 |
|---|---|
| 机型 | TIMI A34R（小米笔记本），i7-11390H（Tiger Lake-H35，4 核 8 线程），16 GB DDR4-3200，KIOXIA 512 GB NVMe |
| 内屏 | BOE 2560×1600 120 Hz eDP，**物理连接在 Intel Iris Xe 核显上**（核显 8086:9A49，96 EU） |
| 独显 | NVIDIA GeForce MX450 2 GB（Turing TU117，10DE:1F97）。没有显示输出接到内屏（muxless）；此前唯一验证过的 USB-C→DP 外接输出是走**核显**的 Thunderbolt/USB-C 通路，MX450 有没有接 HDMI 仍未确认 |
| 原本的系统 | Windows 11（本机） |

### 1.2 macOS 下“用上 MX450”有哪几种可能

1. **把 MX450 当第二块 Metal 设备（本教程路线）**：核显（WhateverXe）继续驱动内屏和桌面；NullMoth 驱动把 MX450 加载成一块 headless（无显示输出）的 Metal 设备，暴露给应用。应用自己枚举设备时可以用它做计算/渲染（支持选择 Metal 设备的软件、Lightroom AI Denoise、Blender 等）。**这是 Tiger Lake + WhateverXe 环境下被报告过可行的用法**（参见 NullMoth issue #649：i5-11320H + Iris Xe 9A49 + GTX 1650 `1F9D` TU117，macOS 26.7.3，桌面留在 Iris Xe，四个 NullMoth kext 加载，GTX 1650 报告 Metal 4；以及 #555、#800）。**关于 `#649` 的 AuxKC 共载报错，2026-12-26 源码级复核有重要修正**：`#649` 里报 `AppleCentauriManager` → `AppleEmbeddedPCIE` 的那条手动命令带了 **`-L`（`kmutil` 的 `--no-system-collection`，排除 SystemKC）且没传 `-S`**，同时用了 `-x`；是 `-L` 排除了 SystemKC 才导致依赖解析失败。NullMoth 3.4.1 官方 `install.sh`（`--repository "$EXT" -B $KB -S $KS`，**不带 `-L`**）和 WhateverXe-Graphics 官方 `tools/auxkc.sh`（同样 `-B -S` 不带 `-L`）参数都正确，3.4.1 还有 `kexts_lost` 防漏检查与失败回滚——所以**官方 3.4.1 在本机 26.7.5 上有机会直接共载成功，不再是“必败、先不装”**。仍需注意：
   - `CHECK=1` 只核对 4 个 `com.nullmoth.*` ID、不跑 `kexts_lost`，`CHECK PASS` 不能代替实装的丢失检查；
   - 用 1401 app 代装时，实装前写入 EFI 的 `NMTrust.kext`/`Tools/NullMothSafe.efi` 在失败回滚时不会撤回（建议优先直接用官方 tar.gz 的 `install.sh` 或严格备份 EFI）；
   - **若遇到 `getDisplays: none` / `heads 0 connectors 0`**（如同为无头 TU117 的 `#800`/`#636`），3.4.1 原版 `NVRMFB` 在 `n == 0` 分支早退会导致白等约 30 秒才放行 WindowServer、再多等 60 秒以上才放出 N 卡 Metal；详细原因与只需重编 `NVRMFB.kext` 一个文件的源码补丁见新增专题报告 **`MX450-NullMoth-魔改可行性研究.md`**。
   - 另注意本 `EFI-NullMoth` 里 `amfi_get_out_of_my_way=0x1 amfi=0x80` 会关闭整个 AMFI，与 WhateverXe `AMFIAnchor` 要求的 “Keep AMFI enabled” 有潜在冲突：首次测试若核显 Metal 异常，应优先按 `MX450-NullMoth-魔改可行性研究.md` §4.1 走 `NMTrust.kext` 两步法恢复 AMFI（`gfxrst=4` 对本机非必需，`WhateverXe` 不注册 `WhateverGreen` 元类名）。
2. **让 WindowServer 整个桌面的合成都在 NVIDIA 上跑，再拷回核显内屏（`nmhybrid=1..4`）**：NullMoth 的实验开关。**本机不要尝试**：#649 里 NMIntelFB 在 WhateverXe 已经占用 Intel 显示时永远抢不到面板；不加 WhateverXe 又在 `IOFramebuffer::extGetAttribute` panic；维护者 2026-12-03 回复 “Not fixed yet”。
3. **更换内屏输出到 NVIDIA（MUX 切换）**：本机没有 MUX，NullMoth 也不实现，macOS 没有这种开关。
4. **核显负载高时自动切到 MX450**：macOS 没有按负载自动切换的机制；Windows 的 Optimus 其实也是“按应用在启动时选 GPU”，不是按负载动态切换。本实验不提供自动切换。

### 1.3 本教程能达到的最好结果

- 系统正常进桌面，内屏在 Iris Xe 上，核显加速正常（和路线一一样）。
- `system_profiler SPDisplaysDataType` 能看到 **Intel Iris Xe** 和 **NVIDIA GeForce MX450** 两块卡，后者带 `Metal: Supported`。
- `kmutil showloaded --list-only | grep -i nullmoth` 显示 4 个 NullMoth kext。
- 某些支持多 GPU 的应用能选到 MX450；普通应用默认仍用系统默认 GPU（Intel）。
- 没有自动切换；没有内屏切到 MX450；没有 N 卡外接显示保证。

### 1.4 时间与风险预估

| 阶段 | 大约耗时 | 风险 |
|---|---|---|
| Windows 准备 + 做 U 盘 | 10–20 分钟 | 低（只要别选错磁盘） |
| 安装 macOS（联网下载系统组件） | 30–90 分钟（取决于网速） | 中（分区操作要仔细） |
| 安装 WhateverXe Graphics（核显加速） | 10 分钟 | 中（路线一，本身也是实验性方案） |
| 切换 `EFI-NullMoth` | 3 分钟 | 低–中（黑屏就换回原 EFI） |
| 安装 NullMoth 驱动 + 重启 | 10–20 分钟（首次启动可能停 1 分钟） | **高**（可能 panic/黑屏） |
| 验证与试用 | 10 分钟起 | 应用可能崩溃 |

**先保住退路：全程不要动内置硬盘的 EFI 分区（ESP）和 Windows 分区；EFI 只放在 U 盘上，另存一份 `EFI-route1` 在 U 盘里。** 这样任何一步失败都能换回原 EFI 启动。

---

## 2. 这份 EFI 改了什么（相对路线一 `EFI\`）

设计思路：**保留路线一已经配好的 WhateverXe 核显方案（内屏 + 图形加速），在其上叠加 NullMoth 的全部 OpenCore 要求。**

| 配置项 | 路线一 `EFI\` | `EFI-NullMoth\`（本实验） | 原因与说明 |
|---|---|---|---|
| `Kernel → Add` 顺序 | Lilu → AMFIAnchor → AMFIAnchorInjector → WhateverXe → VirtualSMC … | Lilu → AMFIAnchor → AMFIAnchorInjector → WhateverXe → **AMFIPass 1.4.1（新增）** → VirtualSMC … | WhateverXe 0.9.0 + Graphics 0.4.6 要求 AMFIAnchor 组合；NullMoth 要求 `AMFIPass.kext`，且必须在 Lilu 之后。AMFIAnchor README 把 AMFIPass 列为“可选、放在 injector 之后”的插件，二者共存顺序合法 |
| `Kernel → Add` 条目数 | 33 条 / 29 启用（含新增 SimpleHDA 1.0.3、IntelSSTDMIC 1.0.8；IntelBTPatcher 已禁用） | **32 条 / 28 启用**（新增 `AMFIPass.kext` 1.4.1，官方 Acidanthera/Dortania 构建；不含 SimpleHDA、IntelSSTDMIC，音频由 NMXAudio 负责；IntelBTPatcher 同样禁用） | 让 WindowServer（平台二进制）能加载未被 Apple 签名的 Metal 驱动 bundle。没有它，装了 NullMoth 后会出现“有鼠标的黑屏/没有 Metal 设备” |
| `NVRAM → boot-args` | `-v debug=0x100 keepsyms=1 -allow3d -disablegfxfirmware -wex-tgl-edp-keep -vi2c-force-polling -igfxdvmt -ibtcompatbeta revpatch=sbvmm,cpuname -btleadv alcid=13 -sstdmiclayout=1` | 在 `-igfxdvmt` 之后插入 NullMoth 参数：`nvfb=1 nvaccel=1 nvfbheads=4 -nvkmsnosmooth amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0 nvrmsettle=10000`，末尾再追加 `-amfipassbeta`（两套 EFI 共有的 `-ibtcompatbeta revpatch=sbvmm,cpuname -btleadv` 保留；`alcid=13` 与 `-sstdmiclayout=1` 只在路线一，本 EFI 音频走 NMXAudio） | NullMoth 参数：前 7 个是 README 必选项（framebuffer + 加速器 + 4 个 display head + 三项 AMFI 放松），`nvrmsettle=10000` 是 1401 对 Turing（1Exx/1Fxx/218x/219x，MX450 是 1F97）自动追加的 GSP 稳定等待（3.4.1 之前有 Turing 卡停在 AppleKeyStore 的问题）。Tahoe 参数：`-amfipassbeta` 是 AMFIAnchor README 对 Tahoe 使用官方 AMFIPass 1.4.1 的要求（该条目已允许 Darwin 25）；`-ibtcompatbeta` 是 1401 的 `tahoe-intel-bt` 规则写的，但只有 IntelBTPatcher 读取，本轮禁用 IntelBTPatcher 后已无效（保留无害）；`revpatch=sbvmm,cpuname`（boot-arg 优先于 NVRAM，写全 cpuname 才生效）；`-btleadv` 是 BTLEAdvFixup 的开关（见路线一指南 §5.7） |
| Wi-Fi / BLE Kext | ForbiddenItlwm 0.7.0、BTLEAdvFixup 0.9.13（Sequoia 构建，24.2.0–24.99.99） | **ForbiddenItlwm 0.8.0-alpha.2（Tahoe 构建）**、**BTLEAdvFixup 0.9.15（Tahoe 构建）**（25.0.0–25.99.99）；两套 EFI 同步替换；**IntelBTPatcher 在两套 EFI 都禁用** | 原 Sequoia 构建按 Kernel 版本限定不会在 Tahoe（Darwin 25）加载；Tahoe 构建来自 ForbiddenItlwm release `v0.8.0-alpha.2`（已核对官方 SHA256SUMS），其发布说明新增 26.7.5 等支持。BTLEAdvFixup README 要求同时使用它时禁用 IntelBTPatcher（两者钩同一组函数：IntelBTPatcher 在前时 0.9.15+ 会安全让路不 panic，在后加载才 panic；禁用是 README 的要求）并加 `-btleadv` |
| `csr-active-config` | `03080000`（0x803） | **`430A0000`（0x0A43）** | NullMoth 的测试值（允许未签名 kext + root patch 所需位）；它包含 WhateverXe 要求的 0x803 全部位（0xA43 ⊇ 0x803） |
| `DeviceProperties → Add` 的 MX450 | `PciRoot(0x0)/Pci(0x6,0x0)/Pci(0x0,0x0)` → `disable-gpu=01000000` | **整项删除** | **2026-12-26 源码复核修正**：`disable-gpu` 本身只是给 WhateverGreen → Lilu `processSwitchOff()` 读的属性（NVRM 并不读它）；本机路线一没装 WhateverGreen 也没写伪装 `class-code`，因此单独的 `disable-gpu` **不会**让 NVRM 匹配失败——真正在 `#104` 里让 NVRM 匹配失败的是同帖出现的伪装 `class-code=FFFFFFFF`。不过跑 NullMoth 时**仍然应当删掉它**（路线一的独立保护意图就是不让 N 卡被其他驱动打扰），且切回路线一也不能靠它来关 NullMoth（见 §12.1） |
| `DeviceProperties → Add` 的 iGPU | `framebuffer-patch-enable=01000000`、`framebuffer-stolenmem=0000C003` | 保持不变 | WhateverXe 在 DVMT 固定 60 MB 时的兜底（BIOS 能设 96 MB 时再加 `-igfxdvmt` 一起删掉，详见路线一指南 §6） |
| `Kernel → Block` | 空 | **保持为空（不加 `com.apple.iokit.IONDRVSupport` Exclude）** | NullMoth README 的通用表要求排除 IONDRVSupport（防止固件帧缓冲抢走 NVRMFB 的 display index 0），但 1401 脚本对“内屏接在 Intel 核显、核显未被 disable-gpu 禁用”的笔记本会**特意保持 IONDRVSupport 开启**（注释：排除它会让内屏变黑）。本机属于这种类型，而且 #649（Tiger Lake-H + WhateverXe）成功的配置即是如此。想按 README 原表试验时的做法见 §11 |
| `SecureBootModel` | Disabled | 不变 | NullMoth 必需 |
| `ResizeGpuBars` / `ResizeAppleGpuBars` | -1 / -1 | 不变 | NullMoth 要求保持现有值；安装器如遇 PCI 配置卡住可临时把 `ResizeAppleGpuBars` 设为 0，装好再恢复 -1（具体做法见 §11.2） |
| SMBIOS | MacBookPro16,2（三码为示例值） | 不变 | 1401 认可 MacBookPro16,2 运行 macOS 15/26（其 Tahoe 允许列表 `TAHOE_MODELS` 含 MacBookPro16,1/16,2/16,4 等；其中 **MacBookPro16,2 是仅核显的 13" 机型**，16,1/16,4 才是带独显的 16" 机型——旧版把“带独显机型”混写了。efidoctor 对 Tahoe 笔记本推荐 MacBookPro16,2）；且 #135 在 MacBookPro16,2 上有 Tiger Lake + 独显报告 |
| 其余 ACPI / 驱动 / Kext / NVRAM Delete | — | 两套 EFI 同步做了 2026-12-24 的基础适配 | 共同项：`IntelBTPatcher.kext` 禁用（README 要求，非“共存必 panic”）；`Booter.DevirtualiseMmio=False` + `MmioWhitelist` 空（路线一指南 §5.8）；`UEFI.Audio.AudioDevice=PciRoot(0x0)/Pci(0x1F,0x3)`；`prev-lang:kbd=zh-Hans:252` 并加入 `NVRAM→Delete`（确保覆盖旧值）；`VoodooI2C.kext` 的 TGL-LP 计时尝试调整（可能被 ACPI SSCN/FMCN 覆盖，以 BusConfig 为准，路线一指南 §5.6）；`revpatch=sbvmm,cpuname`；多处注释修正（IntelBTPatcher/BTLEAdvFixup/VoodooI2C/XHCI-unsupported）。`boot-args`、`csr-active-config` 和 `prev-lang:kbd` 都在 `NVRAM → Delete` 里，OpenCore 每次启动都会按 config 重写它们；2026-12-25 两套 EFI 同步加入自制 `SSDT-PL1.aml`（`ACPI→Add` 启用，仅 Darwin 下把 CPU PL1 限到 25 W，备选 15/20/25/30/35 W 同目录，详见路线一指南 §5.11） |

### 2.1 为什么保留 AMFIAnchor，又加 AMFIPass？

- **WhateverXe 0.9.0 的 README** 当前的安装要求是 Lilu + `WhateverXe.kext` + **AMFIAnchor + AMFIAnchorInjector**；并且明确写了“如果是从 AMFIPass 1.4.1 Mod 升级过来的用户，请移除它的 OpenCore 条目；保持 AMFI 启用；(对 WhateverXe 来说) `amfi=0x80` 和 `ipc_control_port_options=0` 是不需要的”。所以路线一里 AMFIAnchor 那两项是 WhateverXe 要用的，不能删。
- **NullMoth 3.4.1 的 README** 要求 `Lilu.kext` 与 `AMFIPass.kext` 都在 `Kernel → Add` 并启用，boot-args 带三项 AMFI 参数；其 `setup.sh` 用的 AMFIPass 是官方 `AMFIPass-v1.4.1-RELEASE.zip`（SHA-256 `07b266…`），我们采用的正是这个官方版，而不是 1401 给旧版 WhateverXe 0.8.7 准备的 `AMFIPass-v1.4.1-Mod-RELEASE.zip`。
- **AMFIAnchor 的 README** 明确把 `AMFIPass.kext` 列为可选插件（“for OCLP”），并给出共存顺序：Lilu → AMFIAnchor → anchor/injector kext → AMFIPass。也就是说，AMFIAnchor 管的是“信任 WhateverXe CA 签名的组件”，AMFIPass 管的是“绕过库验证让 WindowServer 能加载未签名 Metal bundle”，两者职责不同，可以同时工作。
- 本 EFI 自己也做了对照确认：route-1 的 WhateverXe 0.9.0 发布说明明确写着 **“Use with WhateverXe Graphics 0.4.6”**（0.9.0 发布于 2026-12-14，比 0.8.7 更新，包含多项 Tiger Lake eDP 修复），所以没有降级到 0.8.7。

### 2.2 注意：不要用 1401 的“Intel Xe 图形开关”来改这个 EFI

1401（NullMoth 的配套 app，v3.4.1，2026-12-09）里有一个可选的 Intel Xe 支持开关（脚本里的 `--xe on`）。它当前**硬编码**为 WhateverXe **0.8.7** + WhateverXe Graphics 0.4.6 + AMFIPass **Mod**（`AMFIPass-v1.4.1-Mod-RELEASE.zip`，WhateverXe-Graphics commit `85767ab`），不认 0.9.0，也没有 AMFIAnchor 逻辑。本 EFI 已手动配好 WhateverXe 0.9.0 + AMFIAnchor + 官方 AMFIPass 1.4.1，而且两套现有 EFI 都启用了 `WhateverXe.kext` 并加载 0.9.0：在这种状态下，**第 1 次**点“开启”只会把 EFI 里的 `WhateverXe.kext` 换成 0.8.7（旧的 0.9.0 改名藏到 `.WhateverXe-0.9.0.nullmoth-old`）并提示重启，**不会**立刻改 AMFIPass/WhateverGreen/参数；重启加载 0.8.7 后**第 2 次**点只运行 Graphics 0.4.6 安装包；把官方 AMFIPass 换成 Mod、关 WhateverGreen、追加 `-allow3d -disablegfxfirmware`、`csr |= 0x803` 等动作只发生在按“开启”的那一刻 WhateverXe 并未加载（且无 `xe-state`）的分支（例如换到不含 `WhateverXe.kext` 的配置）。点“关闭”会对已安装的 Graphics 0.4.6 直接运行作者的卸载脚本（移除 3 个 `AppleIntelTGL*` kext/GPUBundles 并重建 AuxKC），在无 `xe-state` 时**不会**恢复 0.9.0，也不清理 EFI 里的 WhateverXe 0.8.7 条目/备份。无论如何：**不要在这两套 EFI 上点“开启 Intel Xe 图形”或“关闭”**——WhateverXe 0.9.0 的 Tiger Lake eDP link-rate 表是 0.8.7 没有的（WhateverXe #210 有 9A49 + MX450 `1F97` 用户在 0.8.7 + 0.4.6 + AMFIAnchor 下内屏黑屏、报 `Phase 2/Event:TrainingError[b]` 的记录，作者建议换 0.9.0）；要回 0.9.0 需手动换回备份 kext 或还原 EFI。另外，本机有 NVIDIA 独显时 app 顶部的“WhateverXe 0.9.0 is loaded; Metal needs 0.8.7…”横幅会被隐藏，但 Intel Xe 卡片和按钮仍显示可用——别把它当作“没提示就安全”。

如果你用 1401 来装/卸 NullMoth 驱动：它只改与 NullMoth 安装相关的项（macOS 26 时加 `NMTrust.kext`、`HideAuxiliary=false`、两个 `NullMothSafe.efi` 启动菜单项及 `Tools/NullMothSafe.efi`；不动 WhateverXe/AMFIAnchor/官方 AMFIPass 条目），但**它安装驱动时会重建 AuxKC**，且实装前写入 EFI 的 `NMTrust.kext`、`Tools/NullMothSafe.efi` 与菜单项在驱动安装失败回滚时**不会被撤回**（2026-12-26 修正：`#649` 的 AuxKC 共载报错已查明主要源于手动命令里的 `-L` 参数，官方安装器本身不带 `-L`，见 §8.2 的预检说明；真正需要防的是失败回滚后残留的 EFI 新增项）。它不是“零风险”的操作，必须先备份 EFI 与 AuxKC 才考虑，优先直接用官方 tar.gz 的 `install.sh`。详见 `未适配项-尝试记录.md` §2.13 与 `MX450-NullMoth-魔改可行性研究.md`。

### 2.3 已知的“不保证”清单

- 没有 MX450 成功先例；Turing 移动卡在 NullMoth 支持表里为 Pending。
- 2 GB 显存对现代 Metal 应用/计算偏小；驱动是 NVK（Mesa Vulkan）+ 金属→SPIR-V 翻译层，性能和兼容性都不可能等同原生。
- Tiger Lake-H + NVMTLDriver 存在已知的 WindowServer/CoreDisplay 崩溃家族（3.4.1 仍能在 QEMU 复现）；部分应用（Premiere/AE #339、Photoshop #766）会因驱动崩溃。
- muxless 笔记本有背光归属（#538）与混合模式不稳定的历史报告（#793）。
- 2 GB 显存的小 BAR 机器在旧版驱动有“桌面约 1 分钟后黑屏只剩光标”问题，1401 1.14 之后改为保留 copy path（我们用的 3.4.1 已包含）；若仍遇到，可加 `-nvrmnoflip`（见 §11）。
- WhateverXe 0.9.0 / Graphics 0.4.6 只支持 Sequoia **15.8.x** 或 Tahoe **26.7+（低于 27）**；本教程已切换为 **macOS Tahoe 26.7.5**。**不要升级到 macOS 27**（上游尚无支持）；26.7.x 内的小更新通常兼容，但升级前先查项目 README/发布说明。
- **Tahoe 的音频限制**：macOS 26 不再自带 AppleHDA，AppleALC 在 Tahoe 上无法出声。本轮起路线一 `EFI\` 已内置 **SimpleHDA 1.0.3**（恢复 AppleHDA，与 AppleALC 协作，见路线一指南 §5.7）；2026-12-25 晚路线一又尝试加入 **IntelSSTDMIC 1.0.8** + `-sstdmiclayout=1` 驱动 Intel SST 内置数字麦克风（仅路线一，未真机验证，见路线一指南 §5.12）；本实验 `EFI-NullMoth\` 仍沿用原来的做法：NullMoth 3.4.1 安装器在 macOS 26+ 会自动安装它自带的 **NMXAudio** 音频驱动（FreeBSD HD Audio 移植；需要机内有标准 HD Audio 控制器），所以装完 NullMoth 后声音应恢复。只跑路线一而不装 NullMoth 时用 SimpleHDA 即可；如改用 NMXAudio（`sudo ./install.sh --audio-only`），请确保 SimpleHDA 不生效（在路线一 EFI 上加 `-shdaoff` 或禁用 SimpleHDA.kext，或直接用 `EFI-NullMoth\`）——两者二选一。

---

## 3. 需要准备的东西（清单 + 下载地址 + 校验值）

### 3.1 硬件

| 物品 | 要求 | 说明 |
|---|---|---|
| U 盘 | ≥ 16 GB，**推荐 16 GB 或 32 GB**（这样 Windows 自带格式化就能格成 FAT32）；64 GB 以上见 §5.3 | 里面要放：EFI（约 47 MB）+ 恢复镜像（约 916 MB）+ `软件\`（约 600 MB），总共约 1,535 MB（约 1.5 GB），16 GB 绰绰有余（阶段 3 再放第二份 EFI 约 38 MB 也够） |
| 目标系统盘 | 建议 ≥ 100 GB 空闲空间 | 本机 C: 仅剩约 33 GB，D: 剩约 142 GB，且只有一块 512 GB NVMe。**推荐先试外置 USB SSD/硬盘盒**（零风险）；要装内置盘就对 D: 压缩卷。详见路线一指南 §3.1 |
| 另一台电脑/手机热点 | 可选 | 恢复安装时需要联网下载 macOS；家里 Wi-Fi 即可（本 EFI 带 Intel AX201 Wi-Fi 驱动，恢复环境大概率能联网） |

### 3.2 本机电脑上已有的文件（`D:\Desktop\黑苹果\`）

| 文件/文件夹 | 大小 | SHA-256 / 说明 |
|---|---|---|
| `EFI\` | 98 个文件，48,806,113 字节（约 47 MB） | 路线一 EFI（Tahoe 更新版 + 2026-12-24 基础适配 + 2026-12-25 SSDT-PL1/SSDT-PL2 温控 + 2026-12-25 晚 IntelSSTDMIC 1.0.8 内麦尝试），`config.plist` SHA-256 `036752238a72fb3934bd37e1d89996dc3ce8627c10de295baed8c6798ac6d562` |
| `EFI-NullMoth\` | 96 个文件，39,459,543 字节（约 38 MB） | 本实验 EFI（Tahoe 更新版 + 2026-12-24 基础适配 + 2026-12-25 SSDT-PL1/SSDT-PL2 温控），`config.plist` SHA-256 `fb6f977d7c338ad7b344cd4ffa775d400f85945cbabafec1eec46ef1b548c137` |
| `EFI-NullMoth-SHA256.txt` | — | 上表 EFI 全部 96 个文件的逐文件 SHA-256 |
| `macOS-Tahoe-26.7.5-Recovery\BaseSystem.dmg` | 960,530,321 字节 | `edddd0d5869caaa12e29e6996a04f11590280580976a119dbd42c24fa62fe18e`（已按 Apple chunklist 校验 92 个分块全部一致） |
| `macOS-Tahoe-26.7.5-Recovery\BaseSystem.chunklist` | 3,604 字节 | `06f7c498f856341f467ba1faedf2717fb2c172ae0aff4658a1467cbf46b711f9` |
| `软件\` | 约 600 MB | 全部所需软件（Windows 工具 + macOS 驱动/安装包 + Tahoe Wi-Fi/BLE kext 归档 + SimpleHDA + IntelSSTDMIC + 2 个诊断/HiDPI 脚本），详见 §3.3 与 `软件\README-软件清单.md` |
| `EFI-使用说明.md` | — | 路线一说明书（阶段 1、2 的部分细节以它为准） |
| `EFI-NullMoth-使用说明.md` | — | 本文件 |

> 镜像来源与版本：Apple `osrecovery` 返回 `AP: 140-93589`（board-id `Mac-5F9802EFE386AA28`，`os=latest`）。该板号在 OpenCore 1.0.8 `boards.json` 里对应 26.7 分支，`-os latest` 返回 **macOS Tahoe 26.7.5（25G450）** 恢复镜像（960,530,321 字节）。本机 DNS 把 `oscdn.apple.com` 解析到了坏节点，下载时改用 Akamai 节点分块 Range 续传，并根据 Apple chunklist 逐块校验全部一致。旧 Sequoia 15.8.5 镜像（AP `093-10615`，`Mac-AA95B1DDAB278B95`，888,615,275 字节，SHA-256 `c9fff24b…97cd1e`）仍保留在 `macOS-Sequoia-15.8-Recovery\`，仅在你想退回 Sequoia 时使用。

### 3.3 所需软件（已全部下载，在 `D:\Desktop\黑苹果\软件\`）

所有要用的软件都提前下载好了，并按官方发布清单核对了 SHA-256；**安装 macOS 之后不需要再联网下载任何驱动/安装包**（只有 macOS 安装器本身需要联网向 Apple 下载系统组件）。完整说明与来源见 `软件\README-软件清单.md`，逐文件校验值见 `软件\SHA256SUMS.txt`。

#### macOS 里要用的（`软件\macOS\`，共 16 个文件、约 315 MB（300.2 MiB）；其中 `tools\` 是本套件自带的 2 个小脚本；请把整个 `macOS` 文件夹复制到 U 盘 `K:\软件\macOS\`）

| 文件 | 大小（字节） | SHA-256 | 什么时候用 | 必需？ |
|---|---|---|---|---|
| `WhateverXe-Graphics-0.4.6.pkg` | 95,417,440 | `70d5045937c3d34dabf6c5b7faf001bec904f6c64b6c1d4d0d350bea62200933` | §6 阶段 2 核显图形加速 | **必需** |
| `nullmoth-nvidia-3.4.1.tar.gz` | 189,804,043 | `10919508bb2e3927e638f90b7b9e95af4aff96107fbd0821dea4c68866d55e2e` | §8.2 方案 A 手动安装 NullMoth 驱动 | **必需**（方案 A；若只用 1401 app 则可选） |
| `nullmoth-nvidia-3.4.1.SHA256SUMS.txt` | 2,032 | `c7e2d2d834f1d496538a9ef26916368b4d8a91e7ff342f1767847860e3f4a594` | 校验 tar.gz（官方 `SHA256SUMS.txt`） | 校验用 |
| `1401-Mac-3.4.1.dmg` | 3,315,857 | `ab58ea9331c6aad342dfcce639b33cab374677f7767b297e5f4cf50713c76dbe` | §8.3 方案 B 图形化安装/管理 NullMoth | 可选 |
| `1401-Mac-3.4.1.zip` | 2,857,366 | `3cde308cd6775bc636e959a364ba0a80c2c7967d72c503a3c7fa7dab10d3fbff` | 同上的 zip 版（备用） | 可选 |
| `WhateverXe-Graphics-0.4.6.SHA256SUMS` | 181 | `06ac953fb88e078d856b1c44d5e998e78a2a4347c024855cffbdfe79a46734a0` | 官方校验清单（含 pkg 哈希） | 校验用 |
| `WhateverXe-Graphics-uninstall.sh` | 2,209 | `7fe12e97ea090a39fcae4ca1ed6be3871c1516125ce9c02913afb0a7431ff1d4` | §12.4 回退时卸载核显图形负载 | 回退用 |
| `AMFIPass-v1.4.1-RELEASE.zip` | 191,154 | `07b266145906db41f4b13a7938fbb173ea28888cc1fa65f84417f8820adc961e` | 已解包进 `EFI-NullMoth`，归档留底 | 不需再装 |
| `WhateverXe-0.9.0-RELEASE.zip` | 2,332,586 | `cd360df8065b0a4a2ee360885f3b4eff20736e8a9a4dccc229e9bafc14c33e28` | 已解包进两套 EFI，归档留底 | 不需再装 |
| `ForbiddenItlwm-0.8.0-alpha.2-Tahoe.zip` | 16,068,186 | `7c50b2612448f011b51ac1bdccc149c731b49a45c36af2d30d20c57783e7757a` | 已解包进两套 EFI（`OC/Kexts/ForbiddenItlwm.kext`，Tahoe 构建，25.0.0–25.99.99），归档留底 | 不需再装 |
| `BTLEAdvFixup-0.9.15-Tahoe.zip` | 36,607 | `bc47004756fb289946c460a5d3ee9dfbc0f8b10a484fc10c3b041ed849e6268c` | 已解包进两套 EFI（`OC/Kexts/BTLEAdvFixup.kext`，Tahoe 构建，25.0.0–25.99.99），归档留底 | 不需再装 |
| `ForbiddenItlwm-0.8.0-alpha.2.SHA256SUMS.txt` | 814 | `f89d3958c2e53aff0ff9369daeecb6ec12ec8763137d5517cf1232d4625b2732` | 上述 Tahoe 归档的官方校验清单（ForbiddenItlwm release v0.8.0-alpha.2） | 校验用 |
| `SimpleHDA-Tahoe-v1.0.3-RELEASE.zip` | 3,982,876 | `b7876d9dc18da056d9dd9467fc4a2efc6bc8b64daeccf6a023770096c0a8dc3e` | 已解包进路线一 `EFI\OC\Kexts\SimpleHDA.kext`（恢复 Tahoe 的 AppleHDA，与 AppleALC 协作，见路线一指南 §5.7）；本 `EFI-NullMoth\` 未放 SimpleHDA（音频走 NMXAudio），归档留底 | 仅路线一用 |
| `IntelSSTDMIC-1.0.8-RELEASE.zip` | 734,629 | `dfd76204ff42e0d498dc8543c20b7c240f98a79bd2a57e9d21974b1c3d49432f` | 已解包进路线一 `EFI\OC\Kexts\IntelSSTDMIC.kext`（Intel SST 内置 DMIC 麦克风 kext，配 boot-arg `-sstdmiclayout=1` 与 SimpleHDA + AppleALC layout 13，见路线一指南 §5.12；未真机验证）；本 `EFI-NullMoth\` 未放（音频走 NMXAudio），归档留底 | 仅路线一用 |
| `tools\oc-postinstall-diag.sh` | 18,437 | `96ed25432b7717769fe5aa6a2764fa3289c66e393c17b395a85251fc7b4fc941` | 本套件自带的**只读诊断脚本**（macOS 上 `bash oc-postinstall-diag.sh`）：一次收集触控板完整驱动链与 BusConfig、显示/刷新率、核显与 Metal、音频（含路线一 `IntelSSTDMIC` 内麦 kext 状态与 HDEF layout）、蓝牙/Wi-Fi、NVRAM boot-args、Kext 加载、USB 与指纹设备（27C6:581A）、温控（`ZTHM`/`ZTH2`/`pmset -g therm/thermlog`/`lowpowermode`/`xcpm/hwp`/SMCProcessor 键）等状态并写到桌面（路线一指南 §5.4、§5.6、§5.10–§5.12） | 推荐 |
| `tools\hidpi-override.sh` | 14,145 | `a56bd39254a30854d129eb04519750074ca26bac5c375609ef00b06933f83bce` | 本套件自带的 **HiDPI 分辨率 override 脚本**（`dry-run/apply/restore/show`，给 2560×1600 内屏生成 1280×800 等 2× HiDPI 模式并自动备份；路线一指南 §5.5） | 可选 |

> 没有放进来的：`AMFIPass-v1.4.1-Mod-RELEASE.zip`（那是 1401 给 WhateverXe 0.8.7 用的改版，本 EFI 不用；见 §2.1/§2.2）、WhateverXe 0.8.7、`AutoPkg-Assets.pkg`、旧 Sequoia 构建的 ForbiddenItlwm 0.7.0 / BTLEAdvFixup 0.9.13 等。

#### Windows 里可能用到的工具（`软件\Windows\`）

| 文件 | 大小（字节） | SHA-256 | 用途 | 必需？ |
|---|---|---|---|---|
| `verify-sha256.ps1` | 2,933 | `03350139eeca6635da7cdbc2d89babf26e06e5c341d746c24068cdae5b8f864f` | 本教程附带的校验脚本（单文件或整份清单）；不想用也可以 `certutil` | 建议 |
| `make-macos-usb.ps1` | 12,508 | `4cfdb1324c99c74f5fb8fb40d371fb4a88ec553f756325a741b03e84df95ad9b` | 本教程附带的**一键制作 U 盘脚本**（Tahoe 26.7.5 版）：把 `EFI\`、恢复镜像、`软件\` 复制到已格式化的 FAT32 U 盘并逐文件校验（不格式化；先检查是可移动 FAT32 盘与空间） | 可选（推荐怕手误） |
| `rufus-4.16p.exe` | 1,985,016 | `8351a56c134aa6dd26a930d702cc3fd57f11ef90b17e55a8de960d5a73d46cfc` | Rufus 4.16 便携版：图形化把 U 盘格式化为 GPT+FAT32（**只做格式化，不烧录镜像**；教程 §5.3 方式 B） | 可选（格式化四选一） |
| `ocvalidate.exe` | 633,979 | `f459053cefdf1b2ff8c1d74d61d9dc5bb30ce72a4fcbf15bb29333e77d8d045f` | OpenCore 1.0.8 官方配置校验器：改完 `config.plist` 必跑 | 建议 |
| `7z2606-x64.exe` | 1,659,704 | `9b697f65ecc2d9b0152f5ee96d72dde522a7827690349d9307935dacf40f42ec` | 7-Zip 26.06：Windows 下解压 `.tar.gz`/查看 `.pkg` 内容（不需要可不解压，macOS 自带 tar） | 可选 |
| `DiskGenius_6.3.0.1909_x64.zip` | 53,656,589 | `7b86a1852e109703dc74b13066a1ce7b42a6182d0264eecfe77d27e7ab61064f` | DiskGenius 6.3.0 中文版：图形化删除分区→新建 FAT32→格式化→指派盘符（教程 §5.3 方式 C；适合 64 GB+ 大 U 盘建 16 GB 分区） | 可选 |
| `OpenCore-1.0.8-RELEASE.zip` | 10,544,084 | `2011e8b7216ecb2645d97ea710df965947edd406846e92050b9bc4190be6d27b` | OpenCore 1.0.8 官方发布包（含 `ocvalidate`、`macrecovery` 等工具；EFI 用的文件已在其内） | 参考 |
| `ProperTree-master.zip` | 546,288 | `eaffdf6524daf09f674f4f0e577065ff2175875ad381e068a889d6c8c744741a` | 图形化 plist 编辑器（需要系统已装 Python 3；新手用记事本 + ocvalidate 就够） | 可选 |
| `1401-Windows-3.4.1.zip` | 216,637,407 | `b7d029afd41fb7f82e1b1310b664053f8a77145c6bdc636b27018f4adc4f7045` | 1401 的 Windows 版：**图形化一键制作 macOS 安装盘**（方法二，教程 §5.9）：检测硬件→生成它自己的 OpenCore→下载恢复镜像并写 U 盘。**本教程手工路线不需要**；仅在手工路线反复失败时当独立备选 | 可选 |
| `1401-Windows-3.4.1.SHA256SUMS.txt` | 89 | `84fb41e4a9854c1b3bc3effb2a5dd524e26a3f53b79718abe426b7a58da4378b` | 上者的官方校验值 | 校验用 |

> 说明：
> - **制作系统盘需要的软件都在这里**：格式化 U 盘用 `rufus-4.16p.exe`（图形化，推荐）或 `DiskGenius_6.3.0.1909_x64.zip`，也可以用 Windows 自带的资源管理器（≤ 32 GB U 盘）/`diskpart`；复制文件用资源管理器或 `make-macos-usb.ps1`。为什么不需要“把镜像烧进 U 盘”的写盘软件，见 §5.1。
> - **不需要另找/下载**：balenaEtcher、VMware/Parallels、Python（除非你想用 ProperTree）、额外 kext 等都不用；Windows 自带的资源管理器/`diskpart`/磁盘管理/`certutil`/PowerShell 与 macOS 自带的终端/磁盘工具/Safari/`shasum`/`kmutil` 已足够完成全部流程。
> - **不需要安装**：Rufus 4.16 是便携版（免安装、不写注册表），DiskGenius 解压即用；`ocvalidate.exe`、`verify-sha256.ps1`、`make-macos-usb.ps1` 直接运行。7-Zip 是可选的官方安装包（主流程用不到：Windows 资源管理器能解压 `.zip`，macOS 自带 `tar`）。1401-Mac 是拖入“应用程序”的 app，WhateverXe-Graphics 与 NullMoth 是 macOS 安装包。
> - **1401-Windows 的定位**：图形化“制作 macOS 安装盘”工具（§5.9 方法二）。它基于 OpCore-Simplify 生成**它自己的** OpenCore EFI，**不是**本教程的 `EFI`/`EFI-NullMoth`，不要混用或互相覆盖；仅在手工 U 盘路线反复失败时当独立备选。

**核对 SHA-256 的方法**

- Windows 单个文件（cmd / PowerShell）：
  ```powershell
  certutil -hashfile "D:\Desktop\黑苹果\软件\macOS\WhateverXe-Graphics-0.4.6.pkg" SHA256
  ```
  或者用附带的脚本（更直观，可一次校验整个文件夹）：
  ```powershell
  powershell -ExecutionPolicy Bypass -File "D:\Desktop\黑苹果\软件\Windows\verify-sha256.ps1" -Manifest "D:\Desktop\黑苹果\软件\SHA256SUMS.txt" -BaseDir "D:\Desktop\黑苹果\软件"
  ```
- macOS（终端，在 U 盘或复制后的文件夹里）：
  ```bash
  cd "/Volumes/MACUSB/软件"
  shasum -a 256 -c SHA256SUMS.txt
  ```
  （每条应显示 `OK`；卷标按你实际起的名字替换 `MACUSB`。）

---

## 4. 阶段 0：Windows 侧准备（备份、BIOS）

### 4.1 必做检查与备份

1. **BitLocker 状态**（管理员 PowerShell）：
   ```powershell
   manage-bde -status
   ```
   若 C: 或 D:（或实际显示 `Protection On` 的那个盘符，下面用 `X:` 表示）显示 `Protection On`：先备份恢复密钥（`manage-bde -protectors -get X:`），并挂起保护（`manage-bde -protectors -disable X: -rc 2`）；分区操作完成后用 `manage-bde -protectors -enable X:` 恢复保护。**没有恢复密钥不要动分区。**
2. **备份内置 ESP（可选但建议）**：本机 ESP 只有 200 MiB（在 C: 盘前，与 Windows Boot Manager 共用）。本教程**不会往内置 ESP 写任何东西**（EFI 全程放 U 盘）；如果你想备份，可用 DiskGenius 打开内置盘 ESP 分区，把整个 `EFI` 文件夹复制到电脑上保存。
3. **关闭 Windows 快速启动**（本机 `HiberbootEnabled=1`）：控制面板 → 硬件和声音 → 电源选项 → 选择电源按钮的功能 → 更改当前不可用的设置 → 取消勾选“启用快速启动” → 保存。
4. **决定安装位置**（本机仅一块 512 GB NVMe，没有未分配空间）：
   - （推荐）外置 USB SSD/硬盘盒：零风险，macOS 装到外置盘。在 macOS 安装器的“磁盘工具”里选外置盘 → 抹掉 → APFS / GUID 分区图。
   - 内置盘：Windows 磁盘管理里右键 **D:** → “压缩卷”，压出 **≥ 100 GB**（例如 102400 MB）未分配空间；再右键未分配空间 → “新建简单卷”（NTFS，一路下一步即可，不用格式化也行）。**切勿动 C:、恢复分区、ESP、MSR。** 到 macOS 安装器时选中这个新建的分区抹掉成 APFS。
   - 确保安装期间电脑不会睡眠（插电）。
5. **记住 Windows 下各个分区的位置与大小**，安装器里只认大小和卷标，别选错。

> U 盘格式化与制作系统盘放在下一章（§5），从“拿到一个空 U 盘”开始一步步做：
> §5.3 格式化为单个 FAT32 分区、§5.4 复制文件（手动或一键脚本）、§5.5 校验、§5.6 首次启动测试。

### 4.2 BIOS 设置

开机按 **F2** 进 BIOS，**F12** 调出一次性启动菜单（以开机画面提示为准；小米/红米机型通常如此，部分版本为 Fn+F2 / Fn+F12）：

| 选项 | 设置 | 说明 |
|---|---|---|
| Secure Boot（安全启动） | **Off / 关闭** | 本机当前就是关闭的；开着无法启动 OpenCore |
| CSM（兼容性支持模块） | **Off / 关闭** | NullMoth 要求 CSM 关闭 |
| Above 4G Decoding | **On / 开启** | NullMoth 要求开启（N 卡要映射 4 GB 以上显存）；小米笔记本 BIOS 里可能没有这个选项，默认通常已开 |
| Fast Boot（快速启动） | 有则关闭 | 避免 U 盘启动项被跳过 |
| DVMT Pre-Allocated | 有 96 MB 就选 96 MB | 找不到或不能改就保持默认（多数小米 BIOS 没有；EFI 已按 60 MB 兜底：`-igfxdvmt` + `framebuffer-stolenmem`） |
| VT-d | 有则关闭 | 不关也行（`DisableIoMapper=True` 已处理） |
| VT-x（虚拟化） | 可保持开启 | 不影响 macOS；VBS 对 macOS 无影响 |
| SATA Mode | 无关 | 本机无 SATA 控制器 |

改完 BIOS 保存退出（通常 F10）。如 BIOS 里**没有** Above 4G 选项且无法确认是否开启，先按教程走，遇到 “PCI configuration end” 卡住时看 §11.2（含临时把 `ResizeAppleGpuBars` 设为 0 的具体做法）。

---

## 5. 阶段 1：从零制作 macOS 安装 U 盘（系统盘）并安装 macOS Tahoe 26.7.5

> 本章从“手里一个空 U 盘”开始，一步一步做到“U 盘能启动进 macOS 恢复环境并装好系统”。这一阶段用的是**原 `EFI\`（路线一）**，对应说明书 `EFI-使用说明.md`。之所以不直接用 `EFI-NullMoth` 安装：安装阶段没有 NullMoth 驱动，路线一已经验证过设计（安装器跑在固件帧缓冲上）；装好核显后再切实验 EFI 更可控。

### 5.1 先看懂：本教程的“系统盘”是什么，为什么没有“烧录镜像”这一步

很多人印象里的“制作系统盘” = 下载一个 ISO → 用 Rufus / UltraISO / Etcher 把 ISO “烧”进 U 盘。**本教程不是这种做法**，原因如下：

| 常见做法 | 通常用在哪 | 本教程为什么不用 |
|---|---|---|
| 把 ISO 镜像“烧录/写入”到 U 盘 | Windows/Linux 安装盘：镜像里自带完整可启动的文件系统 | 我们拿到的是 Apple 的**恢复镜像** `BaseSystem.dmg`。它不是 ISO，也不含完整系统；OpenCore 的用法是把它**当作一个普通文件**放在 U 盘的 `com.apple.recovery.boot\` 文件夹里，启动时由 OpenCore 虚拟成恢复分区再引导。**如果把 dmg “烧”成裸盘，`com.apple.recovery.boot\BaseSystem.dmg` 这个文件就没了，OpenCore 反而找不到恢复系统。** |
| 用 `createinstallmedia` 做完整安装盘 | 在另一台 Mac 上制作 | 本机只有 Windows，没有另一台 Mac；恢复镜像方案不需要完整安装器，进入 Recovery 后联网安装，效果相同（路线一指南 §3.3 方法 A 是留给有 Mac 的读者的） |
| 用“macOS 安装盘制作工具”一键生成 | 例如 1401-Windows | 已下载：`软件\Windows\1401-Windows-3.4.1.zip`。它确实是图形化的一键制作工具，但它会生成**它自己的** OpenCore 配置（见 §5.9 方法二），不是本教程的 `EFI` / `EFI-NullMoth`，只能当独立备选 |

**本教程的系统盘 = 一个普通的单分区 FAT32 U 盘，根目录放三样东西：**

```
K:\
├─ EFI\                                 ← OpenCore 引导（来自 D:\Desktop\黑苹果\EFI\）
│  ├─ BOOT\BOOTx64.efi                    （UEFI 固件会自动找 \EFI\BOOT\BOOTx64.efi 并运行）
│  └─ OC\config.plist、Kexts\、ACPI\、Drivers\、OpenCore.efi …
├─ com.apple.recovery.boot\             ← macOS 恢复镜像（OpenCore 启动后作为启动项出现）
│  ├─ BaseSystem.dmg                       （960,530,321 字节）
│  └─ BaseSystem.chunklist
└─ 软件\                                 ← 装系统期间要用的驱动/工具（可选但建议，之后不用联网下载）
   ├─ macOS\                              （WhateverXe Graphics 0.4.6、NullMoth、1401、卸载脚本）
   └─ Windows\                            （Rufus、DiskGenius、校验/复制脚本、ocvalidate 等）
```

启动流程：`按 F12 选 UEFI: U盘` → 固件运行 `\EFI\BOOT\BOOTx64.efi`（OpenCore）→ OpenCore 读 `\EFI\OC\config.plist` 加载 kext/ACPI → 并发现 `\com.apple.recovery.boot\BaseSystem.dmg`，**菜单出现后立刻按一下空格键**显示辅助条目，就会看到 `Recovery` / `macOS Base System`（本 EFI 的 `HideAuxiliary=True` 默认把它隐藏；菜单 5 秒后会自动引导默认项，所以动作要快）→ 选中后进入 macOS 恢复环境 → 联网安装系统。

所以“制作系统盘”实际要做的只有两件事：**① 把 U 盘格式化成单个 FAT32 分区；② 把上面三个文件夹/文件复制进去并校验。** 因此：

- **不需要**“写盘/烧录”软件（balenaEtcher、UltraISO、Rufus 的 ISO 模式等）；
- **需要**的软件是格式化工具（Rufus 4.16 便携版 / DiskGenius / Windows 自带资源管理器或 `diskpart`，任选其一）+ 复制文件（资源管理器，或附带的 `make-macos-usb.ps1` 一键脚本）。

**为什么是 FAT32：** UEFI 固件原生只认 FAT；FAT32 单文件上限 4 GB，而本盘最大文件 `BaseSystem.dmg` 是 916 MB、`1401-Windows-3.4.1.zip` 是 216 MB、`nullmoth-nvidia-3.4.1.tar.gz` 是 181 MB，都远小于 4 GB；Windows 也能直接读写 FAT32 分区，方便后面在 Windows 里换 `EFI`（§7、§12）。

### 5.2 准备：U 盘、文件、工具、盘符

**需要的东西**

| 物品 | 要求 | 检查方法 |
|---|---|---|
| U 盘 | ≥ 16 GB（推荐 16 或 32 GB）；**里面数据会被清空，先备份**；不要用带写保护开关的卡套 | 插到电脑，资源管理器“此电脑”能看到盘符和容量 |
| 电脑上的文件 | `D:\Desktop\黑苹果\EFI\`（约 47 MB）、`D:\Desktop\黑苹果\macOS-Tahoe-26.7.5-Recovery\`（约 916 MB）、`D:\Desktop\黑苹果\软件\`（约 600 MB） | 打开这三个文件夹确认都在（§3.2） |
| 格式化工具 | 四选一：**Rufus 4.16 便携版**（`软件\Windows\rufus-4.16p.exe`，推荐新手）、DiskGenius（`软件\Windows\DiskGenius_6.3.0.1909_x64.zip`）、Windows 资源管理器（U 盘 ≤ 32 GB 时）、`diskpart` 命令（任意容量） | §5.3 |
| 复制方式 | 手动：Windows 资源管理器；或一键脚本：`软件\Windows\make-macos-usb.ps1` | §5.4 |
| 校验方式 | `certutil`（自带）、`verify-sha256.ps1`（附带，可整份清单校验）、`make-macos-usb.ps1` 自带逐文件校验 | §5.5 |

**盘符约定：** 本章假设 U 盘插上后在“此电脑”里是 **`K:`**（卷标 `MACUSB`）。如果你的 U 盘是别的字母（比如 `F:`、`G:`），**把本章所有 `K:` 换成你的盘符**。确认方法：

1. 插上 U 盘（建议插机身的 USB-A 口，不要插扩展坞；先不要打开任何 U 盘里的窗口）。
2. 按 `Win + E` 打开“此电脑”，找到你刚插上的 U 盘那一行：看**盘符**（如 `K:`）、**卷标**、**总容量**、**可用空间**。
3. 记下盘符与容量。**核对容量是为了防止选错盘**——后面格式化会清空整块盘，选错会清空硬盘！

> 危险提示：笔记本里只有一块 512 GB 的 NVMe，它在系统里显示为**固定磁盘**（C:、D:）；U 盘一般显示为“可移动磁盘”，但大容量 U 盘（64/128/256 GB）和 USB 硬盘盒也都是可移动磁盘，**不要靠容量大小猜**。请按 §5.2 记下的**盘符、卷标、型号、总容量**核对，确认就是你刚插上的那个 U 盘再操作。

### 5.3 第一步：把 U 盘格式化为单个 FAT32 分区（四种方式任选其一）

> **U 盘里的原有数据会全部丢失。** 再次核对选中的是 U 盘（看容量/盘符），不是内置硬盘。以下四种方式效果相同，挑一种顺手的即可；只做其中一种，不要重复做。

#### 方式 A：Windows 资源管理器（U 盘 ≤ 32 GB 时最简单，零额外软件）

1. 插上 U 盘，按 `Win + E` 打开“此电脑”。
2. 在 U 盘图标上**右键 → 格式化(F)…**（右键前看一眼容量，确认是 U 盘）。
3. “格式化”窗口里：
   - **文件系统**：下拉选 **FAT32**（如果下拉里没有 FAT32，说明 U 盘 > 32 GB，改用方式 B/C/D）；
   - **分配单元大小**：保持默认；
   - **卷标**：输入 `MACUSB`；
   - 勾选 **快速格式化**；
   - 点 **开始**。
4. 弹出“格式化将擦除…所有数据”警告（可能两次）→ 点 **确定**。
5. 等进度条走完，出现“格式化完成” → 点 **确定**。
6. 成功标志：“此电脑”里该 U 盘卷标变为 `MACUSB`；右键 → 属性显示文件系统 **FAT32**，容量为整盘容量。

#### 方式 B：Rufus 4.16 便携版（图形化，推荐；任何容量都能做，只用它格式化）

文件：`D:\Desktop\黑苹果\软件\Windows\rufus-4.16p.exe`（1,985,016 字节；SHA-256 `8351a56c134aa6dd26a930d702cc3fd57f11ef90b17e55a8de960d5a73d46cfc`）。它是绿色软件，双击即用，不用安装。

1. （可选）校验后再运行：`certutil -hashfile "D:\Desktop\黑苹果\软件\Windows\rufus-4.16p.exe" SHA256`，结果应为上面的哈希。
2. 插上 U 盘，**双击** `rufus-4.16p.exe`。若弹出 SmartScreen“Windows 已保护你的电脑”：确认文件名/哈希无误后点 **更多信息 → 仍要运行**。
3. 核对 Rufus 窗口顶部的 **设备**：下拉框里选你的 U 盘（会显示盘符与容量，如 `K: [16 GB]`）。**如果显示的是 465 GB / 512 GB 之类的大容量盘，立即停止——选错了！**
4. 按下表设置（其余保持默认）：

   | Rufus 选项 | 选择 |
   |---|---|
   | 引导类型选择（Boot selection） | **非引导（Non bootable）**——列表最上面那一项 |
   | 分区类型（Partition scheme） | **GPT** |
   | 目标系统类型（Target system） | **UEFI（非 CSM）** |
   | 文件系统（File system） | **FAT32** |
   | 簇大小（Cluster size） | 默认 |
   | 卷标（Volume label） | `MACUSB` |
   | 快速格式化（Quick format） | 勾选 |

   > **不要**把“引导类型选择”改成“磁盘或 ISO 映像”然后去选 `BaseSystem.dmg`！Rufus 的 ISO/DD 模式是给 Windows/Linux/完整镜像用的，会把整盘重写为镜像裸数据，而本教程的恢复镜像必须保留为文件（见 §5.1）。Rufus 在这里**只负责格式化**。
5. 点窗口下方 **开始（START）**。
6. 弹出“警告：设备上的所有数据将被销毁” → 核对盘符/容量 → 点 **确定**。
7. 等状态栏进度走完、显示 **准备就绪（READY）** → 关闭 Rufus。
8. 成功标志：“此电脑”里出现卷标 `MACUSB` 的 U 盘。如果 Rufus 提示 FAT32 不可选或格式化失败（少数大容量盘），改用方式 C 或 D 只建一个 16 GB 的 FAT32 分区。

#### 方式 C：DiskGenius（中文图形化，适合大 U 盘建 16 GB FAT32 分区）

文件：`软件\Windows\DiskGenius_6.3.0.1909_x64.zip`。解压到任意文件夹（例如 `D:\DiskGenius\`），运行里面的 `DiskGenius.exe`（免费版功能就够）。

1. 插上 U 盘，打开 DiskGenius。**左侧磁盘列表**里选中你的 U 盘（看容量和型号；**不要选到 512 GB 的硬盘**）。
2. 右键该 U 盘 → **删除所有分区** → 确认 → 点顶部 **保存更改**。
3. 右键该 U 盘 → **建立新分区**（或“新建分区”）：分区类型 **主磁盘分区**，文件系统类型 **FAT32**，分区大小填 `16384` MB（16 GB）；如果 U 盘 ≤ 32 GB 可以直接用整盘大小。确定。
4. 点顶部 **保存更改**。
5. 右键新建的分区 → **格式化当前分区**（文件系统 FAT32）→ 确认。
6. 需要盘符时：右键该分区 → **指派新的驱动器号（盘符）** → 选 `K:` → 确定。
7. 关闭 DiskGenius。成功标志：“此电脑”出现 `K:` 盘且为 FAT32；若 Windows 弹窗提示“需要格式化”，不要点，回 DiskGenius 检查是否已格式化并指派盘符。

#### 方式 D：diskpart 命令（任意容量；全命令行，最需要小心核对磁盘号）

1. 插上 U 盘；按 `Win + X` → 选“终端(管理员)”或“Windows PowerShell(管理员)”。
2. 输入 `diskpart` 回车，进入 `DISKPART>` 提示符。
3. 输入 `list disk` 回车：看列表里每块盘的“磁盘 ###”“大小”“状态”。**根据大小认出 U 盘**（如 16 GB / 32 GB / 64 GB；内置 NVMe 是 476 GB 左右）。**绝对不要选到内置硬盘——选错会清空整个硬盘！**
4. 依次输入（把 `N` 换成 U 盘的磁盘号，例如 `select disk 2`）：
   ```cmd
   select disk N
   clean
   convert gpt
   create partition primary size=16384
   format quick fs=fat32 label=MACUSB
   assign letter=K
   exit
   ```
   - `size=16384` 是建 16 GB 分区；U 盘 ≤ 32 GB 时可以写 `create partition primary`（整盘一个分区）。
   - `assign letter=K`：若 `K` 已被占用，换一个没用过的字母（如 `L`），并相应替换后面步骤里的 `K:`。
5. 关闭管理员窗口。成功标志：“此电脑”里出现 `K:`（卷标 MACUSB，FAT32）。

#### 格式化成功的统一判据（四种方式做完都检查一下）

- “此电脑”里能看到 U 盘：卷标 `MACUSB`、盘符 `K:`；
- 右键 → 属性：文件系统 **FAT32**；“可用空间” ≥ 1.6 GB（下面要复制的总量约 1,521 MB，约 1.5 GB）；
- 打开 U 盘：是空的（只有 `System Volume Information` 之类的隐藏文件夹也正常）。

### 5.4 第二步：把 EFI、恢复镜像、软件复制进 U 盘

#### 5.4.1 手动复制（Windows 资源管理器，按顺序做）

准备工作：关掉所有正在浏览 `K:` 的资源管理器窗口；不要打开 U 盘里的任何文件。先确认三个源文件夹存在：

- `D:\Desktop\黑苹果\EFI\`：里面有 `BOOT` 和 `OC` 两个文件夹；
- `D:\Desktop\黑苹果\macOS-Tahoe-26.7.5-Recovery\`：里面有 `BaseSystem.dmg`（916 MB）和 `BaseSystem.chunklist`；
- `D:\Desktop\黑苹果\软件\`：里面有 `macOS` 和 `Windows` 两个文件夹。

**第 1 步：复制 EFI（路线一）。**
1. 打开 `D:\Desktop\黑苹果\`；
2. 右键 `EFI` 文件夹 → **复制**（或点中它按 `Ctrl+C`）；
3. 打开 `K:\`（U 盘根目录）→ 在空白处右键 → **粘贴**（`Ctrl+V`）；
4. 等 1–2 秒复制完成，应得到 `K:\EFI\`，点进去能直接看到 `BOOT` 和 `OC` 两个文件夹。
   - **检查是否多套了一层**：路径应是 `K:\EFI\OC\config.plist`，**不是** `K:\EFI\EFI\OC\config.plist`。如果多了一层，把 `K:\EFI` 删掉，重新按上面“复制 EFI 文件夹本身”再粘一次。
   - 不要手动改名里面的文件/文件夹（大小写也不要改）。

**第 2 步：复制恢复镜像。**
1. 在 `K:\` 根目录空白处右键 → **新建 → 文件夹**，输入名字 `com.apple.recovery.boot` 后回车（全部小写、中间是点、不要有空格；也可以直接复制下面这行）：
   ```
   com.apple.recovery.boot
   ```
2. 打开 `D:\Desktop\黑苹果\macOS-Tahoe-26.7.5-Recovery\`，**选中** `BaseSystem.dmg` 和 `BaseSystem.chunklist` 两个文件（点第一个、按住 `Ctrl` 点第二个）→ `Ctrl+C`；
3. 打开 `K:\com.apple.recovery.boot\` → 空白处右键 → 粘贴；
4. `BaseSystem.dmg` 有 916 MB，快的话 30–60 秒，慢的 U 盘 / USB 2.0 可能 2–6 分钟，**等它复制完、进度窗口自己关闭**；不要中途拔 U 盘、不要点“跳过”。
5. 检查：`K:\com.apple.recovery.boot\` 里**正好两个文件**：`BaseSystem.dmg`（右键属性：大小 960,530,321 字节）和 `BaseSystem.chunklist`（3,604 字节）。文件名大小写必须与源文件一致。

**第 3 步：复制软件文件夹（推荐；之后装驱动不用联网下载）。**
1. 回到 `D:\Desktop\黑苹果\`，右键 `软件` 文件夹 → 复制；
2. 到 `K:\` 根目录空白处 → 粘贴；
3. 等复制完成（约 600 MB），得到 `K:\软件\`，里面是 `macOS\`（含 `tools\`）和 `Windows\` 两个子文件夹。
   - 不复制也可以（阶段 2/4 的驱动包到时需另拷或联网重下）；**如果 U 盘空间不够或只想最少步骤，可以跳过这一步**，但后面的整份软件清单校验也就不用做了。

**第 4 步：核对最终结构（必须与下面一致）。**
在 `K:\` 根目录应只有这几项：
```
K:\
├─ EFI\                             ← 点进去：BOOT\、OC\
├─ com.apple.recovery.boot\         ← 点进去：BaseSystem.dmg、BaseSystem.chunklist
└─ 软件\                             ← 点进去：macOS\、Windows\
```
快速检查命令（在“终端”/“命令提示符”里执行，一行一条）：
```cmd
dir K:\
dir K:\EFI
dir K:\EFI\OC
dir K:\com.apple.recovery.boot
```
应分别看到：`EFI`、`com.apple.recovery.boot`、`软件`；`BOOT`、`OC`；`config.plist`、`Kexts`、`ACPI`、`Drivers`、`OpenCore.efi` 等；`BaseSystem.dmg`、`BaseSystem.chunklist`。

**第 5 步：安全弹出 U 盘**（复制完不要直接拔）：任务栏右下角 U 盘图标 → “弹出 MACUSB / 安全删除硬件” → 等提示“可以安全移除硬件”再拔。建议先按 §5.5 校验完再弹出。

#### 5.4.2 一键复制脚本（可选，怕手误/想省事推荐）

附带的 `make-macos-usb.ps1` 会替你完成 5.4.1 的全部复制步骤并**逐文件比对 SHA-256**（它**不会**格式化：U 盘须先按 §5.3 格好并插着）。

1. 确认 U 盘已格式化（§5.3）并插在电脑上，盘符为 `K:`。
2. 打开“终端(管理员)”或“Windows PowerShell”（普通权限也行），执行：
   ```powershell
   powershell -ExecutionPolicy Bypass -File "D:\Desktop\黑苹果\软件\Windows\make-macos-usb.ps1" -Drive K
   ```
   - 把 `-Drive K` 换成你的 U 盘盘符（只写字母即可，`K` 或 `K:` 都行；**不要写成内置硬盘的盘符**）。
   - 可选参数：`-SkipSoftware`（不复制 `软件\`，此时也不会检查/删除 U 盘上已有的 `软件` 文件夹）；`-Force`（U 盘上已有**本次要复制**的文件夹——`EFI`、`com.apple.recovery.boot`，以及未加 `-SkipSoftware` 时的 `软件`——就先删除旧文件夹再复制；不带它脚本会拒绝并提示，防止残留旧文件混进新盘）；`-SourceRoot "D:\Desktop\黑苹果"`（脚本被移走后指定源目录）。
3. 脚本会先做安全检查：`K:` 必须是**可移动磁盘**、**FAT32**、可用空间足够（脚本会自行计算并打印 `free space needed including margin: 1,567.3 MB`，即 128 个文件 1,535.3 MB + 32 MB 余量；U 盘实际可用空间 ≥ 1.6 GB 就稳）；`BaseSystem.dmg`、`BaseSystem.chunklist` 必须与已知哈希一致（不一致直接停止，不会往 U 盘写）；`EFI\OC\config.plist` 若与路线一交付版哈希不同会打印 `WARNING` 但继续。
4. 看到逐段输出 `[1/3] Copying EFI ...`、`[2/3] Copying recovery image ...`、`[3/3] Copying 软件 ...`，最后是：
   ```
   Summary: OK=128 MISMATCH=0 MISSING=0  (verified 128 files, 1535.3 MB)
   ALL CHECKS PASSED. The USB drive is ready: safely eject it, then boot from it (tutorial section 5.6).
   ```
   （文件数 = 98 个 EFI 文件 + 2 个恢复镜像文件 + 28 个软件文件 = 128，其中 28 个软件文件 = 26 个清单内文件 + `README-软件清单.md` + `SHA256SUMS.txt`；若加了 `-SkipSoftware` 则是 100 个 / 962.6 MB。和你实际看到的一致就对了。）
5. 若脚本报 `ERROR:`：按提示处理（盘符不存在 / 不是可移动盘 / 不是 FAT32 / 空间不够 / 已有文件夹 → 加 `-Force` 或重新格式化；哈希不符 → 源文件损坏，重新准备源文件）。**它只读电脑上的源文件、只写 U 盘，不会改内置硬盘。**
6. 安全弹出 U 盘（同 5.4.1 第 5 步）。

> 有的 USB 移动硬盘 / SSD 硬盘盒会被 Windows 识别为“固定磁盘（Fixed）”而不是“可移动磁盘（Removable）”，此时脚本出于安全会拒绝写入（`is not reported as a removable drive`）。这种情况请用 5.4.1 的手动复制。

### 5.5 第三步：校验 U 盘（必须做）

复制完（或把 `make-macos-usb.ps1` 跑完）后，至少核对下面几项。U 盘上复制出错的概率不高，但一旦坏了会在启动/安装时表现成莫名其妙的错误，提前几分钟排掉最省事。

**1) 关键文件哈希**（cmd 或 PowerShell 均可；`certutil` 输出带空格，比较时忽略空格和大小写）：
```powershell
certutil -hashfile "K:\EFI\OC\config.plist" SHA256
certutil -hashfile "K:\com.apple.recovery.boot\BaseSystem.dmg" SHA256
certutil -hashfile "K:\com.apple.recovery.boot\BaseSystem.chunklist" SHA256
```
对照：

| 文件 | 期望 SHA-256 |
|---|---|
| `K:\EFI\OC\config.plist` | `036752238a72fb3934bd37e1d89996dc3ce8627c10de295baed8c6798ac6d562` |
| `K:\com.apple.recovery.boot\BaseSystem.dmg` | `edddd0d5869caaa12e29e6996a04f11590280580976a119dbd42c24fa62fe18e` |
| `K:\com.apple.recovery.boot\BaseSystem.chunklist` | `06f7c498f856341f467ba1faedf2717fb2c172ae0aff4658a1467cbf46b711f9` |

（`BaseSystem.dmg` 916 MB，`certutil` 算一次大约几秒到二十秒，正常。若你手动改过 `config.plist` 的 boot-args，config 哈希会不同，那属于正常；没改过就必须一致。）

**2) 软件整份清单**（复制了 `K:\软件\` 时做；在电脑上运行，读的是 U 盘里的文件）：
```powershell
powershell -ExecutionPolicy Bypass -File "D:\Desktop\黑苹果\软件\Windows\verify-sha256.ps1" -Manifest "D:\Desktop\黑苹果\软件\SHA256SUMS.txt" -BaseDir "K:\软件"
```
期望最后一行：
```
Summary: OK=26 MISMATCH=0 MISSING=0
```
（26 个文件 = `macOS\` 16 个（含 `tools\` 2 个）+ `Windows\` 10 个；`README-软件清单.md` 与 `SHA256SUMS.txt` 本身不在清单内。）若 U 盘里没复制 `软件\`，可以改为校验电脑上的源文件夹：`-BaseDir "D:\Desktop\黑苹果\软件"`。

**3) 如果哈希不符怎么办：**
- 单个文件不符：删掉 U 盘上该文件，从电脑重新复制，再算一遍；
- 大量文件不符或读文件报错：U 盘可能有坏块或是扩容假盘，重新格式化（§5.3）再复制一遍；仍不行就**换一个 U 盘**。不要把哈希错误的盘拿去启动。

### 5.6 第四步：安全弹出，并用 U 盘做一次启动测试（先不进安装）

1. 安全弹出 U 盘（见 5.4.1 第 5 步），拔下。
2. 按 §4.2 确认 BIOS：Secure Boot 关、CSM 关、Fast Boot 关（Above 4G 开启）。
3. 把 U 盘插到机身 USB 口（不要插扩展坞；优先尝试机身 USB-A 口，兼容性最好）→ 开机 → 立刻反复按 **F12**（小米/红米一般 F12，部分机型 Fn+F12；以开机画面提示为准）调出一次性启动菜单。
4. 在菜单里选 **`UEFI: <你的U盘名>`**（例如 `UEFI: USB Flash Disk 1100`；不要选前面没有 UEFI 的 Legacy/CSM 项）。
5. 屏幕变黑后出现 **OpenCore 引导菜单**（本 EFI 用内置的纯文字菜单 `PickerMode=Builtin`，没有图标/主题，屏幕上按行列出启动项名称）：
   - 菜单一出现**立刻按一下 空格键**（要在 5 秒倒计时内）：本 EFI 的 `HideAuxiliary=True` 默认隐藏 Recovery，按空格进入扩展模式后才会显示它；
   - 应能看到 **`Recovery`** 或 **`macOS Base System`**（由 U 盘上的 `com.apple.recovery.boot` 生成；名字可能是 `Recovery` / `macOS Base System` / `Install macOS Base System` 之一）；
   - 用方向键选中 `Recovery` / `macOS Base System` → 回车；
   - 如果 5 秒内没按空格，菜单会按 `Timeout=5` 自动引导默认项（很可能是内置盘的 `Windows Boot Manager`）而进了 Windows：**不用重做 U 盘**，重新开机按 F12 → 再选 `UEFI: <U盘>`，这次动作快一点即可；
   - **不要顺手选 `Reset NVRAM`**：会清掉固件启动顺序（之后 Windows 可用 F12 进，但没必要折腾）。
6. 接下来是 `-v` 详细模式：满屏白字滚动（WhateverXe、Intel、VirtualSMC 等日志都正常），首次读 916 MB 恢复镜像可能较慢（慢 U 盘 1–3 分钟）；看到**苹果 logo + 进度条**并最终进入 **macOS 恢复环境**（“macOS 恢复”窗口，有 磁盘工具、安装 macOS、Safari 等选项），即说明 U 盘制作完全成功。
   - 如果这一步失败（F12 没有 U 盘项、黑屏、`OCB: LoadImage failed`、卡住等），先看 §11.1；常见原因都在那里列了（换 USB 口、重新复制 EFI/镜像、换 U 盘）。
7. 看到恢复界面后：可以点屏幕左上角的苹果菜单 → 关机/重新启动，按 F12 选 Windows Boot Manager（或拔掉 U 盘再开机）回到 Windows；也可以直接接着做 5.7 安装系统。

### 5.7 第五步：在恢复环境里安装 macOS Tahoe 26.7.5

> 如果刚才关机回了 Windows，就再从 Windows 关机、插 U 盘、按 F12 选 `UEFI: <U盘>` 进 OpenCore → 菜单出现后**立刻按一次空格显示隐藏的辅助条目** → 选中 `Recovery` **按回车**进入恢复环境；效果一样（注意：按空格只是让隐藏的 Recovery 显示出来，**按回车才会启动它**）。安装期间插着电源，禁止睡眠。

1. **联网**：进入 Recovery 后，看屏幕右上角（靠近时钟）的 **Wi-Fi 图标** → 点它 → 选你家 Wi-Fi 并输密码。恢复镜像安装需要联网向 Apple 下载系统组件，流量可能数 GB 到十余 GB。连不上 Wi-Fi：可试 iPhone USB 网络共享（USB 线连电脑，在手机上“信任”），或换一个网络/时段；EFI 里带了 Intel AX201 驱动，多数情况下 Wi-Fi 可用。
2. **打开“磁盘工具”（Disk Utility）**（在恢复主窗口里；如果先看到语言/“继续”，进去后就能找到）：
   - 菜单栏点 **显示 → 显示所有设备（Show All Devices）**，这样能看到物理盘和分区。
   - **情况 ①：装到外置 USB SSD/硬盘盒（推荐，零风险）**：左侧选中**整块外置盘**（不是它下面某个卷）→ 点工具栏 **抹掉** → 名称：`macOS`（随意）、格式：**APFS**、方案：**GUID 分区图** → 抹掉。
   - **情况 ②：装到内置硬盘（你已在 §4.1 第 4 步从 D: 压缩出 ≥ 100 GB 并在 Windows 里新建了简单卷）**：在左侧找到你在 Windows 里分出来的那个分区（**看容量**，例如 100 GB；卷标可能是“新加卷”）→ 选中它 → **抹掉** → 格式 **APFS** → 抹掉。**绝对不要选错**：内置盘上名字带 `Windows`、`Microsoft`、`EFI`、`ESP`、`Recovery`/`恢复`、`MSR` 的分区都不要碰；如果不确定哪个是目标分区，**先退出磁盘工具**回 Windows 重新确认分区大小/卷标，再回来。
   - 抹掉完成后，点菜单栏 **磁盘工具 → 退出磁盘工具**。
3. 回到恢复主界面 → 点 **重新安装 macOS Tahoe**（Reinstall macOS Tahoe；个别恢复界面把该项简写为 Install macOS）→ 继续 → 同意许可协议 → 选择你刚抹掉的宗卷（如 `macOS` 或“新加卷”）→ 点 **安装**。
4. 安装过程约 20–60 分钟（看网络和磁盘速度），**中途会自动重启 2–3 次**。本 EFI 的 `LauncherOption=Disabled`，不会自动注册启动项，所以**每次重启都要按 F12 → 选 `UEFI: <U盘>` → 若菜单里没看到下一项就按一次空格显示隐藏辅助条目 → 用方向键选中对应系统项并按回车**（不按 F12 的话，电脑通常会直接进内置盘的 `Windows Boot Manager`）：
   - 第一次重启后菜单里会出现 **`macOS Installer`**（或继续安装的条目）：选它继续；
   - 全部装完会出现 **`macOS Tahoe`**（或你起的卷名）：选它进入系统；
   - 如果菜单没看到 `macOS Installer`，按 **一次空格** 显示隐藏的辅助条目，然后选中 `macOS Installer` 按回车；
   - 安装报“需要联网/无法验证”：见 §11.2。
5. **首次进入系统（设置助理）**：
   - 语言选“简体中文”，地区“中国”，输入法、辅助功能等按需；
   - **Apple ID 可以先跳过**（进入系统后再登）；**不要开启 FileVault（文件保险库）**（会加密分区，给实验性驱动和后续操作添麻烦）；位置服务/Siri/分析数据等都可以跳过；
   - 创建本地用户（记住密码）；
   - 进入桌面后注意：此时**核显还没有图形加速**（WhateverXe Graphics 包还没装），界面偏慢、动画卡顿、分辨率/颜色可能异常，**属预期现象**，按 §6 装完包并重启就正常了；
   - 此时还没装任何额外工具，先确认基本可用：触摸板/键盘、Wi-Fi、电源。可先用路线一指南 §5.4 的自检清单过一遍；
   - **U 盘保持插着**（之后 §6、§8 要在 macOS 里从 U 盘的 `软件/macOS` 复制驱动包；§7 要在 Windows 里切换 U 盘上的 EFI 文件夹）。

### 5.8 制作 U 盘阶段的常见问题速查

| 现象 | 原因与处理 |
|---|---|
| “此电脑”里看不到 U 盘 / 没有盘符 | 换一个 USB 口；在“磁盘管理”里看 U 盘是否“未分配/无盘符”（若有，右键 → 更改驱动器号和路径 → 添加盘符）；换线/换 U 盘 |
| 资源管理器格式化时文件系统下拉没有 FAT32 | U 盘 > 32 GB。改用 §5.3 方式 B（Rufus）/ C（DiskGenius）/ D（diskpart 建 16 GB 分区） |
| 格式化失败 / Windows 提示“无法完成格式化” | U 盘有写保护（检查卡套开关）；盘有坏区；换方式 C/D 再试，仍失败就换 U 盘 |
| Rufus 窗口里设备列表是 476/512 GB 的盘 | 选错了！立即关掉 Rufus，重新插 U 盘并核对盘符/容量 |
| 粘贴 `EFI` 后是 `K:\EFI\EFI\OC\...` 多套一层 | 把 `K:\EFI` 删掉，重新复制 `D:\Desktop\黑苹果\EFI` 文件夹**本身**到 `K:\` 根目录 |
| 粘贴到 `K:\EFI` 里得到 `K:\EFI\EFI` 或 `K:\EFI\OC\EFI` | 同上，删掉重来；`K:\EFI` 里应直接是 `BOOT` 和 `OC` |
| 目录名写成 `com.apple.recovery.boot` 以外的（少了点、多了空格、`Recovery`） | 精确改为 `com.apple.recovery.boot`（全小写）；OpenCore 只认这个名字 |
| `BaseSystem.dmg` 复制中途进度卡住/失败 | U 盘太慢或有坏块；等 5 分钟，不行取消重拷；还不行换 U 盘；确认 U 盘可用空间 ≥ 1.6 GB |
| 校验哈希不符 | 见 §5.5 第 3 条（重拷 → 重格 → 换 U 盘）；不要把不符的盘拿去启动 |
| `make-macos-usb.ps1` 提示 `is not reported as a removable drive` | 你的 U 盘/USB 硬盘被识别为固定磁盘，脚本安全起见不写；改用 5.4.1 手动复制 |
| `make-macos-usb.ps1` 提示 `target folders already exist` | U 盘上已有旧文件夹。重新格式化 U 盘，或加 `-Force`（会先删除 U 盘上本次要复制的旧文件夹再复制；`-SkipSoftware` 时不碰 `软件`） |
| 提示“无法加载文件 … 因为在此系统上禁止运行脚本” | 命令里带 `-ExecutionPolicy Bypass` 即可（只对这一次生效），或先运行 `Set-ExecutionPolicy -Scope Process Bypass` |
| 安全弹出时提示“设备正在使用中” | 关掉所有打开 `K:` 的资源管理器/终端窗口；等后台复制完全结束；再弹出；不行可注销/关机后拔 |
| F12 菜单没有 U 盘项 / 进了 OpenCore 找不到 Recovery / 选 Recovery 报错 | 见 §11.1 |

### 5.9 方法二：用 1401-Windows 图形化一键制作 macOS 安装盘（备选，独立路线）

**定位：** 如果你更想要一个“点点鼠标就做好 macOS 安装盘”的图形化工具，或者按 §5.3–5.7 的手工路线反复失败，可以用 NullMoth 项目提供的 1401 Windows 版。它已下载在 `软件\Windows\1401-Windows-3.4.1.zip`（216,637,407 字节，SHA-256 `b7d029afd41fb7f82e1b1310b664053f8a77145c6bdc636b27018f4adc4f7045`）。

**它做什么：** 检测本机硬件 → 基于 OpCore-Simplify **自己生成一套 OpenCore 配置** → 联网下载恢复镜像 → 把**它自己的** OpenCore + 安装盘写到 U 盘。也就是说，它是一个独立完整的“macOS 安装盘制作软件”。

**重要区别（务必看懂再用）：**
- 它**不是**本教程手工配置的 `EFI\` 或 `EFI-NullMoth\`：不会有 WhateverXe 0.9.0 + AMFIAnchor + 官方 AMFIPass 1.4.1 这套组合，也不会用本教程手工调好的 `config.plist`。1401 会用 OpCore-Simplify 为这台机器**自己生成**一套配置——按它内置规则为 Iris Xe（9A49）选 WhateverXe 0.8.7 + 改版 AMFIPass Mod，为 MX450 追加 NullMoth boot-args（`nvfb=1 nvaccel=1 nvfbheads=4 -nvkmsnosmooth amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0`）、自定义 CSR（`0x0A43`）、它自己生成的 SMBIOS；3.4.1 已支持 macOS 15/26，在 Tahoe 下还会加 `-ibtcompatbeta`、`revpatch=sbvmm` 并在安装器阶段把 `ResizeAppleGpuBars` 临时设为 0。用它的 U 盘装完 macOS 后，要装 MX450 驱动得走 1401 自己的流程（U 盘上的 `NullMoth\` 文件夹 + `1401-Mac` app），**不能**直接套用本教程 §6 起的步骤（尤其别用它的 Xe 开关把 WhateverXe 0.9.0 覆盖成 0.8.7，也不要和手工 EFI 混用）。2026-12-25 只读评估补充：1401 3.4.1 的 Windows 引擎为 9A49 无条件钉死 WhateverXe 0.8.7 + AMFIPass-v1.4.1-Mod，没有 AMFIAnchor、不取 SimpleHDA（无许可）；`nvfb=1` 时 BIOS 指引要求 Above 4G Decoding + Resizable BAR On；`Check this PC` 只读且扫描不上传，但只记录**当前活动显示路径**，不判断物理 MUX 或未插端口的走线；`Create the macOS stick` 只写入选中的 USB 盘并会清空它。它不是本套件 EFI 的升级，详见 `未适配项-尝试记录.md` §2.13。
- 因此它是**方法一（§5.3–5.7 手工路线）的替代品，不是前置步骤**；不要把它生成的文件复制/覆盖到 `D:\Desktop\黑苹果\EFI`、`EFI-NullMoth` 上，反之亦然。

**操作步骤（按 1401 官方 README）：**
1. 把 `软件\Windows\1401-Windows-3.4.1.zip` 解压到一个**英文路径**的文件夹（例如 `D:\1401\`），确保解压后有一个完整的 `1401\` 文件夹（里面有 `1401.exe`、`engine\`、`NullMoth\` 等；不要把 `1401.exe` 单独拖出来）。
2. 插上 ≥ 4 GB 的 U 盘（**里面数据会被清空**，先备份），并确保电脑**联网**（它要下载恢复镜像）。
3. 右键 `1401\1401.exe` → **以管理员身份运行**（如果 SmartScreen 拦截：核对文件来源后点“更多信息 → 仍要运行”）。它会读取硬件并写 U 盘，所以需要管理员权限。
4. 按软件界面上的顺序操作：
   - **Check this PC**（检测这台电脑的硬件）；注：它是只读本地扫描（WMI + 固定 SHA-256 的 `acpidump.exe`，写 `Report.json`/`ACPI/*.aml`/`scan-evidence.json` 到 `%LOCALAPPDATA%\NullMoth\1401`，不联网上传）；它只记录**当前活动**的显示路径由哪个 GPU 驱动，不推断 MUX 或未插端口走线——要查 HDMI 归属，先插上 HDMI 显示器让它成为活动输出，再看报告。
   - **Build the Mac setup**（生成它自己的 OpenCore 配置，并列出它做的每条规则/改动）；
   - **Your BIOS steps**（显示它建议的 BIOS 设置：照着设，通常也是 Secure Boot 关、CSM 关、Above 4G 开等）；
   - **Create the macOS stick**（选择目标 U 盘 → 开始制作；它自动分区、写入 OpenCore、下载并写入恢复镜像；需 ≥ 4 GB U 盘和网络，等它完成）。
5. 完成后重启 → 按它提示的键（一般 F12）从 U 盘启动 → 在**它的 OpenCore 菜单**里选安装器条目（第一次启动选 `Install macOS` 或结尾带 `(dmg)` 的条目；之后每次重启选 **`macOS Installer`**）→ 进入恢复/安装界面 → 磁盘工具只抹掉你准备给 macOS 的那个分区/磁盘（APFS）→ 选 `Reinstall macOS`，其余系统组件联网从 Apple 下载。安装流程与 §5.7 相同（每次重启同样要按 F12 重新从 U 盘启动）。
6. 如果它构建失败或装完进不去：1401 会显示原因并把日志发到 nullmothsystems.com（发送前会告知你，点 Cancel 则只保存在本机；此上传细节来自 1401 文档，1401.exe 包装未在本轮源码核验）；也可以重启进 Windows 再打开 1401 点 **Scan for logs and send them**，收集并发送 U 盘上的 OpenCore/macOS 启动日志，求助时提供它显示的 report ID。
7. 用它装好 macOS 后要装 NVIDIA 驱动：按它 README——保持 U 盘插着（它 U 盘上的 OpenCore 是启动 macOS 用的），打开 U 盘上的 `NullMoth` 文件夹运行 `1401.app`（或单独用 `软件\macOS\1401-Mac-3.4.1.dmg`），它会装驱动并更新 U 盘上的 OpenCore 设置。如果 1401 里出现“开启 Intel Xe 图形”之类的开关，不要用它去改本教程的手工 EFI（原因见 §2.2）；走 1401 独立路线时按其默认流程即可，不要和手工 EFI 混用。另：1401 自己的 U 盘路线同样是 WhateverXe + Graphics + NullMoth 装在同一系统，Windows 引擎的提示也说 WhateverXe 未与 NullMoth 同机测试过；它的 `install.sh` 和手工路线用的是同一个安装器，共载表现一致，不是绕开共载问题的办法。

---

## 6. 阶段 2：安装 WhateverXe Graphics 0.4.6（核显加速）

1. 安装包已经在 U 盘 `K:\软件\macOS\WhateverXe-Graphics-0.4.6.pkg`（电脑上原位置 `D:\Desktop\黑苹果\软件\macOS\WhateverXe-Graphics-0.4.6.pkg`，约 95 MB）。在 macOS 里打开终端，把 U 盘上的软件文件夹复制到“下载”并校验：
   ```bash
   # 卷标按你 U 盘实际的名字（§5.3 示例为 MACUSB）；不确定就先 ls /Volumes 看
   mkdir -p ~/Downloads/macOS
   cp -R "/Volumes/MACUSB/软件/macOS/." ~/Downloads/macOS/
   cd ~/Downloads/macOS
   shasum -a 256 WhateverXe-Graphics-0.4.6.pkg
   ```
   应得到 `70d5045937c3d34dabf6c5b7faf001bec904f6c64b6c1d4d0d350bea62200933`。
   （如果不用 U 盘：也可用 Safari 从 `https://github.com/b00t0x/WhateverXe-Graphics/releases`（v0.4.6）重新下载，大小 95,417,440 字节，哈希必须一致。）
2. 安装（pkg 未签名/未公证，双击若被系统拦截：系统设置 → 隐私与安全性 → 仍要打开；或者直接终端）：
   ```bash
   sudo installer -pkg ~/Downloads/macOS/WhateverXe-Graphics-0.4.6.pkg -target /
   ```
   安装器会把修改后的 Intel 图形驱动负载装到 `/Library` 并重建 AuxKC（不改系统快照）。**若终端显示失败，先看 `/var/log/install.log` 解决后再重启。**
3. 重启（Apple 菜单 → 重新启动；或者 `sudo shutdown -r now`）。
4. 验证核显（重启后打开终端）：
   ```bash
   ioreg -r -c AMFIAnchor -l | grep -E "InstallStatus|LoadedAnchors"
   ```
   期望看到 `InstallStatus` = 1（或类似 `"InstallStatus" = 1`），`LoadedAnchors` 里有内容。
   ```bash
   system_profiler SPDisplaysDataType
   ```
   期望输出里出现 `Chipset Model: Intel Iris Xe Graphics`（或类似名称），并有 `Metal: Supported` 等字段。
   也可以看 系统设置 → 通用 → 关于本机 → 更多信息 → 系统报告 → 图形/显示器。
5. 顺手确认显示、亮度（Fn 亮度键）、声音、触控板、蓝牙、Wi-Fi 正常（详见路线一指南 §5.4–§5.6，可用 `软件\macOS\tools\oc-postinstall-diag.sh` 一次收集诊断信息）。这一阶段没问题再继续。

> 此时系统信息里的 `csr-active-config` 仍是路线一的 0x803。**不要**在这一阶段按路线一指南 §5.2 把 EFI 写进内置 ESP——实验期间 EFI 保持在 U 盘上（U 盘 EFI 文件可随时在 Windows 里改名切换）。如果一定要把 EFI 放回内置盘，等本实验彻底结束、稳定后再按原指南操作。

---

## 7. 阶段 3：切换到 `EFI-NullMoth` 并确认能进桌面

### 7.1 在 Windows 里切换 U 盘上的 EFI 文件夹（推荐）

1. 关机（或重启进 Windows），插上 U 盘，打开 `K:`（如果 Windows 盘符变了，看“此电脑”确认）。
2. 把 `K:\EFI` 重命名为 `K:\EFI-route1`（**这是回退的关键，改名后不要删**）。
3. 把电脑上的 `D:\Desktop\黑苹果\EFI-NullMoth` 整个文件夹复制到 `K:\`，然后把文件夹名从 `EFI-NullMoth` 改为 `EFI`。
   最终 U 盘根目录：
   ```
   K:\
   ├─ EFI\                ← 本次实验（来自 EFI-NullMoth）
   ├─ EFI-route1\         ← 原路线一备份（回退用）
   └─ com.apple.recovery.boot\   ← 保留，不影响，以后重装也用得上
   ```
4. 核对：
   ```powershell
   certutil -hashfile "K:\EFI\OC\config.plist" SHA256
   ```
   应为 `fb6f977d…b548c137`；`K:\EFI\OC\Kexts` 里应能看到 `AMFIPass.kext`、`ForbiddenItlwm.kext`（0.8.0-alpha.2）、`BTLEAdvFixup.kext`（0.9.15）。本 EFI **不含** `SimpleHDA.kext`、`IntelSSTDMIC.kext`（音频走 NMXAudio）；`IntelBTPatcher.kext` 文件仍在 `Kexts` 目录里，但在 `config.plist` 中已禁用（Enabled=False，见路线一指南 §5.7）。
   （可选）：用 OpenCore 校验器检查一下复制后的 config：
   ```powershell
   "D:\Desktop\黑苹果\软件\Windows\ocvalidate.exe" "K:\EFI\OC\config.plist"
   ```
   期望输出 `No issues found.`
5. 安全弹出 U 盘。

> 如果此刻你已经在 macOS 里：也可以直接在 macOS 里操作 U 盘（`diskutil list` 找 U 盘分区，比如 `/Volumes/MACUSB`），用“访达”把 `EFI` 改名 `EFI-route1`、把从电脑传过来的 `EFI-NullMoth` 拷进去改名 `EFI`。效果一样；Windows 下操作更直观。
>
> 补充：如果之后按路线一指南 §5.3 重新生成过 SMBIOS，请让 `EFI-NullMoth\OC\config.plist` 的 `PlatformInfo` 与 `EFI-route1` 保持同一组 Serial/MLB/UUID，避免两套 EFI 三码不一致；没改过就不用管（两套 EFI 默认三码相同）。

### 7.2 用新 EFI 启动并确认

1. 插 U 盘 → F12 → `UEFI: <U盘>` → OpenCore 菜单 → 选 `macOS Tahoe` 回车。
2. 详细模式（`-v`）会看到和之前类似的内核输出（末尾多了 `nvfb=1 nvaccel=1 …` 等参数带来的日志，但此时**还没装 NullMoth**，所以不会有 NVRM 相关日志；属正常）。
3. 进入登录界面 → 输入密码 → 桌面。
   - 内屏应正常（WhateverXe 核显加速仍在），亮度、触控板正常。
   - 这一步成功 = 新 EFI 的 AMFI/AMFIPass/WhateverXe 组合在本机可启动，可以继续装驱动。
4. 打开终端确认关键组件：
   ```bash
   kmutil showloaded --list-only | grep -E 'AMFIAnchor|AMFIPass|WhateverXe'
   ```
   期望至少看到三行：
   - `org.b00t0x.AMFIAnchor`（0.1.2）
   - `org.b00t0x.WhateverXe`（0.9.0）
   - `com.dhinakg.AMFIPass`（1.4.1）
   （可能还会看到 AMFIAnchorInjector 等；`Lilu` 也在。）
   ```bash
   nvram boot-args
   ```
   应显示包含 `nvfb=1 nvaccel=1 nvfbheads=4 -nvkmsnosmooth amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0 nvrmsettle=10000 -amfipassbeta -ibtcompatbeta revpatch=sbvmm,cpuname -btleadv`。
   ```bash
   csrutil status
   ```
   可能显示 “Custom Configuration” 且列出若干 disabled 项（这是 0x0A43 的体现），不是 full enabled 就对了。
5. **如果进不了桌面**（黑屏/panic/卡住）：先按 §12.1 换回 `EFI-route1` 恢复；故障排查见 §11.3。在装驱动前失败，排查面较小（只涉及 AMFIPass 与 AMFI 参数）。

---

## 8. 阶段 4：安装 NullMoth 驱动 3.4.1

### 8.1 准备驱动包（已下载，不需要联网）

驱动包已经提前下载并校验，放在 U 盘 `K:\软件\macOS\`（电脑原位置 `D:\Desktop\黑苹果\软件\macOS\`）。如果 §6 已经执行过 `cp -R "/Volumes/MACUSB/软件/macOS/." ~/Downloads/macOS/`，它们现在就在 `~/Downloads/macOS/` 里：

- **方案 A（命令行手动安装）**：`nullmoth-nvidia-3.4.1.tar.gz`（189,804,043 字节，SHA-256 `10919508bb2e3927e638f90b7b9e95af4aff96107fbd0821dea4c68866d55e2e`）与官方校验清单 `nullmoth-nvidia-3.4.1.SHA256SUMS.txt`。
- **方案 B（图形化 1401 app）**：`1401-Mac-3.4.1.dmg`（3,315,857 字节，SHA-256 `ab58ea9331c6aad342dfcce639b33cab374677f7767b297e5f4cf50713c76dbe`）；同版本另有 `1401-Mac-3.4.1.zip`。

在 macOS 终端确认文件已在“下载”文件夹并核对哈希（如果 §6 没复制过就先复制）：

```bash
# 若 §6 没复制过：插入 U 盘后执行下面两行（已复制过可跳过）
mkdir -p ~/Downloads/macOS
cp -R "/Volumes/MACUSB/软件/macOS/." ~/Downloads/macOS/
cd ~/Downloads/macOS
shasum -a 256 nullmoth-nvidia-3.4.1.tar.gz 1401-Mac-3.4.1.dmg
```
- `nullmoth-nvidia-3.4.1.tar.gz` 应为 `10919508…5e2e`；
- `1401-Mac-3.4.1.dmg` 应为 `ab58ea93…6dbe`。

> 万一文件丢失需要重下：`https://github.com/nullmoth/nvidia-macos-driver/releases/tag/v3.4.1`。本教程流程**不需要**联网下载驱动。

### 8.2 方案 A：手动 `install.sh`（本 EFI 最直接对应）

> 前提：你已通过 §7 用 `EFI-NullMoth` 进入桌面（`kmutil` 里能看到 AMFIPass、AMFIAnchor、WhateverXe）。

1. 打开“终端”（Terminal）。
2. 解压并进入 `pkgroot`：
   ```bash
   cd ~/Downloads/macOS
   tar -xzf nullmoth-nvidia-3.4.1.tar.gz
   cd pkgroot
   ```
   （如果解压出来的目录叫别的名字，就用 `ls` 看一下，找含 `install.sh` 和 `SHA256SUMS` 的目录。）
3. 校验包内全部文件：
   ```bash
   shasum -a 256 -c SHA256SUMS
   ```
   每一行都应显示 `OK`。**只要有一行不是 OK，就删掉重新下载，不要继续安装。**
4. 安装：
   ```bash
   sudo ./install.sh
   ```
   > **先备份、再看预检（2026-12-26 源码级复核更新；很重要）**
   > NullMoth 3.4.1 的 `install.sh` 在重建 AuxKC 时会把 `/Library/Extensions` 里的第三方 kext 放进集合（测试集合：`--repository` 指向包含 `$EXT/*.kext` 的临时目录，第 427–438 行；实装：`--repository "$EXT" -B $KB -S $KS`，第 644 行，**均不带 `-L`**）。本机 WhateverXe-Graphics 0.4.6 把 `AppleIntelTGLCompat`、`AppleIntelTGLGraphics`、`AppleIntelTGLGraphicsFramebuffer` 3 个 kext 装在 `/Library/Extensions`。**2026-12-26 修正**：此前认为 `#649` 证明了这两套 kext 不能放进同一 AuxKC，核查原始命令后确认 `#649` 报错的那条 `kmutil` 带了 **`-L`（排除 SystemKC）且缺 `-S`**，`AppleCentauriManager` → `AppleEmbeddedPCIE` 依赖正是因为找不到 SystemKC 里的 `AppleEmbeddedPCIE` 而失败；官方 `install.sh` 与 WhateverXe-Graphics 官方 `tools/auxkc.sh` 都带 `-B -S` 且不带 `-L`，**有机会直接共载成功**（26.7.5 实测前不作保证）。**在装之前仍然必须先备份** `EFI-NullMoth\OC`（至少 `config.plist` 与 `Kexts`）和 `/Library/KernelCollections/AuxiliaryKernelExtensions.kc`（可换另一 EFI 启动时复制；至少保留 `WhateverXe-Graphics-0.4.6.pkg` + `WhateverXe-Graphics-uninstall.sh`，必要时重建核显驱动）。
   > **`CHECK=1` 的作用与局限**：它只核对测试集合里有没有 4 个 `com.nullmoth.*` ID（438–441 行），**不检查旧 AuxKC 里的 kext 是否丢失** → 可能 `CHECK PASS` 而实装阶段触发 `kexts_lost` 检查。它的价值是提前验证当前机器的 `kmutil` / KDK 环境能否建出包含 NullMoth kext 的集合（若报 `Missing Developer Kit` 类错误，可给 `kmutil` 加 `--kdk /Library/Developer/KDKs/KDK_<当前系统build>.kdk` 重试）。实装阶段才用 `kexts_lost`（649 行）检查：若 `com.apple.*` kext（如这 3 个 `AppleIntelTGL*`）丢失，会自动用 `-p` 列出 `$EXT` 全部 kext 重试一次（652–660 行）；若仍丢失或报依赖错误 → `die` “nothing was published” → `rollback_install` 还原旧 AuxKC（58–102、137–144 行）。直接跑官方 tar.gz 的 `install.sh` 不会改你的 EFI；**只有用 1401 setup/app 代装时**，它在实装前写入 EFI 的 `NMTrust.kext`、`Tools/NullMothSafe.efi` 等才不在回滚范围内。
   > ```bash
   > sudo env CHECK=1 ./install.sh
   > ```
   > - 若报 `test kernel collection build failed` 且日志/提示里出现 `AppleIntelTGL*` 或 `AppleCentauriManager` → **到此为止，先不要硬装**：不要点 1401 的“开启 Intel Xe 图形”或“关闭”（见 §2.2；在本机现有 EFI 上第 1 次“开启”把 EFI 里的 0.9.0 换成 0.8.7，第 2 次只装 Graphics 0.4.6；“关闭”直接跑作者卸载脚本重建 AuxKC、不恢复 0.9.0），**不要照 #649 的 `-x` 只列 4 个 NVRM kext 硬跑**（那会把 WhateverXe 的 3 个 kext 挤出 AuxKC，核显加速随之失效），也不要自己加 `-L`（`-L` 会排掉 SystemKC，正是 `#649` 报错的诱因）。可参考 `MX450-NullMoth-魔改可行性研究.md` §4.1 第 5 条 用官方 `auxkc.sh` 参数（带 `-B -S`、不带 `-L`、显式 `-p` 列出 `$EXT` 下每一个 kext）先输出到临时文件用 `kmutil inspect` 检查，确认两栈齐全后再决定；把报错发给 NullMoth。
   > - 若看到 `CHECK PASS (nothing changed)`：说明测试集合建成了，可在备份齐全（含 AuxKC 备份和 U 盘备用 EFI）的前提下继续跑 `sudo ./install.sh` 实装测试（若用 1401 代装，失败后记得用备份检查/还原 `EFI-NullMoth\OC` 的 `NMTrust.kext`、`Tools/NullMothSafe.efi` 与相关条目）。若实装成功但重启后 N 卡没有作为第二块 Metal 设备出现、或卡在 `getDisplays: none` / 开机白等约 97 秒，按 `MX450-NullMoth-魔改可行性研究.md` §3.4 与 §4.3 重编带补丁的 `NVRMFB.kext`。
   - 提示输入密码（终端输入时屏幕不显示字符，正常）。
   - 脚本会校验、复制文件到 `/Library/Extensions`（NVRM、NVAccel、NVRMFB、NVRMAGDC 等）、`/Library/GPUBundles`（NVMTLDriver.bundle、nvmtl/）、`/Library/NullMoth`（固件等），然后重建 Auxiliary Kernel Collection。会花几分钟，等它显示完成。
   - **Tahoe 音频**：在 macOS 26+ 上脚本还会安装 `NMXAudio.kext` 到 `/Library/Extensions`（Tahoe 无 AppleHDA，NMXAudio 是 FreeBSD HD Audio 移植；没有 N 卡也可用 `sudo ./install.sh --audio-only` 单独安装音频）。所以装完后 `/Library/Extensions` 里会多出 NMXAudio，属于正常。本实验 `EFI-NullMoth` 不含 SimpleHDA，可与 NMXAudio 共存；若之后切回路线一 EFI（内含 SimpleHDA 1.0.3），两者二选一（路线一指南 §5.7）。
   - 它**不会**改 OpenCore 配置（我们的 EFI 已做好全部设置）。
5. 重启：
   ```bash
   sudo shutdown -r now
   ```
6. **第一次带驱动启动**：
   - 启动时 `-v` 文本可能与以往不同，**可能在 `PCI configuration end` 附近停最多约 1 分钟**（README 说明：首次启动驱动要初始化 GPU/GSP）。**不要按电源键，耐心等。**
   - 之后进入登录界面（可能稍慢），登录进桌面。
7. **允许内核扩展**：macOS 首次加载第三方 kext 时会阻止并提示。
   - 打开 系统设置（System Settings）→ 隐私与安全性（Privacy & Security）→ 拉到底部“安全性（Security）”区域。
   - 应看到类似 “System software from developer ‘…’ was blocked from loading” 的提示 → 点击 **Allow（允许）**，输入密码。
   - 然后**再重启一次**。
   - 如果没看到提示，先看 §9 验证；若 kext 没加载，重启后再进 系统设置 看是否有提示，或检查 `/Library/Extensions` 和 `sudo kmutil showloaded`。

### 8.3 方案 B：用 1401 Mac app（图形化）

1. 双击打开 `~/Downloads/macOS/1401-Mac-3.4.1.dmg`，运行里面的 **1401**（若被“未验证开发者”拦截：系统设置 → 隐私与安全性 → 仍要打开）。
2. app 会查找启动本机的 OpenCore 分区（**保持 U 盘插着**；app 改的是 U 盘上的 EFI 配置，它不会去改内置盘）。
3. 按 app 的向导操作：它会预览要做的更改（本 EFI 已满足大部分要求，包括 Tahoe 下的 `-amfipassbeta`、`-ibtcompatbeta`（已随 IntelBTPatcher 禁用而无效，保留无害）、`revpatch=sbvmm,cpuname`、`-btleadv`；本次复核确认：正常 Install 还会在 macOS 26 加 `NMTrust.kext` 并设 `HideAuxiliary=false`、加两个 `Misc.Tools` 的 `NullMothSafe.efi` 入口与 `Tools/NullMothSafe.efi`，**不会**动现有的 WhateverXe 0.9.0/AMFIAnchor/官方 AMFIPass，也不会动 DeviceProperties；需要重新构建启动菜单时会提示重启）、然后安装驱动、重启。预览只跑运行检查 + `CHECK=1`，不写 EFI/NVRAM；但如 §8.2 所述 `CHECK=1` 很可能静默 PASS，**预览通过不等于实装安全**。若 app 在安装阶段报 kernel collection 构建失败 / `AppleCentauriManager` → `AppleEmbeddedPCIE`，处理同 §8.2：**先停，不要硬装**（不要点“开启 Intel Xe 图形”，不要点“关闭”，不要手工全量重建）；实装失败后检查并用备份还原 EFI。
4. 首次重启同样在 `PCI configuration end` 可能等约 1 分钟；进桌面后按上面第 7 步允许扩展，再重启。
5. **重要**：不要点 1401 里的“开启 Intel Xe 图形”，也不要点“关闭”（见 §2.2：3.4.1 钉死 WhateverXe 0.8.7 + Graphics 0.4.6 + AMFIPass Mod；在本套件现有 EFI 上第 1 次点“开启”会把 EFI 里的 0.9.0 换成 0.8.7，第 2 次点只装 Graphics 0.4.6；点“关闭”会直接跑作者卸载脚本重建 AuxKC，不会恢复 0.9.0）。
6. 如果想卸载：1401 的移除功能，或在 app 里选移除驱动；手动方案见 §12.3。

### 8.4 装完第一次启动的“正常/异常”对照

| 现象 | 判断 |
|---|---|
| `PCI configuration end` 停几十秒到 1 分钟，然后继续跑到登录界面 | **正常**（首次 GSP 初始化），等 |
| 进桌面，一切正常 | 继续 §9 验证 |
| 1 分钟黑屏只剩鼠标光标 | AMFIPass/AMFI 未生效或驱动加载失败；查 §11.4 |
| 内核 panic（屏幕文字、自动重启循环） | 记录屏幕文字/拍照；按 §12 回退 |
| 卡在登录界面之前一直转圈/永久白屏 | 等满 3 分钟；不行则回退并查 §11 |

---

## 9. 阶段 5：验证 MX450 是否加载成功

在 macOS 终端逐条执行并对照结果：

### 9.1 驱动 kext 是否加载

```bash
kmutil showloaded --list-only | grep -i nullmoth
```
期望看到 **4 行**（NullMoth README 的验证方式）：
```
... com.nullmoth.NVAccel ...
... com.nullmoth.NVRM ...
... com.nullmoth.NVRMFB ...
... com.nullmoth.NVRMAGDC ...
```
（具体版本号/顺序可能不同，只要 4 行都在即可；`grep -i -E 'nullmoth|NVRM|NVAccel'` 更宽松。）

### 9.2 系统信息里是否出现第二块 GPU

```bash
system_profiler SPDisplaysDataType | head -60
```
期望有两个显卡段落，类似（名称、字段可能略有差异）：
- 第一段：Intel Iris Xe Graphics（或 Apple Intel 图形名），`Metal: Supported`，对应内屏。
- 第二段：NVIDIA GeForce MX450（或 GeForce MX450），`Metal: Supported`。
  只要第二个条目出现 GeForce MX450 且 Metal 支持，就是**驱动加载成功**。

也可以在图形界面里看： 系统设置 → 通用 → 关于本机 → 更多信息 → 系统报告 → 左侧“图形/显示器”。

### 9.3 本次启动的内核日志

```bash
log show --last boot --style compact --predicate 'process == "kernel" AND (eventMessage CONTAINS[c] "nvrm" OR eventMessage CONTAINS[c] "nvaccel" OR eventMessage CONTAINS[c] "nullmoth")' | tail -80
```
应看到 NVRM/NVAccel 的启动日志（无 fatal/panic 即可）。想保存下来发报告：
```bash
log show --last boot --style compact --predicate 'process == "kernel" AND (eventMessage CONTAINS[c] "nvrm" OR eventMessage CONTAINS[c] "nvaccel" OR eventMessage CONTAINS[c] "nullmoth" OR eventMessage CONTAINS[c] "amfi" OR eventMessage CONTAINS[c] "whateverxe")' > ~/Desktop/nullmoth-boot.log
```

### 9.4 确认显卡真的在干活（可选）

- 图形界面：打开“活动监视器”→ 菜单 窗口 → **GPU 历史**（GPU History）。运行一个会用到 GPU 的应用（如支持 GPU 渲染/计算的软件，NullMoth 报告里 Lightroom AI Denoise 会走 RTX，#672），看历史图是否出现另一块 GPU 的活动。
- NullMoth README 提到自带本地 AI 测试（可选，进阶）：驱动加载后运行
  ```bash
  /Library/NullMoth/ai/ai_install.sh
  ```
  它会为当前用户安装 llama.cpp 的 CUDA 后端并跑一个短测试（需要下载模型等，按提示操作）。不想折腾 AI 可以跳过。
- 也可以安装 Geekbench 等支持 Metal 计算的跑分软件看是否列出第二设备——具体软件是否支持多 GPU 选择取决于软件本身。

### 9.5 验证成功之后

记住这个状态：能进桌面 + 4 个 kext + 两块 GPU。建议把 `system_profiler SPDisplaysDataType` 和 `kmutil showloaded --list-only | grep -i nullmoth` 的输出截图保存，方便出问题时对照。之后不要急着把 EFI 写进内置盘；先稳定用几天。

---

## 10. 使用说明（装好之后怎么用、性能与限制）

### 10.1 正常情况下各部分的运行位置

| 组件 | 跑在哪 |
|---|---|
| 内屏显示、亮度、桌面合成（WindowServer） | Intel Iris Xe（WhateverXe 驱动） |
| 普通应用（不选 GPU 的） | 系统默认 GPU（Intel） |
| 支持多 GPU/设备选择的应用、部分计算/渲染任务 | 可能使用 MX450（第二块 Metal 设备） |
| 外接显示器 | 核显的 USB-C DP/HDMI 通路（如硬件支持）；MX450 的物理输出未确认，不保证 |

### 10.2 怎么让某个应用用上 MX450

- macOS 没有“核显忙时自动切独显”。**只有应用自己枚举/选择 Metal 设备时才会用到 MX450。** 支持选择的软件通常在其设置里有 GPU/Graphics/Device 选项（不同软件名字不同）；选 NVIDIA/GeForce MX450 或“所有 GPU”即可。
- 有些应用（如 NullMoth 报告里的 Lightroom AI Denoise）会自动利用所有可用 Metal 设备。
- 如果应用没有多 GPU 选项，它默认走系统默认设备（在这套配置下通常是 Intel）。
- **不要**在 boot-args 里加 `nmhybrid=1..4`：本机 WhateverXe 占用 Intel 显示，NullMoth 的 NMIntelFB 无法接管面板（#649），加上去大概率只是无效或黑屏/panic。

### 10.3 高级：限制哪些进程能看到 N 卡（风险操作）

NullMoth 有一个白名单文件 `/Library/GPUBundles/nvmtl-allow.txt`（root 所有，普通用户不可写）。默认（安装后自动生成）内容类似：
```
*
!WindowServer
```
含义：`*` 允许所有进程看到该设备；`!WindowServer` 表示仅在 N 卡已 armed 时允许 WindowServer（在无头模式下因为 N 卡不 arm 而不成立；真正挡住 WindowServer 的是代码里写死的 `debug.nvaccel_headless=1` 拒绝规则，见 `NVMTLDevice.m:785–787`）。该文件**在无头模式下始终生效**（`NVMTLDevice.m:790`），是控制“哪些进程能拿到 MX450 Metal 设备”的正确开关。

- **注意另一个文件 `/Library/GPUBundles/nvmtl-gpu-policy.txt` 在无头模式下无效（2026-12-26 源码核查纠正旧文档）**：`NVMTLDevice.m:750–753` 规定只有 `debug.nmhybrid > 0`（混合桌面模式）才读它；`nmhybrid` 关闭时直接对所有进程放行。所以不要指望用 `nvmtl-gpu-policy.txt` 给指定 App 分配 MX450——要么用 `nvmtl-allow.txt` 限制进程，要么让 App 自己在设置里选 Metal 设备。

- 文件名是固定的，必须在 `/Library/GPUBundles/`。
- 修改需要 `sudo`；改之前先备份：`sudo cp /Library/GPUBundles/nvmtl-allow.txt ~/Desktop/nvmtl-allow.txt.bak`。
- **语法（2026-12-26 按 v3.4.1 `NVMTLDevice.m:777–815` 源码逐行纠正旧说明）**：
  - 读取文件后从上往下逐行判断；`#` 开头与空行忽略；按进程可执行文件名精确匹配（`getprogname()`，不能填 bundle id、中文显示名或通配符）。
  - `-进程名`（如 `-WindowServer`、`-Safari`）：**拒绝**该进程（命中立即拒绝；不命中继续看下一行）。所以**把 `-进程名` 写在 `*` 上面就是黑名单模式**：只禁掉列出的进程，其余应用正常可用。
  - 进程名 或 `*`：**允许**。第一条命中的允许规则生效并停止读取。
  - `!进程名`（如默认文件里的 `!WindowServer`）：含义是**“仅当 N 卡已 armed（`debug.nvaccelfb` 为 1，即有 N 卡显示器在输出）时才允许该进程”**，**不是“排除”**（旧教程写错了）。在无头模式下 N 卡从不 arm，所以 `!WindowServer` 这条规则永远轮不到也不会放行；真正阻止 WindowServer 用 N 卡的是驱动在代码里写死的检查（`debug.nvaccel_headless=1` 时 WindowServer 无条件拒绝），非常安全。
  - **文件里没有任何允许规则命中**（例如只写了 `-Foo` 却没写 `*` 或白名单进程名）→ 所有未命中进程都**拿不到 N 卡设备**；文件不可读也同样拒绝所有普通进程。
- **实用例子**：
  - 只禁某个容易崩溃的 App（黑名单）：
    ```text
    -SomeAppName
    *
    ```
  - 只允许指定 App 用 MX450（白名单，**不写 `*`**）：
    ```text
    blender
    ```
- **不建议新手改**；如果改错了导致 N 卡设备在 App 里消失，把它恢复为默认的 `*` 和 `!WindowServer` 两行（或删掉文件后重跑 `install.sh`）并重启。

### 10.4 日常注意

- **不要升级 macOS 到 27 或更高版本**（WhateverXe 0.9.0 / Graphics 0.4.6 支持 Tahoe 26.7+，但明确不支持 macOS 27；26.7.x 内的小更新一般兼容，升级前先查上游发布说明）。本教程目标系统是 macOS Tahoe 26.7.5。
- **Tahoe 的音频**：装了 NullMoth 后由 NMXAudio 提供声音；若卸载 NullMoth 且仍用本 EFI，可用 `sudo ./install.sh --audio-only` 装回 NMXAudio（见 §8.2/§12.3）。若切回路线一 EFI，路线一已内置 **SimpleHDA 1.0.3**（恢复 AppleHDA、与 AppleALC 协作，见路线一指南 §5.7），无需 NMXAudio；两者**二选一**（用 NMXAudio 时在路线一 EFI 加 `-shdaoff` 或禁用 `SimpleHDA.kext`）。
- 系统更新后如果核显/显卡异常，重装 `WhateverXe-Graphics-0.4.6.pkg`；NullMoth 驱动更新需重新下载新 tar 安装（或 1401 更新）。
- 系统更新后可能需要重新允许内核扩展。
- 驱动会让笔记本更热（#538 报告 muxless 笔记本开着驱动温度更高）；不用时可在 1401/命令行卸载驱动，或暂时保留（headless 模式下驱动常驻、GPU 可能进低功耗；RTD3 `nvrtd3=1` 在本平台据报不工作，别指望它省电）。
- **温控/风扇**：两套 EFI 已同步加自制 `SSDT-PL1.aml` + `SSDT-PL2.aml`（仅 Darwin 下把 CPU 长期上限 PL1 限到 25 W、短时上限 PL2 限到 35 W，按 `\PWRU` 动态换算、只降不抬；备选 PL1 15/20/25/30/35 W 与 PL2 25/30/35/40/45/50 W 在 `OC\ACPI\`，复制覆盖 `SSDT-PL1.aml`/`SSDT-PL2.aml` 切换，见路线一指南 §5.11）。**OEM ACPI 全表已拿到（16 张，`温控\ACPI-全表\`）**：没有可从 macOS 安全调用的风扇接口（DTT 风扇设备 `TFN1` 的 `_FSL` 是空方法、PTID 是遥测桩、EC RAM 的 ACPI 字段无风扇寄存器、`H_EC` 未定义），风扇由 EC 固件自主控制；`SMCProcessor` 只读 CPU 温度（尚未真机验证），`SMCSuperIO` 禁用。开着 MX450 驱动时更热（#538）：不要长时间满载，可用 `NVRM_610_BOOST=0`/`NVRM_610_MAXPOWER_MW`、`sudo pmset -a lowpowermode 1` 或换低瓦数 PL1/PL2 备选叠加。
- **睡眠**：NullMoth 的睡眠支持仍属实验性；muxless 笔记本睡眠唤醒可能黑屏/需要硬重启。建议测试期间关闭系统睡眠：`系统设置 → 锁定屏幕 → 显示器关闭时进入睡眠 = 从不`，或者终端：
  ```bash
  sudo pmset -a sleep 0 disksleep 0
  ```
  （断电重启后此设置一般仍保留，恢复方法 `sudo pmset -a sleep 1 disksleep 1` 或按需设值。）
- 双系统：Windows 可用 F12 启动菜单直接进（最稳）；OpenCore 菜单进 Windows 按 NullMoth README 也支持（`ScanPolicy=0`），如遇异常改用 F12。

### 10.5 可选的排障 boot-args（改法见 §11.6）

| 参数 | 作用 |
|---|---|
| `-nvrmnoflip` | 强制走 copy path，不启用 zero-copy 扫描输出；桌面闪烁/撕裂或“1 分钟后黑屏只剩光标”时试（3.4.1 已内置修复，但可作排障） |
| `-nvrmnopm` | 关闭 NVRM 的系统睡眠支持（NVRM 不进电源树）；睡眠唤醒丢 GPU 时试 |
| `-nvrmnobootscreen` | 不截取启动画面（`-nvrmnobootscreen`） |
| `-nvoff` | 本次启动让驱动待命/不启用（回退用，见 §12） |
| `nvfbhidpi=1` | 仅在需要 framebuffer HiDPI 模式时使用（本教程 headless 模式一般不需要；详见 NullMoth TROUBLESHOOTING） |

---

## 11. 故障排查（黑屏 / panic / 不加载 / 找不到启动项等）

> 排查顺序建议：**先分清是哪一步的问题**——(A) U 盘/OpenCore 没起来；(B) 安装/核显阶段（路线一，看 `EFI-使用说明.md` §6）；(C) 切 `EFI-NullMoth` 后、装驱动前；(D) 装 NullMoth 后。每一类的原因和工具都不同。

### 11.1 找不到 U 盘启动项 / 无法进 OpenCore

| 现象 | 检查与处理 |
|---|---|
| F12 菜单里没有 U 盘 | 换 USB 口（优先机身 USB-A 2.0 口）；确认 U 盘是 FAT32 且有 `\EFI\BOOT\BOOTx64.efi`；BIOS 里 Fast Boot/Secure Boot 是否关闭；U 盘分区表如果是 GPT 且固件挑剔，可试 DiskGenius 转 MBR（本机通常 GPT 可以） |
| 选 U 盘后黑屏/回到 Windows | 确认选的是 `UEFI: <U盘>` 项；重新从 Windows 复制 EFI（可能 U 盘文件损坏）；检查 U 盘质量（假 U 盘） |
| 进了 OpenCore 菜单但找不到 `Recovery`/`macOS Base System` | 菜单里按 **一次空格** 显示隐藏的辅助条目，然后选中回车；确认 `K:\com.apple.recovery.boot\` 里确实有 `BaseSystem.dmg` 与 `BaseSystem.chunklist`（文件名大小写不要改）；确认它们在 FAT32 分区根目录；换 U 盘/重新格式化 |
| 选 Recovery 后 `OCB: LoadImage failed` / `Failed to retrieve boot file from DMG` | 镜像文件在 U 盘上损坏或 U 盘有问题；重新复制 `BaseSystem.dmg`（Windows 上先核对 SHA-256 `edddd0d5…a62fe18e`），或换 U 盘；U 盘插机身后部/直连口 |
| 启动停在 `OCB: ...` 或卡很久读镜像 | U 盘慢或接口问题；换 USB 口/换 U 盘；等 2–3 分钟 |
| 手工 U 盘路线反复失败，想要图形化备选 | `软件\Windows\1401-Windows-3.4.1.zip` 是 NullMoth 项目提供的 Windows 图形化安装盘制作工具（详细步骤见 §5.9 方法二：解压后以管理员运行 `1401.exe` → Check this PC → Build the Mac setup → Your BIOS steps → Create the macOS stick；需 ≥4 GB U 盘与联网）。它基于 OpCore-Simplify 生成**它自己的** OpenCore 配置，**不是**本教程的 `EFI`/`EFI-NullMoth`；请把它当独立备选路线，不要与本教程的 EFI 混用或互相覆盖 |

### 11.2 安装器/磁盘问题

| 现象 | 检查与处理 |
|---|---|
| 磁盘工具里看不到要装的分区 | 点菜单 视图 → 显示所有设备；确认 Windows 里已压缩卷并新建简单卷/有未分配空间；外置盘确认已连接供电；NVMe 一般原生支持 |
| 安装器说需要联网/无法验证 | 连 Wi-Fi（右上角）；恢复镜像安装要从 Apple 下载完整组件，流量数 GB 起；网络不稳时用手机热点或换时段；失败可重新进 Recovery 再装 |
| 不知道选哪个磁盘 / 怕选错 | 记下目标分区大小（如 100 GB）与卷标，在磁盘工具里只选它抹掉；内置盘上带 `Microsoft`/`EFI`/`Windows` 字样的都别碰；宁可拔掉其它无关存储 |
| 停在 `EXITBS:START` / 各种 panic | 与路线一 EFI 有关，先看 `EFI-使用说明.md` §6；重启重选；检查 BIOS 设置（CSM off、Above 4G on） |
| 安装阶段卡在 `PCI configuration end` | 先确认 BIOS：Above 4G Decoding = On、CSM = Off、VT-d 关闭（§4.2），重启再试；仍卡住时，在 Windows 里改 U 盘上的 `K:\EFI\OC\config.plist`：先备份 `config.plist`（§11.6 第 2 步），用记事本找到 `Booter` → `Quirks` 里的 `<key>ResizeAppleGpuBars</key>`，把紧跟的 `<integer>-1</integer>` 改成 `<integer>0</integer>` 保存，再运行 `"D:\Desktop\黑苹果\软件\Windows\ocvalidate.exe" "K:\EFI\OC\config.plist"`（应输出 `No issues found.`）后按 §5.6 重试；系统装好后把这个值改回 `-1` |
| 安装中途重启后菜单没有 `macOS Installer` 回来 | 菜单按一次空格显示辅助项；选中 `macOS Installer` 按回车；不要选 `EFI-route1` 里的任何东西（它不是系统） |

### 11.3 切换到 `EFI-NullMoth` 后、装驱动之前就进不了桌面

| 现象 | 检查与处理 |
|---|---|
| 黑屏/卡住/panic（未有 NVRM 日志） | 先用 Windows 把 U 盘 `EFI` 换回 `EFI-route1` 启动（§12.1），确认原状态能进系统、核显正常；这就是可复现的对照 |
| 恢复后想排查 | 重新换成 `EFI-NullMoth`，但在 `config.plist` 里临时把 `Kernel → Add` 的 `AMFIPass.kext` 设为 `false`（保存前备份）再启动：若这样能进桌面，说明 AMFIPass 与 WhateverXe 0.9.0 在本机有冲突；把启动日志发出来/告诉维护者。若仍进不去，试把 AMFI 参数（`amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0`）临时去掉（但注意没有这些参数时 NullMoth 不能生效） |
| 反复确认不了 | 就用 `EFI-route1` 继续路线一（核显加速），实验止步于此；本 EFI 不会破坏已安装的系统 |

> 说明：把 `EFI` 换回 `EFI-route1` 后，内核不会再以 0x0A43 启动，但 WhateverXe Graphics 负载仍在 `/Library`，应该和切之前一样工作（0x803 足以）。如果你改了 WhateverXe 或核显相关，再按原指南处理。

### 11.4 装了 NullMoth 之后启动失败 / 黑屏 / panic

| 现象 | 可能原因 | 处理 |
|---|---|---|
| 停在 `PCI configuration end` 超过 2 分钟 | 首次 GSP 初始化**最多约 1 分钟**；PSU/电源或 BAR 问题；Turing 需要 `nvrmsettle=10000`（已在参数里） | 等满 3 分钟；确认 BIOS Above 4G=On、CSM=Off；确认 boot-args 里确实有 `nvrmsettle=10000`（`nvram boot-args`）；若确实卡死，按 §12 用 `-nvoff`/回退 |
| 内核 panic（屏幕文字，可能自动重启） | 驱动/AMFI/与系统不兼容；首个 panic 拍下整屏（`debug=0x100` 会保留 panic 画面，若自动重启说明 panic 发生在参数生效前或硬件级） | 按 §12.2 用 `-nvoff` 或安全模式进入；用 `-v` 日志保存；卸载驱动后回到路线一；可尝试重装驱动/用 1401 Crash report 收集日志 |
| 进入桌面后约 1 分钟黑屏只剩鼠标光标 | 旧版驱动的 zero-copy 翻转在“桌面在 Intel、BAR 只有 256 MB”时显示空白；3.4.1 据文档已修，但可能仍遇到 | 在 config boot-args 末尾加 `-nvrmnoflip` 重启再试（§11.6） |
| 一直黑屏但能听到系统声音/或能看到鼠标 | AMFIPass/AMFI 未正确生效，WindowServer 无法加载 NVMTLDriver（有鼠标黑屏） | 确认 `kmutil showloaded --list-only \| grep -E 'AMFIPass|AMFIAnchor'` 都有；确认 boot-args 包含三项 AMFI 参数；确认 csr 0x0A43 生效（`csrutil status`）；确认 `/Library/GPUBundles/NVMTLDriver.bundle` 存在；重启；看日志里是否 “mapping process is a platform binary” |
| 黑屏/白屏卡在登录前（无 panic） | GPU 启动挂起（GSP 未起） | 等 3 分钟；不行就 `-nvoff`/回退；日志里查 `nvrm`/`gsp` 错误 |
| 只有 Intel，没有 MX450 | NVRM 没加载或 PCI 匹配失败 | 检查 1) `kmutil showloaded --list-only \| grep -i nullmoth` 有没有 4 行；2) `csrutil status` 和 `nvram boot-args`；3) `system_profiler SPDisplaysDataType`；4) 确认 EFI 的 DeviceProperties 里没有 MX450 的 `disable-gpu`（可用 `plutil -p` 或看文件）；5) 确认安装驱动时允许了扩展并重启；6) `log show` 里 NVRM 的报错 |
| 装驱动时 `CHECK=1` 报 `test kernel collection build failed` / `AppleCentauriManager` → `AppleEmbeddedPCIE`；或实装阶段中止 | 3.4.1 官方 `install.sh` 不带 `-L` 且带 `-B -S`（`#649` 的手动报错命令带了 `-L` 排除 SystemKC，见 §8.2）；若真在 26.7.5 复现依赖错误，说明该 KDK/SystemKC 组合下解析仍异常。`CHECK=1` 只核对 4 个 NullMoth ID（不查旧集合丢失，但能看到 `kmutil` 本身是否报错）；实装阶段有 `kexts_lost` + `-p` 全量重试，失败则 `die` 并回滚旧 AuxKC（若用 1401 代装，setup 已加入 EFI 的 `NMTrust.kext` / `Tools/NullMothSafe.efi` 不回滚） | **不要硬凑参数**：不要用 1401 的“开启 Intel Xe 图形”或“关闭”，不要用 `-x` 只列 4 个 N 卡 kext（会挤掉核显 `AppleIntelTGL*`），不要加 `-L`（会排掉 SystemKC）。若是 KDK 报错可试 `--kdk`；若需验证共载，按 `MX450-NullMoth-魔改可行性研究.md` §4.1 第 5 条 用带 `-B -S`、无 `-L`、`-p` 列全 `$EXT` 的参数输出到临时文件并 `kmutil inspect` 确认两栈都在。若已用 1401 代装失败：用备份还原 `EFI-NullMoth\OC` 并确认旧 AuxKC 已由脚本回滚 |
| 4 个 NullMoth kext 都加载了，但系统只有 Intel、没有 N 卡 Metal，或每次开机要等约 90–100 秒 | 查日志是否 `heads 0 connectors 0` + `getDisplays: none`（v3.4.1 `nvrm-fb.cpp:1302` 在 `n == 0` 提前 `return false`，未写 `connected-displays` 也未清 guard，见 `MX450-NullMoth-魔改可行性研究.md` §3）；或核显只有固件 framebuffer、没有 Metal 加速器（`headlessDisplayOwner` 的 `other` 为 false，如屏蔽了 `IONDRVSupport` 或 WhateverXe 没加速成功） | 先确认 `ioreg -c IOFramebuffer` 里 Intel 侧有带 `MetalPluginName` 的加速器、`Kernel.Block` 没屏蔽 `IONDRVSupport`；若核显 Metal 正常而日志确为 `getDisplays: none`，按 `MX450-NullMoth-魔改可行性研究.md` §3.4 / §4.3 只重编 `NVRMFB.kext` 打 `n == 0` 补丁即可修复启动延时并快速放出无头 Metal |
| 提示扩展被阻止 / 安装脚本说需要重启 | kext 未获批准 | 系统设置 → 隐私与安全性 → 允许；再重启；不行检查 `sudo kmutil showloaded` 与 `/Library/Extensions` 里的 kext |
| 桌面闪烁、撕裂 | 合成/拷贝路径问题 | 加 `-nvrmnoflip` 重启试 |
| 某些应用崩（Premiere/AE/Photoshop 等） | NVMTL 驱动与这些应用的兼容问题（已知 #339/#766 等） | 不用这些应用跑 N 卡，或把该进程排除出 N 卡列表（§10.3，需自测），或卸载驱动；不要用于正式工作 |
| 登录后桌面正常但几分钟内卡死/重启 | 已知平台稳定性问题（Tiger Lake-H + NVMTL 崩溃家族） | 看 `/Library/Logs/DiagnosticReports` 里的 panic；用 `-nvoff`/回退；收集日志报告；只能等驱动更新或不用 |
| 睡眠唤醒黑屏/死机 | 睡眠支持实验性 | 禁用系统睡眠（§10.4）；或加 `-nvrmnopm`；`sudo pmset -a sleep 0` |
| 想确认 OpenCore 参数有没有生效 | — | 在 macOS 终端 `nvram boot-args`；macOS 显示的 boot-args 是本次启动 OpenCore 写入的；`nvram -p \| grep -i csr` 看 0x43 0x0A…；`csrutil status` |

### 11.5 恢复模式/安全模式/用 1401 的救急

> **【2026-12-26 重要勘误：OpenCore 的 Space 不能改 boot-args】**
> OpenCore 内置 Picker（核对 1.0.5 源码 `BuiltinPicker.c`）里按 **Space 的唯一作用是显示/隐藏辅助条目**（Recovery、Reset NVRAM 等），**没有按 Space 编辑 `boot-args` 的功能**（那是 Clover 的功能）。并且本机两套 EFI 的 `config.plist` 都把 `boot-args` 放在 `NVRAM.Delete` 里，OpenCore 每次开机都会在进菜单前用 `config.plist` 的值覆盖 NVRAM——所以在 macOS 里用 `sudo nvram boot-args="..."` 改参数**下次重启也会失效**。改 `boot-args` 请一律走下面 §11.6 的方法；清卡死的 NVRAM 计数可在 OpenCore 按一次空格显示辅助项后选 `Reset NVRAM` 按回车。

- **安全模式**：开机进 OpenCore 菜单后，按住 **Shift** 选择 macOS 启动（OpenCore 支持以安全模式启动；据 1401 脚本注释，安全模式不会加载这些第三方驱动）。可用来进入系统后卸载驱动或改配置。
- **1401 的启动菜单工具**（仅当用 1401 app 安装/或手动把工具加进 EFI 时存在）：
  - `1401: Start once without NVIDIA driver`：按 Y 后本次启动不进驱动（加了 `-nvoff`），下次正常回来。
  - `1401: Remove NVIDIA driver`：按 Y 后进系统，由后台守护进程卸载驱动并自动重启。手动安装（§8.2）没有装这个守护进程/工具，别依赖它。
- **改 boot-args 加 `-nvoff`**：见 §11.6，这是手动安装情况下最可靠的“不卸载也能进系统”办法。
- **收集日志给维护者**：1401 app → Crash report → Send logs；或手动保存 §9.3 的日志、`system_profiler SPDisplaysDataType`、`kmutil showloaded`、`nvram boot-args`、panic 报告（`/Library/Logs/DiagnosticReports/*.panic`）。

### 11.6 从 Windows 或 macOS 修改 config.plist（改 boot-args、调 Kernel 条目）

**在 Windows 下（推荐在 U 盘上改）**：
1. 插 U 盘，资源管理器打开 `K:\EFI\OC\`。
2. 先备份：复制 `config.plist` 为 `config.plist.bak-日期`（在同一目录）。
3. 右键 `config.plist` → 打开方式 → 记事本（Notepad）。
4. 找 `<key>boot-args</key>`，下一行是 `<string>…</string>`，在参数串**末尾**（`</string>` 之前）加空格和要加的开关，例如：
   ```xml
   <key>boot-args</key>
   <string>-v debug=0x100 keepsyms=1 -allow3d -disablegfxfirmware -wex-tgl-edp-keep -vi2c-force-polling -igfxdvmt nvfb=1 nvaccel=1 nvfbheads=4 -nvkmsnosmooth amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0 nvrmsettle=10000 -amfipassbeta -ibtcompatbeta revpatch=sbvmm,cpuname -btleadv -nvoff</string>
   ```
   （注意：这只是示意，实际以你文件里的为准；不要改其它参数，保持单个空格分隔、不要换行。）
5. 保存（记事本默认 UTF-8；出现“编码/格式”提示时保持 UTF-8、不要 BOM——Win11 记事本默认无 BOM，选 UTF-8 即可；若不确定可用 PowerShell：`(Get-Content -Raw K:\EFI\OC\config.plist) -replace '旧字符串','新字符串' | Set-Content -Encoding utf8 K:\EFI\OC\config.plist`）。
6. 校验（用本教程软件包里的 ocvalidate）：
   ```powershell
   "D:\Desktop\黑苹果\软件\Windows\ocvalidate.exe" "K:\EFI\OC\config.plist"
   ```
   必须显示 `No issues found.`（若报错，用 `config.plist.bak-日期` 覆盖回去重来）。
7. 改完要改回时，把加的参数删掉，或直接用备份覆盖。

**在 macOS 下（同一 U 盘或直接改配置时）**：
1. `diskutil list` 找到 U 盘卷（如 `/Volumes/MACUSB`），`open /Volumes/MACUSB/EFI/OC` 或用文本编辑打开 `config.plist`。
2. 先 `cp config.plist config.plist.bak`。
3. 用“文本编辑”改 `boot-args` 的 `<string>`（文本编辑会弹智能引号警告？XML 文件保持英文引号；建议用 `sudo nano` 或 `plutil` 操作更安全；例如用 PlistBuddy）：
   ```bash
   # 查看当前值
   /usr/libexec/PlistBuddy -c "Print :NVRAM:Add:7C436110-AB2A-4BBB-A880-FE41995C9F82:boot-args" /Volumes/MACUSB/EFI/OC/config.plist
   ```
   修改建议用文本编辑器或 `PlistBuddy`（`Set` 需要整串）。
4. 改完可把 `config.plist` 复制到本机用 `plutil -lint config.plist` 检查语法（XML 格式应 `OK`）。
5. 不要把 `boot-args` 加到 `NVRAM → Delete` 以外的地方改；`Delete` 里已有 `boot-args`，所以每次启动 OpenCore 都会用 config 的值覆盖 NVRAM；**用 `sudo nvram boot-args=...` 改的临时值会被下次启动的 OpenCore 抹掉**，所以持久修改必须改 config。

### 11.7 核对 NullMoth README 原表的备选实验：加 IONDRVSupport Block

NullMoth README 的通用 OpenCore 表写着 `Kernel → Block: com.apple.iokit.IONDRVSupport, Strategy Exclude`，但本机按 1401 对“内屏在 Intel 核显”的规则**特意没有加**（§2）。如果你怀疑 NVRMFB 因为固件帧缓冲没拿到 display index 0 而失败（通常 NVRM 日志会有相关提示，极少见），可以做一个单独的对照实验：

1. 备份 `config.plist`。
2. 在 `Kernel → Block` 加一条（XML 示例，放在 `<array>` 里）：
   ```xml
   <dict>
     <key>Arch</key><string>Any</string>
     <key>Comment</key><string>NullMoth test: exclude IONDRVSupport</string>
     <key>Enabled</key><true/>
     <key>Identifier</key><string>com.apple.iokit.IONDRVSupport</string>
     <key>MaxKernel</key><string></string>
     <key>MinKernel</key><string></string>
     <key>Strategy</key><string>Exclude</string>
   </dict>
   ```
   （或者用 ProperTree/OCAT 等配置工具添加，改完跑 ocvalidate。）
3. 重启：**若内屏黑屏（最可能的副作用：WhateverXe 的驱动无法启动），立刻改回**（删掉该条目或换回备份）；如果内屏仍正常且 N 卡表现更好，再保留并观察。本机默认不启用它是按 1401 已验证规则的选择。

---

## 12. 回退与卸载（完整步骤）

### 12.1 快速回退：换回原 EFI（30 秒）

适用于：切到 `EFI-NullMoth` 后进不了桌面；装了 NullMoth 后启动失败但想先回到路线一。

1. 强制重启（长按电源键 5 秒以上关机再开）。
2. 开机按 F12 进 BIOS 启动菜单前，先插 U 盘；但 EFI 文件夹还在 U 盘上，所以先**进 Windows**（F12 选内置盘 Windows Boot Manager），插 U 盘。
3. 在资源管理器里：`K:\EFI` 改名为 `K:\EFI-NullMoth`，`K:\EFI-route1` 改名为 `K:\EFI`。
4. 重启 F12 选 U 盘 → 进 OpenCore → 选 macOS Tahoe。
   - **【2026-12-26 源码复核修正】注意：换到路线一 EFI 后 `NVRM` 主 kext 仍然会去跑，不是完全不启用！** 旧说明写“没有 `nvfb=1 nvaccel=1` 就不会启用”只对了一半：缺这两个参数确实会让 **`NVRMFB`（`nvrm-fb.cpp:3252`）和 `NVAccel`（`nvrm-accel.cpp:868`）拒绝启动**（屏幕桌面仍在核显上，一般能正常进桌面），但 `NVRM` 主 kext **既不读 `disable-gpu`**（那是 WhateverGreen 调 Lilu 的机制，而路线一 EFI 根本没加载 WhateverGreen），也不检查 `nvfb=1`——它照样会匹配 MX450、初始化 RM、等 10 秒 `nvrmsettle`、跑 `go(2)` 并给 NVRAM `nullmoth-nv-starts` **加 1**（有累计触发启动守卫自锁的风险）。
   - **想彻底关掉整套 N 卡驱动（含 `NVRM` 主 kext）**：最稳是在切走 `EFI-NullMoth` **之前**先运行 `sudo bash nvcard.sh off` 设置 NVRAM `nullmoth-remove`（它不在 `NVRAM.Delete` 里，切到路线一后依然生效；脚本见补丁包 `MX450-补丁包\scripts\nvcard.sh`）。若已经在路线一下，直接**在 Windows 里给 `K:\EFI\OC\config.plist` 的 `boot-args` 末尾加 `-nvoff`**（§11.6）再启动——注意路线一的 `csr-active-config=0x0803` 比 `0x0A43` 少了 `0x40`（`CSR_ALLOW_UNRESTRICTED_NVRAM`），在路线一里用 `nvram` 命令或 `nvcard.sh` 写删 NVRAM 可能被 SIP 拒绝，Windows 改 `config.plist` 必定生效。
5. 能进系统后，按 §12.3 卸载驱动，再决定是否继续用路线一。

> 如果 Windows 也进不去（极少：EFI 分区/文件系统被误操作），从主板 F12 选内置盘 Windows Boot Manager 应当始终能进；若 U 盘上 FAT32 损坏，把文件在电脑上备份后重新格式化 U 盘并复制。

### 12.2 不换 EFI 的情况下：用 `-nvoff` 启动

1. 在 Windows 下按 §11.6 在 U 盘 `EFI\OC\config.plist` 的 boot-args 末尾加 `-nvoff`（或 macOS 下改）。
2. 启动（用 `EFI-NullMoth` 也可以）：NullMoth 文档称 boot guard 看到 `-nvoff` 后驱动不启用，可进系统。
3. 进系统后按 §12.3 卸载驱动，再把 `-nvoff` 删掉/恢复 `EFI-route1`。
4. **替代软开关**：在 `EFI-NullMoth`（`csr-active-config=0x0A43`）桌面下也可以执行 `sudo bash MX450-补丁包/scripts/nvcard.sh off`（写 `nullmoth-remove`），跨重启保持关闭且不动 `boot-args`；要恢复用 `nvcard.sh on`。

> **📘 2026-12-26 新增完整资料**：
> - **详细上手教程**：`MX450-补丁与上手教程.md`（分阶段从零到能用、核显 Metal 硬门禁、AuxKC 双安装器接力、补丁版验收清单与 FAQ）；
> - **拿来即用的补丁包**：`MX450-补丁包\`（`patches/` 补丁、`prepatched/` 预打补丁源码、离线一键编译脚本、AuxKC 预演/诊断/`nvcard.sh`/`nmtrust_amfi.sh` 工具脚本，详见其内 `README.md`）；
> - **离线源码与固件**：`MX450-离线源码与固件\`（v3.4.1 源码、OGKM 620.70.06 头文件、GSP 固件载体 `.run`、官方二进制包，含哈希清单）。

### 12.3 卸载 NullMoth 驱动（在 macOS 里）

任选其一：

- **手动包卸载**：打开终端，在解压出的 `pkgroot` 目录（如果没有了就重新解压 `nullmoth-nvidia-3.4.1.tar.gz`）：
  ```bash
  cd ~/Downloads/macOS/pkgroot
  sudo ./uninstall.sh
  sudo shutdown -r now
  ```
  它会移除 `NVRM/NVAccel/NVRMFB/NVRMAGDC` 与 `NMXAudio` 等 `/Library/Extensions` 下的文件、`/Library/GPUBundles` 的驱动 bundle、`/Library/NullMoth` 相关文件并重建 AuxKC。注意 Tahoe 上卸载后没有 AppleHDA/音频驱动了：如果还要留在 Tahoe + 本 EFI 且需要声音，在 `pkgroot` 里执行 `sudo ./install.sh --audio-only` 单独装回 NMXAudio；若之后切回路线一 EFI（内含 SimpleHDA 1.0.3），则不需要 NMXAudio（两者二选一，路线一指南 §5.7）。
- **1401 app**：运行 1401 → 选择移除 NVIDIA 驱动（如果 app 提供）；或启动菜单的 `1401: Remove NVIDIA driver`（仅当有该工具/守护进程时有效）。
- 卸载完成后重启，确认回到只有 Intel 的状态：
  ```bash
  kmutil showloaded --list-only | grep -i nullmoth   # 应无输出
  system_profiler SPDisplaysDataType                  # 只有 Intel
  ```

### 12.4 卸载 WhateverXe Graphics（核显方案）并彻底恢复原状

1. 先按 §12.1 回到 `EFI-route1`（或至少保证能进系统）。
2. 用随教程下载的脚本（在 U 盘 `K:\软件\macOS\WhateverXe-Graphics-uninstall.sh`，或已复制到 `~/Downloads/macOS/`）：
   ```bash
   cd ~/Downloads/macOS
   shasum -a 256 WhateverXe-Graphics-uninstall.sh
   # 应为 7fe12e97ea090a39fcae4ca1ed6be3871c1516125ce9c02913afb0a7431ff1d4
   sudo bash WhateverXe-Graphics-uninstall.sh
   ```
   （若文件不在 `~/Downloads/macOS/`，先从 U 盘复制：`mkdir -p ~/Downloads/macOS && cp -R "/Volumes/MACUSB/软件/macOS/." ~/Downloads/macOS/`。）
   如果想从官方仓库重新获取，地址为 `https://raw.githubusercontent.com/b00t0x/WhateverXe-Graphics/main/uninstall.sh`。
   它会移除 `/Library` 下的图形负载并重建 AuxKC，重启后核显回到固件帧缓冲（未加速）状态。
3. 之后恢复为“只有 Windows”的状态：Windows 分区从未被改动；U 盘 EFI 删除/格式化即可；如果曾把 EFI 写进内置 ESP（本教程不建议），按路线一指南 §5.2 用备份的 `EFI-Windows-Backup` 恢复，或从另一台电脑重建 Windows 引导（`bcdboot`）。
4. 卸载 WhateverXe/NullMoth 都不会动 Windows 分区和 Windows Boot Manager。

### 12.5 U 盘回收

- 删除 U 盘上的 EFI、EFI-route1、EFI-NullMoth、com.apple.recovery.boot 即可；或者直接格式化回 exFAT/NTFS 当普通 U 盘用。

---

## 13. 附录

### 13.1 全流程命令速查

**Windows（管理员 PowerShell / cmd）**

```powershell
manage-bde -status                                    # 查 BitLocker
# 阶段 1：一键复制到已格成 FAT32 的 U 盘（K: 换成你的盘符）并逐文件校验
powershell -ExecutionPolicy Bypass -File "D:\Desktop\黑苹果\软件\Windows\make-macos-usb.ps1" -Drive K
certutil -hashfile K:\EFI\OC\config.plist SHA256      # 核对 EFI config
certutil -hashfile K:\com.apple.recovery.boot\BaseSystem.dmg SHA256
certutil -hashfile "D:\Desktop\黑苹果\软件\macOS\WhateverXe-Graphics-0.4.6.pkg" SHA256
"D:\Desktop\黑苹果\软件\Windows\ocvalidate.exe" "K:\EFI\OC\config.plist"
powershell -ExecutionPolicy Bypass -File "D:\Desktop\黑苹果\软件\Windows\verify-sha256.ps1" -Manifest "D:\Desktop\黑苹果\软件\SHA256SUMS.txt" -BaseDir "K:\软件"
```

**macOS 终端（按阶段）**

```bash
# 阶段 2：核显（软件包来自 U 盘 软件/macOS，先 cp -R 到 ~/Downloads）
cd ~/Downloads/macOS
shasum -a 256 WhateverXe-Graphics-0.4.6.pkg
sudo installer -pkg ~/Downloads/macOS/WhateverXe-Graphics-0.4.6.pkg -target /
ioreg -r -c AMFIAnchor -l | grep -E "InstallStatus|LoadedAnchors"
system_profiler SPDisplaysDataType

# 阶段 3：切换 EFI 后
kmutil showloaded --list-only | grep -E 'AMFIAnchor|AMFIPass|WhateverXe'
nvram boot-args
csrutil status

# 阶段 4：安装 NullMoth
cd ~/Downloads/macOS
tar -xzf nullmoth-nvidia-3.4.1.tar.gz
cd pkgroot
shasum -a 256 -c SHA256SUMS
sudo env CHECK=1 ./install.sh   # 只写 /var/tmp 临时目录；只核对 4 个 com.nullmoth.*（不查 kexts_lost），可验证 kmutil/KDK 能否建测试集合；先备份 EFI 与 AuxKC（§8.2）
sudo ./install.sh
sudo shutdown -r now
# 重启并允许扩展后：
sudo shutdown -r now

# 阶段 5：验证
kmutil showloaded --list-only | grep -i nullmoth
system_profiler SPDisplaysDataType | head -60
log show --last boot --style compact --predicate 'process == "kernel" AND (eventMessage CONTAINS[c] "nvrm" OR eventMessage CONTAINS[c] "nvaccel" OR eventMessage CONTAINS[c] "nullmoth")' | tail -80

# 回退：卸载驱动
cd ~/Downloads/macOS/pkgroot && sudo ./uninstall.sh && sudo shutdown -r now
```

**改配置常用（macOS 上检查 plist）**

```bash
plutil -lint /Volumes/MACUSB/EFI/OC/config.plist
/usr/libexec/PlistBuddy -c "Print :NVRAM:Add:7C436110-AB2A-4BBB-A880-FE41995C9F82:boot-args" /Volumes/MACUSB/EFI/OC/config.plist
```

### 13.2 文件清单与校验值

**交付文件 SHA-256**

| 文件 | SHA-256 |
|---|---|
| `EFI-NullMoth/OC/config.plist` | `fb6f977d7c338ad7b344cd4ffa775d400f85945cbabafec1eec46ef1b548c137` |
| `EFI/OC/config.plist`（路线一，Tahoe 更新版 + 基础适配 + 温控 + IntelSSTDMIC 内麦尝试） | `036752238a72fb3934bd37e1d89996dc3ce8627c10de295baed8c6798ac6d562` |
| `EFI-NullMoth/OC/Kexts/AMFIPass.kext/Contents/MacOS/AMFIPass` | `4c35bc196d35c69b5f9dca83fe733801211c7828716f51585c7f5450039ca884` |
| `EFI-NullMoth/OC/Kexts/WhateverXe.kext/Contents/MacOS/WhateverXe` | `3f5af800b8dab5b435e56da0bfdce9f4dcf39cc117ddb330107904f715948989` |
| `macOS-Tahoe-26.7.5-Recovery/BaseSystem.dmg` | `edddd0d5869caaa12e29e6996a04f11590280580976a119dbd42c24fa62fe18e` |
| `macOS-Tahoe-26.7.5-Recovery/BaseSystem.chunklist` | `06f7c498f856341f467ba1faedf2717fb2c172ae0aff4658a1467cbf46b711f9` |

完整 EFI 文件清单：`D:\Desktop\黑苹果\EFI-NullMoth-SHA256.txt`（96 个文件）。完整软件清单与校验值：`D:\Desktop\黑苹果\软件\README-软件清单.md` 与 `D:\Desktop\黑苹果\软件\SHA256SUMS.txt`（覆盖 `软件\macOS`、`软件\Windows` 下全部文件，详见 §3.3）。可在电脑上用 `sha256sum -c`（Git Bash/WSL）、`verify-sha256.ps1` 或 macOS `shasum -a 256 -c` 逐行比对；也可以只抽查上面的关键值。

**上游归档 / 安装包 SHA-256（均在 `软件\` 内有本地副本）**

| 归档 | SHA-256 |
|---|---|
| `AMFIPass-v1.4.1-RELEASE.zip`（官方版，已解包进 `EFI-NullMoth`） | `07b266145906db41f4b13a7938fbb173ea28888cc1fa65f84417f8820adc961e` |
| `WhateverXe-0.9.0-RELEASE.zip`（已解包进 `EFI` 与 `EFI-NullMoth`） | `cd360df8065b0a4a2ee360885f3b4eff20736e8a9a4dccc229e9bafc14c33e28` |
| `ForbiddenItlwm-0.8.0-alpha.2-Tahoe.zip`（Tahoe 构建，已解包进两套 EFI 的 `ForbiddenItlwm.kext`） | `7c50b2612448f011b51ac1bdccc149c731b49a45c36af2d30d20c57783e7757a` |
| `BTLEAdvFixup-0.9.15-Tahoe.zip`（Tahoe 构建，已解包进两套 EFI 的 `BTLEAdvFixup.kext`） | `bc47004756fb289946c460a5d3ee9dfbc0f8b10a484fc10c3b041ed849e6268c` |
| `SimpleHDA-Tahoe-v1.0.3-RELEASE.zip`（`软件\macOS\`，已解包进路线一 `EFI\OC\Kexts\SimpleHDA.kext`；本 EFI 不用） | `b7876d9dc18da056d9dd9467fc4a2efc6bc8b64daeccf6a023770096c0a8dc3e` |
| `IntelSSTDMIC-1.0.8-RELEASE.zip`（`软件\macOS\`，已解包进路线一 `EFI\OC\Kexts\IntelSSTDMIC.kext`；本 EFI 不用） | `dfd76204ff42e0d498dc8543c20b7c240f98a79bd2a57e9d21974b1c3d49432f` |
| `ForbiddenItlwm-0.8.0-alpha.2.SHA256SUMS.txt`（release 官方清单） | `f89d3958c2e53aff0ff9369daeecb6ec12ec8763137d5517cf1232d4625b2732` |
| `WhateverXe-Graphics-0.4.6.pkg`（`软件\macOS\`，§6 安装） | `70d5045937c3d34dabf6c5b7faf001bec904f6c64b6c1d4d0d350bea62200933` |
| `nullmoth-nvidia-3.4.1.tar.gz`（`软件\macOS\`，§8 方案 A） | `10919508bb2e3927e638f90b7b9e95af4aff96107fbd0821dea4c68866d55e2e` |
| `1401-Mac-3.4.1.dmg`（`软件\macOS\`，§8 方案 B） | `ab58ea9331c6aad342dfcce639b33cab374677f7767b297e5f4cf50713c76dbe` |
| `1401-Mac-3.4.1.zip`（`软件\macOS\`） | `3cde308cd6775bc636e959a364ba0a80c2c7967d72c503a3c7fa7dab10d3fbff` |
| `1401-Windows-3.4.1.zip`（`软件\Windows\`，§5.9 方法二，可选备选） | `b7d029afd41fb7f82e1b1310b664053f8a77145c6bdc636b27018f4adc4f7045` |
| `rufus-4.16p.exe`（`软件\Windows\`，§5.3 方式 B 格式化工具） | `8351a56c134aa6dd26a930d702cc3fd57f11ef90b17e55a8de960d5a73d46cfc` |
| `make-macos-usb.ps1`（`软件\Windows\`，§5.4.2 一键复制脚本，本教程编写，Tahoe 26.7.5 版） | `4cfdb1324c99c74f5fb8fb40d371fb4a88ec553f756325a741b03e84df95ad9b` |
| `verify-sha256.ps1`（`软件\Windows\`，本教程编写） | `03350139eeca6635da7cdbc2d89babf26e06e5c341d746c24068cdae5b8f864f` |
| `tools/oc-postinstall-diag.sh`（`软件\macOS\tools\`，本套件编写的只读诊断脚本） | `96ed25432b7717769fe5aa6a2764fa3289c66e393c17b395a85251fc7b4fc941` |
| `tools/hidpi-override.sh`（`软件\macOS\tools\`，本套件编写的 HiDPI override 脚本） | `a56bd39254a30854d129eb04519750074ca26bac5c375609ef00b06933f83bce` |
| `AMFIPass-v1.4.1-Mod-RELEASE.zip`（未使用，仅作对照，**不在** `软件\` 内） | `71f41de42e355d2a83e6f093ef34a5b24d0a9c9a9085830b2317f1b874f56250` |

**EFI-NullMoth 结构（顶层）**

```
EFI-NullMoth/
├─ BOOT/BOOTx64.efi
└─ OC/
   ├─ OpenCore.efi
   ├─ config.plist
   ├─ ACPI/        24 个 .aml（11 张启用的基础 SSDT-*.aml + SSDT-PL1.aml / SSDT-PL2.aml 与 11 个备选；与路线一相同）
   ├─ Drivers/     HfsPlus.efi、OpenRuntime.efi、ResetNvramEntry.efi
   └─ Kexts/       26 个顶层 kext（含新增 AMFIPass.kext、保留 AMFIAnchor.kext/AMFIAnchorInjector.kext/WhateverXe.kext）
```

**EFI-NullMoth 中关键值（便于对照）**

- `Kernel → Add` 前 6 条：`Lilu.kext`、`AMFIAnchor.kext`、`AMFIAnchorInjector.kext`、`WhateverXe.kext`、`AMFIPass.kext`、`VirtualSMC.kext`
- `boot-args`：`-v debug=0x100 keepsyms=1 -allow3d -disablegfxfirmware -wex-tgl-edp-keep -vi2c-force-polling -igfxdvmt nvfb=1 nvaccel=1 nvfbheads=4 -nvkmsnosmooth amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0 nvrmsettle=10000 -amfipassbeta -ibtcompatbeta revpatch=sbvmm,cpuname -btleadv`
- Tahoe 版 Kext：`BTLEAdvFixup.kext` 0.9.15、`ForbiddenItlwm.kext` 0.8.0-alpha.2（均为 Tahoe 构建，Min–Max Kernel `25.0.0–25.99.99`）；`AMFIPass.kext` 为官方 1.4.1（条目 Comment 注明 Tahoe 需 `-amfipassbeta`）。两套 EFI 同步：`IntelBTPatcher.kext` 禁用（BTLEAdvFixup README 的要求，须加 `-btleadv`）；`VoodooI2C.kext/Contents/Info.plist` 的 TGL-LP 计时尝试改为 `I2CClkRate=120000000`、`I2CSdaHoldTimeNs=230` 并删除两个下降时间键（可能被 ACPI SSCN/FMCN 覆盖，以 BusConfig 为准，详见路线一指南 §5.6）。本 EFI 不含 `SimpleHDA.kext`、`IntelSSTDMIC.kext`，无 `alcid=13`/`-sstdmiclayout=1`（音频走 NMXAudio）
- 与路线一同步的基础项：`Booter.DevirtualiseMmio=False`、`MmioWhitelist` 空、`UEFI.Audio.AudioDevice=PciRoot(0x0)/Pci(0x1F,0x3)`、`prev-lang:kbd=zh-Hans:252` 且列入 `NVRAM→Delete`、`revpatch=sbvmm,cpuname`；自制 `SSDT-PL1.aml` + `SSDT-PL2.aml`（`ACPI→Add` 启用，PL1 25 W + PL2 35 W 温控，按 `\PWRU` 动态换算；备选 PL1 15/20/30/35 W、PL2 25/30/40/45/50 W 同目录，见路线一指南 §5.11）
- `csr-active-config`：`430A0000`（0x0A43）
- `DeviceProperties → Add`：仅 `PciRoot(0x0)/Pci(0x2,0x0)`（iGPU 的 `framebuffer-patch-enable`/`framebuffer-stolenmem`）、`PciRoot(0x0)/Pci(0x1F,0x3)`（`layout-id=0D000000`）、`PciRoot(0x0)/Pci(0x14,0x3)`（`built-in=01`）；**没有** NVIDIA 节点
- `Kernel → Block`：空
- `SecureBootModel`：`Disabled`；`ResizeAppleGpuBars=-1`；`ResizeGpuBars=-1`；SMBIOS `MacBookPro16,2`

### 13.3 参考来源（截至 2026-12-25）

- WhateverXe 0.9.0 发布说明（“Use with WhateverXe Graphics 0.4.6”；`-wex-tgl-edp-keep`、Tiger Lake eDP 修复）与 README（安装要求 Lilu + WhateverXe + AMFIAnchor + AMFIAnchorInjector；保持 AMFI 启用；从 AMFIPass 1.4.1 Mod 迁移时移除旧条目；WhateverGreen 互斥；`amfi=0x80`/`ipc_control_port_options=0` 非其要求）。
- WhateverXe 0.9.0 与 WhateverXe-Graphics README / v0.4.6 发布说明（要求 Lilu 1.7.2+、最新 WEX、AMFIAnchor + AMFIAnchorInjector、SIP `0x803`；支持 macOS 15.8.x 与 Tahoe 26.7+（低于 27），本教程目标 26.7.5；Tahoe 的 AutoPkg 测试用 `0xA03` + `-autopkgbeta`；pkg 内容与 SHA）。
- AMFIAnchor README（Lilu → AMFIAnchor → injector → 可选 AMFIPass 的顺序；AMFI 保持启用；AMFIPass 作为可选插件；`amfipassbeta` 仅 Tahoe 需要）。
- NullMoth NVIDIA driver README v3.4.1（`nvfb=1 nvaccel=1 nvfbheads=4 -nvkmsnosmooth amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0`、`csr 430A0000`、SecureBootModel Disabled、Lilu + AMFIPass、IONDRVSupport Block 及安装器例外；手动 `install.sh` 流程；首次启动约 1 分钟；允许扩展；双系统；验证命令）。
- NullMoth `docs/HOW-IT-WORKS.md`、`docs/TROUBLESHOOTING.md`、`docs/CARD-SUPPORT.md`、`docs/IGPU-SUPPORT.md`、`docs/HYBRID-LAPTOPS.md`、`docs/SLEEP-WAKE.md`、`docs/MULTI-GPU.md`。
- `nullmoth/1401` 的 `mac/Resources/nullmoth-setup.sh`（WANT_ARGS、Turing 追加 `nvrmsettle=10000`、SIP `0x0A43`、INTELPANEL 时保持 IONDRVSupport 开、`--xe` 段钉死 WhateverXe 0.8.7 + Graphics 0.4.6 + AMFIPass Mod；2026-12-25 复核：现有 EFI 上第 1 次“开启”只降级 0.9.0→0.8.7、第 2 次只装 Graphics 0.4.6、AMFIPass 替换只在未加载 WhateverXe 的 add 分支、“关闭”不恢复 0.9.0）。
- NullMoth issues：#649（i5-11320H + Iris Xe 9A49 + WhateverXe + GTX 1650：桌面留在 Iris Xe，四 kext 加载、报告 Metal 4；NMIntelFB 在 WhateverXe 占用下抢不到面板）、#555（Alder Lake-H + WhateverXe headless）、#135（Tiger Lake-H + GTX 1650 Max-Q headless Metal 3）、#672（Lightroom AI Denoise 走 RTX）、#538（背光归属）、#339/#766（Adobe 应用崩溃）、#793（混合模式不稳定）。
- Apple `gdmf` pmv：macOS Tahoe 最新 26.7.5（25G450）（Sequoia 最新 15.8.5 / 24H350；macOS 27 已发到 27.3.1 但 WhateverXe 不支持）；`osrecovery` AP `140-93589`（board-id `Mac-5F9802EFE386AA28`，`os=latest` → 26.7.5）；OpenCore 1.0.8 `boards.json` 中有 6 个板号映射到 26.7 分支（含 `Mac-5F9802EFE386AA28`、`Mac-CFF7D910A743CAAF`），无板号映射到 27；OpenCore 1.0.8 `ocvalidate`。旧 Sequoia 15.8.5 镜像：AP `093-10615`、`Mac-AA95B1DDAB278B95`，仅保留作回退。
- ForbiddenItlwm `v0.8.0-alpha.2` release（2026-12-23）：资产 `ForbiddenItlwm-0.8.0-alpha.2-Tahoe.zip`、`BTLEAdvFixup-0.9.15-Tahoe.zip`、`SHA256SUMS.txt`；发布说明新增 26.7.5、15.8.5、15.8.4、14.8.10 支持（Tahoe 构建在 26.7.1 Alder Lake AX211 上测试）；本地两个 Tahoe 归档与官方 SHA256SUMS 一致。
- NullMoth 3.4.1 `install.sh`（支持 macOS 15/26；macOS 26+ 自动安装 NMXAudio 音频驱动，`--audio-only` 可只装音频）；1401 3.4.1 `nullmoth.py`（`TAHOE_MODELS` 含 MacBookPro16,2；`tahoe-intel-bt` 规则对 macOS 26 的 IntelBluetoothFirmware 加 `-ibtcompatbeta`；Tahoe + RestrictEvents 策略加 `revpatch=sbvmm`；`nullmoth-installer-bar` 安装器阶段设 `ResizeAppleGpuBars=0`）。
- Rufus 4.16 发布页（`https://github.com/pbatard/rufus/releases/tag/v4.16`，2026-11-17）：`rufus-4.16p.exe` 便携版（免安装、不写注册表）；GitHub API release asset `digest` 与本地 SHA-256 一致。
- 所有软件的具体来源 URL、版本、大小与 SHA-256 对照：`软件\README-软件清单.md`；下载日期 2026-12-24（`IntelSSTDMIC-1.0.8-RELEASE.zip` 为 2026-12-25 晚补充）。
- 1401 的 Windows README（`https://github.com/nullmoth/1401`）：说明 1401-Windows 通过 OpCore-Simplify 生成自己的 OpenCore 并写 macOS 安装 U 盘，以及 `NullMoth` 文件夹/`1401-Mac` 的配合方式。
- 1401 项目只读评估（2026-12-25 追加，详见 `未适配项-尝试记录.md` §2.13）：1401 v3.4.1（2026-12-09，PolyForm Noncommercial）；`docs/HOW-IT-WORKS.md`、`TROUBLESHOOTING.md`、`COMMUNITY-DRIVERS.md`；Windows 引擎 `p1401/` 的 `intel_gpu.py`（9A49 钉死 WhateverXe 0.8.7 + AMFIPass Mod）、`panel_guard.py`/`devicemap.py`（`QueryDisplayConfig(QDC_ONLY_ACTIVE_PATHS)` 只记录活动显示路径，不推断 MUX/未插端口走线）、`scan.py`（只写本机报告、不上传）、`usbwriter.py`（只写 USB 盘）；驱动仓库 `docs/CARD-SUPPORT.md`（Turing 物理验证 Pending；MX450 `1F97` 在 251 个 ID 表内但 `tested` 仅 `2D05`）、`docs/IGPU-SUPPORT.md`（Tiger Lake WhateverXe 0.8.7 在 macOS 26 首次登录报告 24/31，“open gap”）、`docs/HYBRID-LAPTOPS.md`（“It has not run on a hybrid laptop”）；issues：1401 #102/#7/#241/PR #179、驱动 #649/#555/#673/#636、WhateverXe #210/#148/#158/#157/#240/#387；以及本地解包的 1401 3.4.1 源码与 `install.sh`（只读、未执行）。
- **MX450 与 NullMoth 源码级魔改专项研究（2026-12-26 新增）**：详见独立报告 **`MX450-NullMoth-魔改可行性研究.md`**。对 `v3.4.1` tag（`f2ca179b`）精确源码逐行核对（`nvrm-fb.cpp:1300–1343`、`nvrm-accel.cpp:456–595`、`NVRM.cpp:1158–1278`、`nvrm_off.h`、`nvrm_startup_policy.h`、`install.sh` 的 `kpath`/`kexts_lost`/`NMTrustList`/`lastgood.sh`/`bootguard.sh`，以及 WhateverXe-Graphics `tools/auxkc.sh`、`kmutil(8)` man page、`#800`/`#636`/`#104`/`#169`/`#159`/`#672`/`#494` 与 HP ProBook 440 G8 `1F97` 独立仓库），纠正了本节旧版对 `#649` 共载必败的推断，给出只改 `NVRMFB.kext` 一个文件的 `n == 0` 无头补丁、`fb_build.sh` 单 kext 编译部署步骤及 AMFI/NMTrust 共存路径。全程只读，未执行任何下载的二进制或安装脚本。
- SimpleHDA 1.0.3（`laobamac/SimpleHDA` release `v1.0.3`，Tahoe 归档 `SimpleHDA-Tahoe-v1.0.3-RELEASE.zip`）：Tahoe 上恢复 AppleHDA 600.2/DSP、与外部 AppleALC 协作（AppleALC 负责控制器/编解码器/layout/pin，SimpleHDA 负责骨架与 DSP）；`shdaid` > `alcid` > layout-id；`-shdaoff` 关闭。社区先例：Mou7s RedmiBook 16 2024（AppleALC 1.9.8 layout-id=13 + SimpleHDA 1.0.2，BOE 0x09E5 2560×1600 120Hz）、williamalexanda RedmiBook Pro 15 2021（Lilu→AppleALC→SimpleHDA，`alcid=38`）。本套件未在真机验证音频（`verification.json` 的 `hardware_audio_verified=false`）。
- IntelSSTDMIC 1.0.8（`qqaoshi888/IntelSSTDMIC` release `1.0.8`，2026-12-21，资产 `IntelSSTDMIC.kext.zip`）：把 Intel SST cAVS（`8086:A0C8`）上的 DMIC 阵列经 SimpleHDA + AppleHDA 的输入引擎接入系统，供内置数字麦克风使用；上游只在 Tahoe + SimpleHDA + AppleALC layout 13 的 Realtek 机型（X1 Carbon Gen 10，ALC287）验证，本机 CX11970 codec 未验证。2026-12-25 晚加入路线一（`-sstdmiclayout=1`），详见路线一指南 §5.12。
- VoodooI2C PR #586 补丁与 Linux `i2c-designware` 的 `spt_i2c_info`：Tiger Lake-LP（`0xA0E8–0xA0EB`）用 120 MHz / SDA hold 230 ns、不设 SCL/SDA falling time；TGL-H 用 133 MHz / 42 ns / 171 / 208 ns。本机 PCH 为 TGL-LP（I2C1=0xA0E9），据此尝试改 `VoodooI2C.kext` 的 `VoodooI2CPCITigerLakeController` 计时（未改签名二进制，只改未签名的 Info.plist）。**但** VoodooI2C 2.9.1 的 `getBusConfig()` 随后会用 ACPI `SSCN`/`FMCN` 覆盖（本机 DSDT `_SB.PC00.I2C1` 的 `If (USTP)` 内有定义，返回 GNVS 字段），Info.plist 值是否生效要看 `BusConfig` 五值（路线一指南 §5.6）。另外本地 VoodooI2C 二进制是 amirr EFI 分发的第三方/Dortania CI 构建（commit 未核实，哈希与官方 v2.9.1 / Dortania 2134ba8 / lz-300 都不同），Info.plist 只有一个 `TigerLake` personality（LP 匹配 + H 时序写在一起；上游 master 已拆成 LP/H 两个 personality）。
- VoodooInput 1.1.7 `VoodooInputIDs.hpp`：macOS 12+（`version_major >= 21`）使用 `kVoodooInputProductMacbookAir10_1 = 0x281`（641）；VoodooI2C 2.9.1 的 `Custom MT2 Personality` 仍写 `ProductIDArray=[628]`（0x274，macOS 11 及之前），那只是 Apple TopCase 驱动的匹配过滤器，运行时虚拟设备 PID 应看 `VoodooInputSimulatorDevice`（0x281=641）——两者是否需对齐留作单变量实验（路线一指南 §5.6）。
- williamalexanda RedmiBook Pro 15 2021（同 TIMI/Insyde Tiger Lake-H35 家族）：Tahoe 需 `Booter.DevirtualiseMmio=False` + `MmioWhitelist` 空，否则约 1 秒 panic `Fault CR2: 0xff654c0f`（固件运行时访问 SPI 闪存 MMIO 0xFF000000）；Mou7s RedmiBook 16 2024：Tahoe + BOE 2560×1600 120 Hz 的 16 字节 HiDPI override flags `0x00000009/0x00A00000`（社区先例，含义未证实，不是 120 Hz/10 bpc 官方定义）。
- BTLEAdvFixup 0.9.15 README/源码：使用 BTLEAdvFixup 时要求禁用 IntelBTPatcher（两者钩同一组函数；0.9.11+ 当 IntelBTPatcher 先加载时 BTLEAdvFixup 会安全让路并把 `BTLEAdvHookRouted` 记为 2，不 panic；只有 IntelBTPatcher 在 BTLEAdvFixup 之后加载才 panic，#131）；macOS 更新前应不带 `-btleadv` 启动一次（避免对已打补丁的 `bluetoothd` 页做增量校验）；不带 `-btleadv` 时 kext 不生效，BLE 键鼠可能永远配对不上。RestrictEvents README：`revpatch` 启动参数优先于 NVRAM，取值以逗号分隔（`sbvmm,cpuname`）。OpenCore `Configuration.tex`：`NVRAM→Add` 仅在变量不存在或列在 `Delete` 时写入，所以 `prev-lang:kbd` 也加进了 `Delete`。
- OnePlus Pad 2 Pro 的 macOS 移植项目（`yzddmr6/onepluspad-2pro-macos`）：其 arm64 私有引导链/自写 XNU/显示与触控驱动（NativeGopDisplay、Sm8750Dpu、TrackpadMT 等）无法移植到 x86；借鉴的是方法（只读基线→单变量→可回滚、以 VBL 实测刷新率约 119.876 Hz、2× HiDPI 多档、触控几何/掌拒）。TrackpadMT 采用源自 VoodooInput/Linux hid-magicmouse 的 MT2 报告格式，其 `ErhaiKeyboard.cpp` 在 trackpad 模式上报 Apple VID `0x05AC` + PID `0x0265`（613，注释说为命中 Apple TopCase 613 规则），**不是** 0x281；其 `boards/erhai/board.toml` 的 DSC 为 `bpc=8, bpp=8`（未见 10 bpc 宣称）。不把其面板/EDID blob 套到本机 8bpc 内屏。
- 指纹（Goodix 27C6:581A）：本机为 Goodix GM168SEC（“Milan HV”，match-on-host）USB 指纹传感器，Windows 仅靠闭源 OEM WBDI 3.0.81.320 + SGX enclave；macOS 无该传感器驱动，也没有第三方系统级生物识别接口（Touch ID/钥匙串/FileVault 依赖 Apple Secure Enclave，本机无 T2/Apple 芯片，改 SMBIOS 不能模拟）。Linux 社区 2026-10 起才有未合并的实验驱动（`Space-Dev0/goodix-fingerprint-drivers` PR #48、`Bezzerker/libfprint-goodix581a` 等）；macOS 最接近的先例 `brkbrlz16/HackintoshFP` 仅支持 27c6:5125（用户态 `hfpd`/`hfpctl` + PAM sudo + 锁屏 agent + GUI，非 Touch ID；只覆盖已登录后的锁屏/sudo/管理弹窗，开机/注销后的登录窗口仍需密码——`hackintosh-user/hack-touchid` 实测过登录窗口插件，第三方插件不能替代 Apple 登录密码框）。两套 EFI 均未添加任何指纹组件；诊断脚本第 9 节只读记录设备是否可见（详见路线一指南 §5.10）。
- 本套件自带工具：`软件\macOS\tools\oc-postinstall-diag.sh`（只读诊断）与 `hidpi-override.sh`（HiDPI override 的 dry-run/apply/restore/show），由本套件编写，SHA-256 见上表与 `软件\README-软件清单.md`。

### 13.4 一页纸流程总览

```
[Windows] 备份/检查 BitLocker、关闭快速启动、BIOS（Secure Boot Off / CSM Off / Above 4G On）
   │
   ▼
[Windows §5.3] U 盘格式化为单个 FAT32 分区（K:）—— Rufus 4.16 便携版（非引导 + GPT + FAT32）或 DiskGenius / 资源管理器 / diskpart
   │
   ▼
[Windows §5.4–5.5] 复制文件到 U 盘并校验 —— 资源管理器手动复制，或运行 make-macos-usb.ps1 -Drive K
   ├─ K:\EFI\                          ← 复制自 D:\Desktop\黑苹果\EFI\（路线一）
   ├─ K:\com.apple.recovery.boot\      ← BaseSystem.dmg + BaseSystem.chunklist
   └─ K:\软件\                         ← 复制自 D:\Desktop\黑苹果\软件\（驱动安装包 + Windows 工具）
   │
   ▼
[F12 → UEFI U盘] OpenCore 菜单（按空格显示辅助项）→ Recovery / macOS Base System
   │
   ▼
[Recovery] 连 Wi-Fi → 磁盘工具抹掉目标分区为 APFS → 安装 macOS Tahoe 26.7.5（重启 2–3 次）
   │
   ▼
[桌面] 完成设置助理 → 从 U盘 软件/macOS 复制并安装 WhateverXe-Graphics-0.4.6.pkg → 重启
   │       验证：ioreg AMFIAnchor InstallStatus=1；system_profiler 看到 Intel Iris Xe + Metal
   ▼
[Windows] K:\EFI → 改名 EFI-route1；D:\...\EFI-NullMoth → 复制到 K:\ 并改名 EFI
   │       核对 K:\EFI\OC\config.plist SHA256 = fb6f977d…b548c137
   ▼
[F12 → U盘] 用 EFI-NullMoth 启动 → 能进桌面（内屏/核显正常）
   │       验证：kmutil showloaded | grep -E 'AMFIAnchor|AMFIPass|WhateverXe' 三行都在
   ▼
[macOS] cd ~/Downloads/macOS → tar -xzf nullmoth-nvidia-3.4.1.tar.gz（或打开 1401-Mac-3.4.1.dmg）
   │     cd pkgroot → shasum -a 256 -c SHA256SUMS → sudo ./install.sh → 重启
   │     首次启动 PCI configuration end 最多等 ~1 分钟 → 登录 → 允许扩展 → 再重启
   ▼
[验证] kmutil showloaded --list-only | grep -i nullmoth  → 4 行
   │    system_profiler SPDisplaysDataType                 → Intel Iris Xe + NVIDIA GeForce MX450（Metal）
   ▼
[使用] 应用自己选择第二块 Metal 设备（无自动切换；不加 nmhybrid；桌面仍在核显）
   │
   ├─ 成功：继续观察稳定性；不要升级到 macOS 27（26.7.x 小更新先查上游说明）
   └─ 失败：重启进 Windows → U 盘 EFI/EFI-route1 互换（或在 config 的 boot-args 加 -nvoff）
            → 进 macOS 后 sudo ./uninstall.sh → 回到路线一
```
