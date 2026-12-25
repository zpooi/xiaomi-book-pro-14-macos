# 软件清单 —— EFI-NullMoth 路线（把 MX450 当作第二块 Metal 设备）

本文件夹（`D:\Desktop\黑苹果\软件\`）收齐了《EFI-NullMoth-使用说明.md》全部会用到的软件，均已下载并逐一核对 SHA-256（逐文件清单：同目录 `SHA256SUMS.txt`；下表同时列出每个文件的哈希）。

- `macOS\`：装好 macOS 后要安装的驱动包、安装器、校验清单、卸载脚本，Tahoe 版 Wi-Fi/蓝牙 kext 归档，以及 SimpleHDA、IntelSSTDMIC 归档与 2 个自带工具脚本（约 315 MB / 300.2 MiB，16 个文件）
- `Windows\`：Windows 下用来校验、制作系统盘（格式化 U 盘 / 复制文件）、解压、改配置、以及一个备选方案的工具（约 286 MB，10 个文件）
- 合计约 600 MB（26 个受校验文件；连同本 README 与 `SHA256SUMS.txt` 共 28 个文件；Windows 资源管理器显示约 573 MB）。**建议把整个 `软件` 文件夹复制到 U 盘根目录 `K:\软件\`**（教程 §5.4 已写明），这样装 macOS 期间不用联网下载任何驱动/工具。
- 如果只需要最精简的 U 盘内容：`macOS\WhateverXe-Graphics-0.4.6.pkg` + `macOS\nullmoth-nvidia-3.4.1.tar.gz` + `macOS\nullmoth-nvidia-3.4.1.SHA256SUMS.txt`，加上备选的 `1401-Mac-3.4.1.dmg` 与回退用的 `WhateverXe-Graphics-uninstall.sh` 即可；Windows 工具留在电脑上。

> 重要边界：这些文件都是**上游发布原样**（除 `verify-sha256.ps1`、`make-macos-usb.ps1` 与 `macOS\tools\` 下的 `oc-postinstall-diag.sh`、`hidpi-override.sh` 为本教程编写，`README`/`SHA256SUMS.txt` 为本清单生成）。除 `ocvalidate.exe`（已用于校验两套 EFI 的 `config.plist`）和本教程自写的 4 个脚本（`verify-sha256.ps1`、`make-macos-usb.ps1` 已做语法检查与模拟目标盘的复制/校验测试；2 个 shell 脚本已做 `bash -n` 语法检查与本地模拟测试）外，没有执行过其他 Windows 可执行文件（Rufus、7-Zip、DiskGenius、1401.exe、ProperTree 等）；对它们只做了下载、哈希与压缩包完整性检查。请在 Windows/macOS 上按各自官方方式安装使用，并自行判断是否信任。

---

## 1. 一页速览：每个阶段用什么

| 阶段（教程章节） | 用到的软件/文件 | 位置 | 必需？ |
|---|---|---|---|
| 阶段 1 前置：格式化 U 盘（§5.3） | Rufus 4.16 便携版 / DiskGenius（可选图形工具）或资源管理器 / `diskpart`（Windows 自带） | `Windows\rufus-4.16p.exe`、`Windows\DiskGenius_6.3.0.1909_x64.zip` | 可选（四选一/自带即可） |
| 阶段 0/1：校验哈希（§3.3、§5.5） | `verify-sha256.ps1`（本教程附带）或 `certutil`（自带） | `Windows\verify-sha256.ps1` | 建议 |
| 阶段 0/排障：改 `config.plist`（§11.6） | 记事本（自带）+ `ocvalidate.exe`（OpenCore 1.0.8 官方工具）；想用图形界面可解压 `ProperTree-master.zip`（需 Python 3） | `Windows\ocvalidate.exe`、`Windows\ProperTree-master.zip` | ocvalidate 建议 |
| 阶段 1：制作系统盘/安装 macOS（§5） | `EFI\`（路线一 EFI，单独交付）、`macOS-Tahoe-26.7.5-Recovery\BaseSystem.dmg` + `.chunklist`（单独交付，已校验）；一键复制脚本 `make-macos-usb.ps1`（可选） | U 盘根目录 `\EFI\`、`\com.apple.recovery.boot\`；`Windows\make-macos-usb.ps1` | **必需** |
| 阶段 2：核显图形加速（§6） | `WhateverXe-Graphics-0.4.6.pkg` | `macOS\` | **必需** |
| 阶段 3：切换到实验 EFI（§7） | `EFI-NullMoth\`（单独交付） | 根目录 `D:\Desktop\黑苹果\EFI-NullMoth\` | **必需** |
| 阶段 4：NullMoth 驱动（§8） | **方案 A（推荐/手动）**：`nullmoth-nvidia-3.4.1.tar.gz` + `nullmoth-nvidia-3.4.1.SHA256SUMS.txt`；**方案 B（图形化）**：`1401-Mac-3.4.1.dmg`（或 `.zip`） | `macOS\` | 二选一（必需） |
| 阶段 5：验证（§9） | macOS 自带 `kmutil`、`system_profiler`、`log` 等，不需要额外软件 | — | — |
| 装好后基础自检/HiDPI/温控/内麦（路线一指南 §5.4–§5.7、§5.11、§5.12） | `oc-postinstall-diag.sh`（只读诊断，含 `ZTHM`/`ZTH2`/`pmset -g therm`/`lowpowermode`/SMCProcessor 温控采样、`IntelSSTDMIC` 内麦 kext 状态）、`hidpi-override.sh`（HiDPI override）；SimpleHDA、IntelSSTDMIC 已解包进路线一 EFI（归档 `SimpleHDA-Tahoe-v1.0.3-RELEASE.zip`、`IntelSSTDMIC-1.0.8-RELEASE.zip`） | `macOS\tools\`、`macOS\` | 推荐 / 可选 |
| 回退/卸载（§12） | `WhateverXe-Graphics-uninstall.sh`（核显负载）；NullMoth 的 `pkgroot/uninstall.sh`（在 tar.gz 内，解压后就有）；或 1401-Mac app 的移除功能 | `macOS\` | 回退用 |
| 备选路线（§5.9 方法二） | `1401-Windows-3.4.1.zip`（NullMoth 项目的 Windows 图形化 macOS 安装盘制作工具：检测硬件→生成它自己的 OpenCore→写 U 盘） | `Windows\` | 可选，本教程手工流程不需要 |
| 校验/留底 | `WhateverXe-Graphics-0.4.6.SHA256SUMS`、`AMFIPass-v1.4.1-RELEASE.zip`、`WhateverXe-0.9.0-RELEASE.zip`、`ForbiddenItlwm-0.8.0-alpha.2-Tahoe.zip`、`BTLEAdvFixup-0.9.15-Tahoe.zip`、`SimpleHDA-Tahoe-v1.0.3-RELEASE.zip`、`IntelSSTDMIC-1.0.8-RELEASE.zip`、`ForbiddenItlwm-0.8.0-alpha.2.SHA256SUMS.txt`、`OpenCore-1.0.8-RELEASE.zip`、`7z2606-x64.exe` | `macOS\`、`Windows\` | 参考 |

---

## 2. `macOS\` 文件详解

| 文件 | 大小（字节） | SHA-256 | 来源 | 说明与用法 |
|---|---|---|---|---|
| `WhateverXe-Graphics-0.4.6.pkg` | 95,417,440 | `70d5045937c3d34dabf6c5b7faf001bec904f6c64b6c1d4d0d350bea62200933` | `https://github.com/b00t0x/WhateverXe-Graphics/releases/tag/v0.4.6` | **阶段 2 必需**。核显（Iris Xe）图形负载安装包：把修改过的 Intel 图形驱动装到 `/Library` 并重建 AuxKC，不改系统快照。未签名/未公证（系统设置 → 隐私与安全性 → “仍要打开”）。要求 macOS 26.7+（本教程目标 Tahoe 26.7.5；也支持 15.8.x）；不能与 WhateverGreen 共存；安装命令 `sudo installer -pkg .../WhateverXe-Graphics-0.4.6.pkg -target /`，装完重启。哈希与官方 `SHA256SUMS` 一致。 |
| `WhateverXe-Graphics-0.4.6.SHA256SUMS` | 181 | `06ac953fb88e078d856b1c44d5e998e78a2a4347c024855cffbdfe79a46734a0` | 同上（官方校验清单原件） | 官方发布页附带的 `SHA256SUMS`，内含 pkg 的哈希 `70d504…0933` 与 `AutoPkg-Assets.pkg` 的哈希；本文件夹未下载 AutoPkg-Assets（本教程不用 AutoPkg 自动安装）。 |
| `WhateverXe-Graphics-uninstall.sh` | 2,209 | `7fe12e97ea090a39fcae4ca1ed6be3871c1516125ce9c02913afb0a7431ff1d4` | `https://raw.githubusercontent.com/b00t0x/WhateverXe-Graphics/main/uninstall.sh` | **回退用**。官方独立清理脚本：删除 `/Library/Extensions` 里 `AppleIntelTGLCompat` 等 3 个 kext 和 `/Library/GPUBundles` 里对应 bundle，清理 FeatureFlags，重建 AuxKC 并 forget 安装收据。用法 `sudo bash WhateverXe-Graphics-uninstall.sh` 后重启（教程 §12.4）。 |
| `nullmoth-nvidia-3.4.1.tar.gz` | 189,804,043 | `10919508bb2e3927e638f90b7b9e95af4aff96107fbd0821dea4c68866d55e2e` | `https://github.com/nullmoth/nvidia-macos-driver/releases/tag/v3.4.1` | **阶段 4 方案 A 必需**。NullMoth NVIDIA 驱动 3.4.1 手动包。解压得 `pkgroot/`（含 `install.sh`、`uninstall.sh`、`SHA256SUMS` 逐文件清单、NVRM/NVAccel/NVRMFB/NVRMAGDC 等 kext 和 NVMTLDriver 等 Metal bundle）。步骤：`tar -xzf nullmoth-nvidia-3.4.1.tar.gz && cd pkgroot && shasum -a 256 -c SHA256SUMS && sudo ./install.sh`，重启；首次启动可能在 `PCI configuration end` 停约 1 分钟；进桌面后到 系统设置 → 隐私与安全性 允许扩展并再重启。哈希与官方 `SHA256SUMS.txt` 一致。 |
| `nullmoth-nvidia-3.4.1.SHA256SUMS.txt` | 2,032 | `c7e2d2d834f1d496538a9ef26916368b4d8a91e7ff342f1767847860e3f4a594` | 同上（官方 `SHA256SUMS.txt` 原件） | 列出了 v3.4.1 全部发布资产（主包、13 个 legacy 包、1401 dmg/zip 及签名）。本文件夹只下载了 macOS 用得到的文件，所以不要对整份清单 `shasum -c`（未下载的 legacy 行会报缺失）；核对主包一行：`shasum -a 256 nullmoth-nvidia-3.4.1.tar.gz` 应等于 `10919508…5e2e`。 |
| `1401-Mac-3.4.1.dmg` | 3,315,857 | `ab58ea9331c6aad342dfcce639b33cab374677f7767b297e5f4cf50713c76dbe` | 同上（release 资产 `1401-Mac-3.4.1.dmg`） | **阶段 4 方案 B（可选）**。NullMoth 的 1401 Mac 图形化 app：可安装/更新驱动、收集日志、写启动菜单安全入口（`1401: Remove NVIDIA driver` / `Start once without NVIDIA driver` 等）、可统一改 U 盘上的 OpenCore 配置。未公证时在 系统设置 → 隐私与安全性 → 仍要打开。**不要**在 app 里点“开启 Intel Xe 图形”，也不要点“关闭”：3.4.1 钉死 WhateverXe 0.8.7 + Graphics 0.4.6 + AMFIPass Mod（无 0.9.0、无 AMFIAnchor）；在本套件现有 EFI 上第 1 次“开启”只把 EFI 里的 0.9.0 换成 0.8.7（旧 kext 留在 `.WhateverXe-0.9.0.nullmoth-old`），第 2 次只装 Graphics 0.4.6；点“关闭”会直接跑作者卸载脚本重建 AuxKC，且不恢复 0.9.0（教程 §2.2、`未适配项-尝试记录.md` §2.13）。正常装驱动会加 `NMTrust.kext`、`HideAuxiliary=false`、两个 `NullMothSafe.efi` 启动菜单项/工具；在已装 WhateverXe-Graphics 的机器上实装会重建 AuxKC，可能撞 #649（先看教程 §8.2）。哈希与官方 `SHA256SUMS.txt` 一致。 |
| `1401-Mac-3.4.1.zip` | 2,857,366 | `3cde308cd6775bc636e959a364ba0a80c2c7967d72c503a3c7fa7dab10d3fbff` | 同上（release 资产 `1401-Mac-3.4.1.zip`） | 1401 Mac app 的 zip 版，内容与 dmg 相同，备用。 |
| `AMFIPass-v1.4.1-RELEASE.zip` | 191,154 | `07b266145906db41f4b13a7938fbb173ea28888cc1fa65f84417f8820adc961e` | `https://github.com/dortania/OpenCore-Legacy-Patcher/raw/main/payloads/Kexts/Acidanthera/AMFIPass-v1.4.1-RELEASE.zip` | 官方 AMFIPass 1.4.1 发布归档（`com.dhinakg.AMFIPass`）。**已经解包进 `EFI-NullMoth\OC\Kexts\AMFIPass.kext`**，正常流程无需再动；留底用于核对/重建 EFI。注意本文件夹**没有** `AMFIPass-v1.4.1-Mod-RELEASE.zip`（那是 1401 给 WhateverXe 0.8.7 用的改版，哈希 `71f41de4…56250`，本 EFI 不使用）。 |
| `WhateverXe-0.9.0-RELEASE.zip` | 2,332,586 | `cd360df8065b0a4a2ee360885f3b4eff20736e8a9a4dccc229e9bafc14c33e28` | `https://github.com/b00t0x/WhateverXe/releases`（0.9.0） | WhateverXe 0.9.0 官方归档（`org.b00t0x.WhateverXe`）。**已经解包进 `EFI\` 和 `EFI-NullMoth\`**，留底用于核对/重建 EFI。 |
| `ForbiddenItlwm-0.8.0-alpha.2-Tahoe.zip` | 16,068,186 | `7c50b2612448f011b51ac1bdccc149c731b49a45c36af2d30d20c57783e7757a` | `https://github.com/retropineaple/ForbiddenItlwm/releases/tag/v0.8.0-alpha.2` | **已经解包进两套 EFI**（`OC/Kexts/ForbiddenItlwm.kext`，0.8.0；Min–Max Kernel `25.0.0–25.99.99`）。Tahoe 版 AX201 Wi-Fi 驱动（原生菜单，无需 HeliPort）；release 说明新增 26.7.5 / 15.8.5 等支持（Tahoe 构建在 26.7.1 AX211 上测试过）。alpha 实验版；哈希与官方 `SHA256SUMS.txt` 一致，归档留底用于核对/重建 EFI。 |
| `BTLEAdvFixup-0.9.15-Tahoe.zip` | 36,607 | `bc47004756fb289946c460a5d3ee9dfbc0f8b10a484fc10c3b041ed849e6268c` | 同上 | **已经解包进两套 EFI**（`OC/Kexts/BTLEAdvFixup.kext`，0.9.15；Min–Max Kernel `25.0.0–25.99.99`）。Tahoe 版 BLE 广播修复 kext；哈希与官方 `SHA256SUMS.txt` 一致，归档留底用于核对/重建 EFI。 |
| `ForbiddenItlwm-0.8.0-alpha.2.SHA256SUMS.txt` | 814 | `f89d3958c2e53aff0ff9369daeecb6ec12ec8763137d5517cf1232d4625b2732` | 同上（release 的 `SHA256SUMS.txt` 原件） | 官方校验清单，列出该 release 各归档（含 Tahoe 构建）的 SHA-256；本地两个 Tahoe zip 均与之相符。 |
| `SimpleHDA-Tahoe-v1.0.3-RELEASE.zip` | 3,982,876 | `b7876d9dc18da056d9dd9467fc4a2efc6bc8b64daeccf6a023770096c0a8dc3e` | `https://github.com/laobamac/SimpleHDA/releases/download/v1.0.3/SimpleHDA-Tahoe-v1.0.3-RELEASE.zip`（release `v1.0.3`） | **已解包进路线一 EFI**（`EFI/OC/Kexts/SimpleHDA.kext`；Kernel→Add 条目 MinKernel `25.0.0`、Arch `Any`）；本 `EFI-NullMoth` 不含它（音频走 NMXAudio）。Tahoe 上恢复 AppleHDA 600.2 / DSP，与外部 AppleALC 协作（AppleALC 负责控制器/编解码器/layout/pin；`shdaid=X` > `alcid=X` > layout-id；`-shdaoff` 关闭；需 `DisableLinkeditJettison=True`，两套 EFI 本就为 True）。归档留底。未在真机验证（`verification.json` 的 `hardware_audio_verified=false`）。 |
| `IntelSSTDMIC-1.0.8-RELEASE.zip` | 734,629 | `dfd76204ff42e0d498dc8543c20b7c240f98a79bd2a57e9d21974b1c3d49432f` | `https://github.com/qqaoshi888/IntelSSTDMIC/releases/download/1.0.8/IntelSSTDMIC.kext.zip`（release `1.0.8`，2026-12-21 发布；哈希取自 GitHub API `digest`，与本地复算一致） | **已解包进路线一 EFI（2026-12-25 晚新增，未真机验证）**（`EFI/OC/Kexts/IntelSSTDMIC.kext`；Kernel→Add 第 12 条、boot-arg `-sstdmiclayout=1`）；本 `EFI-NullMoth` 不含它。Intel SST cAVS 内置数字麦克风（DMIC）kext（`com.labrouss.IntelSSTDMIC`）：通过 SimpleHDA + AppleHDA 的输入引擎驱动 `8086:A0C8` 上的 2 麦阵列（Tiger Lake 2 麦 layout 1；改 `-sstdmiclayout=3` 可试单声道混音）。上游在 Tahoe + SimpleHDA + AppleALC layout 13 的 Realtek 机型（X1 Carbon Gen 10）验证过，本机 CX11970 codec 未验证。说明见路线一指南 §5.12。归档留底。 |
| `tools\oc-postinstall-diag.sh` | 18,437 | `96ed25432b7717769fe5aa6a2764fa3289c66e393c17b395a85251fc7b4fc941` | 本教程编写（MIT） | **只读诊断脚本**：在 macOS 上 `bash oc-postinstall-diag.sh`，一次收集触控板完整驱动链与 BusConfig（SS_HCNT/SS_LCNT/FS_HCNT/FS_LCNT/SDA_HOLD）、显示/刷新率、核显与 Metal、音频（含 `IntelSSTDMIC` 内麦 kext 的 `ioreg` 状态与 HDEF layout）、蓝牙/Wi-Fi、NVRAM boot-args、Kext 加载、USB 与指纹设备（Goodix 27C6:581A）、温控（`ZTHM`/`ZTH2` 设备、`pmset -g therm/thermlog`、`lowpowermode`、`xcpm/hwp`、SMCProcessor 键）等状态并写到 `~/Desktop/oc-postinstall-report-<时间>.txt`（路线一指南 §5.4、§5.6、§5.10–§5.12）。已做 `bash -n` 语法检查与本地模拟测试。 |
| `tools\hidpi-override.sh` | 14,145 | `a56bd39254a30854d129eb04519750074ca26bac5c375609ef00b06933f83bce` | 本教程编写（MIT） | **HiDPI override 脚本**：`dry-run` / `apply` / `restore` / `show`，为内屏 BOE `0x09E5:0x0A92` 生成 `/Library/Displays/Contents/Resources/Overrides/DisplayVendorID-9e5/DisplayProductID-a92`；支持 `--looks`（1024x640、1280x800、1440x900、1600x1000、1680x1050、1920x1200）、`--tahoe-flags`、`--legacy12`；`apply` 前自动备份已有文件到 `/Library/Displays/HiDPIOverrideBackups/`（路线一指南 §5.5）。已做 `bash -n` 语法检查与本地模拟测试。 |

**macOS 侧会用到但不在 `软件\` 里的**：
- macOS Tahoe 26.7.5 恢复镜像：`D:\Desktop\黑苹果\macOS-Tahoe-26.7.5-Recovery\BaseSystem.dmg`（960,530,321 字节，SHA-256 `edddd0d5…a62fe18e`）与 `BaseSystem.chunklist`（3,604 字节，SHA-256 `06f7c498…46b711f9`）。由 Apple `osrecovery`（AP `140-93589`，board-id `Mac-5F9802EFE386AA28`）获取，对应 macOS 26.7.5（25G450），已按 Apple chunklist 校验 92 个分块全部一致。旧的 Sequoia 15.8.5 镜像仍留在 `macOS-Sequoia-15.8-Recovery\`，仅作回退/对照。
- 两套 EFI：`D:\Desktop\黑苹果\EFI\`（路线一，98 个文件 48,806,113 字节；`config.plist` SHA-256 `03675223…8ac6d562`）与 `D:\Desktop\黑苹果\EFI-NullMoth\`（本实验，96 个文件 39,459,543 字节；`config.plist` SHA-256 `fb6f977d…b548c137`），都在 `D:\Desktop\黑苹果\` 下，均已按 Tahoe 26.7.5 更新并在 2026-12-24 做基础适配（路线一含 SimpleHDA、两套均尝试改 VoodooI2C TGL-LP 计时并提示可能被 ACPI SSCN/FMCN 覆盖、禁用 IntelBTPatcher + `-btleadv`、`prev-lang:kbd` 加入 Delete、`DevirtualiseMmio=False` 等；详见两份使用说明）；2026-12-25 两套又同步加入自制 `SSDT-PL1.aml` 与 `SSDT-PL2.aml`（仅 Darwin 下把 CPU PL1 限到 25 W、PL2 限到 35 W，按 `\PWRU` 动态换算、只降不抬；备选 PL1 15/20/25/30/35 W、PL2 25/30/35/40/45/50 W；源码、测试与 OEM 全表在 `D:\Desktop\黑苹果\温控\`）。回退备份在 `D:\Desktop\黑苹果\回退备份-20261224\`、`D:\Desktop\黑苹果\回退备份-20261225-温控\`、`D:\Desktop\黑苹果\回退备份-20261225-温控-PL2\` 与 `D:\Desktop\黑苹果\回退备份-20261225-未适配尝试\`。2026-12-25 晚路线一又加入 `IntelSSTDMIC.kext` 与 boot-arg `-sstdmiclayout=1`（内置 DMIC 麦克风，未验证；`EFI-NullMoth` 未动），并更新了 `oc-postinstall-diag.sh`（加 `IntelSSTDMIC` 诊断段）；逐项尝试记录见 `D:\Desktop\黑苹果\未适配项-尝试记录.md`。
- macOS 自带工具：终端、磁盘工具、Safari、访达、`shasum`、`kmutil`、`system_profiler`、`ioreg`、`log`、`tar`、`plutil`、`pmset`、`nvram`、`csrutil`、`PlistBuddy` 等，无需下载。

---

## 3. `Windows\` 文件详解

| 文件 | 大小（字节） | SHA-256 | 来源 | 说明与用法 |
|---|---|---|---|---|
| `verify-sha256.ps1` | 2,933 | `03350139eeca6635da7cdbc2d89babf26e06e5c341d746c24068cdae5b8f864f` | 本教程编写（PowerShell 5.1+，纯读取+哈希，不改文件） | 校验脚本。单文件（阶段 1 的 U 盘，`-Expected` 必须写完整 64 位十六进制，不能用省略号）：`powershell -ExecutionPolicy Bypass -File "D:\Desktop\黑苹果\软件\Windows\verify-sha256.ps1" -File "K:\EFI\OC\config.plist" -Expected 036752238a72fb3934bd37e1d89996dc3ce8627c10de295baed8c6798ac6d562`；阶段 3 切换成 `EFI-NullMoth` 后同一文件应为 `-Expected fb6f977d7c338ad7b344cd4ffa775d400f85945cbabafec1eec46ef1b548c137`。整份清单：`... -Manifest "D:\Desktop\黑苹果\软件\SHA256SUMS.txt" -BaseDir "K:\软件"`。若执行策略限制，用 `-ExecutionPolicy Bypass` 只对本次生效。 |
| `make-macos-usb.ps1` | 12,508 | `4cfdb1324c99c74f5fb8fb40d371fb4a88ec553f756325a741b03e84df95ad9b` | 本教程编写（PowerShell 5.1+；纯文本脚本，只写可移动 FAT32 U 盘，不格式化） | **可选：一键复制脚本**（教程 §5.4.2）。在 U 盘已按 §5.3 格成 FAT32 后运行：`powershell -ExecutionPolicy Bypass -File "D:\Desktop\黑苹果\软件\Windows\make-macos-usb.ps1" -Drive K`。先检查 `K:` 是可移动 FAT32 盘、空间足够、源文件齐全且 `BaseSystem.dmg` 哈希正确，再把 `EFI\`、`com.apple.recovery.boot\`、`软件\` 复制到 U 盘根目录并**逐文件复算 SHA-256（源 vs U 盘）**；U 盘上已有同名文件夹时默认拒绝（避免残留旧文件），`-Force` 才会先删后拷（`-SkipSoftware` 时只检查/删除 `EFI\` 与 `com.apple.recovery.boot\`，不碰 U 盘上已有的 `软件\`）；`-SkipSoftware` 跳过 `软件\`；`-SourceRoot` 可在脚本被移动后手工指定源目录。它**不会**格式化、分区或改内置硬盘。 |
| `rufus-4.16p.exe` | 1,985,016 | `8351a56c134aa6dd26a930d702cc3fd57f11ef90b17e55a8de960d5a73d46cfc` | `https://github.com/pbatard/rufus/releases/tag/v4.16`（2026-11-17 发布，资产 `rufus-4.16p.exe`；哈希取自 GitHub API `digest`，与 `rufus-4.16.exe` 相同） | **可选：U 盘格式化工具**（教程 §5.3 方式 B）。Rufus 4.16 便携版（文件名带 p，免安装、不写注册表），只用来把 U 盘格式化为 **GPT + FAT32**：引导类型选“非引导（Non bootable）”，分区类型 GPT，目标系统 UEFI（非 CSM），文件系统 FAT32，卷标 `MACUSB`。**不要**用它把 `BaseSystem.dmg` 当 ISO 烧录（本教程的恢复镜像必须作为文件放在 `com.apple.recovery.boot\` 里）。 |
| `ocvalidate.exe` | 633,979 | `f459053cefdf1b2ff8c1d74d61d9dc5bb30ce72a4fcbf15bb29333e77d8d045f` | 从 `OpenCore-1.0.8-RELEASE.zip`（官方 OpenCorePkg 1.0.8）提取 | OpenCore 官方配置校验器，只读校验 `config.plist` 的 XML/键值合法性。用法：`"D:\Desktop\黑苹果\软件\Windows\ocvalidate.exe" "K:\EFI\OC\config.plist"`，期望输出 `No issues found.`。注意它只查格式/组合，不保证启动成功。 |
| `7z2606-x64.exe` | 1,659,704 | `9b697f65ecc2d9b0152f5ee96d72dde522a7827690349d9307935dacf40f42ec` | 7-Zip 26.06 官方 x64 安装包（`https://www.7-zip.org/download.html` → GitHub `ip7z/7zip` release 26.06） | **可选**。在 Windows 上解压 `.tar.gz`、浏览 `.pkg`/`.zip` 内容。不装也不影响教程主体（macOS 自带 `tar`、Windows 资源管理器能解压 `.zip`）。哈希取自 GitHub release asset 的 `digest`。 |
| `DiskGenius_6.3.0.1909_x64.zip` | 53,656,589 | `7b86a1852e109703dc74b13066a1ce7b42a6182d0264eecfe77d27e7ab61064f` | DiskGenius 中文官网 `https://www.diskgenius.cn/download.php` → 直接下载链接 `https://download_cn.eassos.com/DG6301909_x64.zip`（文件时间 2026-12-03） | **可选：U 盘分区/格式化工具**（教程 §5.3 方式 C）。解压得到 `DiskGenius\` 文件夹（`DiskGenius.exe` 等），免费版功能足够“删除 U 盘分区→新建 FAT32 分区→格式化→指派盘符”。仅当 U 盘 > 32 GB、Windows 资源管理器和 `diskpart` 不方便时用。官网页面未提供哈希，本表哈希是我们下载后计算的。 |
| `OpenCore-1.0.8-RELEASE.zip` | 10,544,084 | `2011e8b7216ecb2645d97ea710df965947edd406846e92050b9bc4190be6d27b` | `https://github.com/acidanthera/OpenCorePkg/releases/tag/1.0.8`（2026-09-27） | **参考/工具**。含 OpenCore 1.0.8 的 `EFI` 模板、`Utilities/ocvalidate`（本目录 `ocvalidate.exe` 即取自此处）、`Utilities/macrecovery`（`macrecovery.py` + `boards.json`，恢复镜像下载工具）等。两套 EFI 已单独交付，不是从这里直接拷的。本目录的 `ocvalidate.exe` 就是该包 `Utilities/ocvalidate/ocvalidate.exe`。 |
| `ProperTree-master.zip` | 546,288 | `eaffdf6524daf09f674f4f0e577065ff2175875ad381e068a889d6c8c744741a` | GitHub `corpnewt/ProperTree` 仓库 master 快照（codeload 打包，2026-12-24 下载） | **可选**。解压后运行 `ProperTree.bat`（需要系统已装 Python 3 和 tkinter）。图形化编辑 `config.plist` 并保存后自动做 plist 校验。没有 Python 就用记事本 + `ocvalidate.exe`（教程 §11.6）。 |
| `1401-Windows-3.4.1.zip` | 216,637,407 | `b7d029afd41fb7f82e1b1310b664053f8a77145c6bdc636b27018f4adc4f7045` | `https://github.com/nullmoth/1401/releases/tag/v3.4.1`（release 资产 `1401-Windows-3.4.1.zip`） | **可选：图形化制作 macOS 安装盘（方法二，教程 §5.9）**，本教程手工流程不用。1401 的 Windows 版（与 1401-Mac 同项目、不同仓库）。ZIP 顶层为 `1401\` 文件夹（内含 `1401.exe`、`NullMoth\` 下的 `1401-Mac-3.4.1.zip` 与驱动包、`engine\` 等 835 个条目；已通过 ZIP 完整性检查）；请整体解压、保持 `1401` 文件夹完整，以管理员运行 `1401.exe` → Check this PC → Build the Mac setup → Your BIOS steps → Create the macOS stick（需 ≥ 4 GB U 盘与联网）。它基于 OpCore-Simplify 生成**它自己的** OpenCore 配置（不包含本教程的 WhateverXe/EFI-NullMoth 配置），不要把二者混用或互相覆盖。**2026-12-25 只读评估**：它的 9A49 路径无条件钉死 WhateverXe 0.8.7 + AMFIPass Mod（无 AMFIAnchor、不取 SimpleHDA），`nvfb=1` 时 BIOS 指引要求 Above 4G + Resizable BAR；`Check this PC` 是只读本地扫描（扫描不上传；只记录活动显示路径，不判断 MUX/未插端口）；`Create the macOS stick` 只写入选中的 USB 盘并会清空它。它不是本套件 EFI 的升级，仅可当独立备选（详见 `未适配项-尝试记录.md` §2.13）。 |
| `1401-Windows-3.4.1.SHA256SUMS.txt` | 89 | `84fb41e4a9854c1b3bc3effb2a5dd524e26a3f53b79718abe426b7a58da4378b` | 同上 release 的 `SHA256SUMS.txt` 原件 | 官方校验值（仅一行，对应 `1401-Windows-3.4.1.zip`）。 |

**Windows 自带、无需下载的工具**：资源管理器（复制/改名/格式化 U 盘为 FAT32，≤32 GB）、`diskpart`（命令行建分区，适合任意容量）、磁盘管理（压缩卷/新建简单卷）、`certutil`（算 SHA-256）、记事本（改 `config.plist`）、PowerShell（运行 `verify-sha256.ps1`、`make-macos-usb.ps1`、`manage-bde`）、`bcdboot`/启动修复（一般用不到）。
**不需要的**：balenaEtcher、VMware/Parallels 等虚拟机、额外 kext、Python（除非用 ProperTree）等，本教程都不需要。Rufus、DiskGenius、`diskpart`、资源管理器只是 U 盘格式化的几种可选方式，任选其一即可。

---

## 4. 怎么核对哈希

### Windows

单个文件（`certutil` 输出带空格，比较时忽略空格和大小写）：
```powershell
certutil -hashfile "D:\Desktop\黑苹果\软件\macOS\WhateverXe-Graphics-0.4.6.pkg" SHA256
```
用附带的脚本一次校验全部（在 `D:\Desktop\黑苹果\软件\` 下运行，路径写成绝对路径）：
```powershell
powershell -ExecutionPolicy Bypass -File "D:\Desktop\黑苹果\软件\Windows\verify-sha256.ps1" -Manifest "D:\Desktop\黑苹果\软件\SHA256SUMS.txt" -BaseDir "D:\Desktop\黑苹果\软件"
```
期望最后一行为 `Summary: OK=26 MISMATCH=0 MISSING=0`（共 26 个文件：`macOS\` 16 个（含 `tools\` 2 个）+ `Windows\` 10 个；README 与 SHA256SUMS 本身不在清单内）。

### macOS

把 `软件` 文件夹拷到 U 盘后，可以直接在 U 盘上校验（卷标按你实际的来，例 `MACUSB`）：
```bash
cd "/Volumes/MACUSB/软件"
shasum -a 256 -c SHA256SUMS.txt
```
每一行应显示 `OK`。如果已复制到 `~/Downloads/macOS`，就只核对用到的几个文件：
```bash
cd ~/Downloads/macOS
shasum -a 256 WhateverXe-Graphics-0.4.6.pkg nullmoth-nvidia-3.4.1.tar.gz 1401-Mac-3.4.1.dmg WhateverXe-Graphics-uninstall.sh
```

> `SHA256SUMS.txt` 格式：每行 `<64位十六进制>  <相对本文件夹的路径>`（两个空格，GNU sha256sum / macOS shasum / 本目录 `verify-sha256.ps1` 都能读），路径分隔符统一用 `/`，仅包含 `macOS\` 与 `Windows\` 下的文件，不含 `README-软件清单.md` 与 `SHA256SUMS.txt` 自身。
>
> 生成后已用两种方式实测通过：在 `D:\Desktop\黑苹果\软件\` 下运行 `powershell -ExecutionPolicy Bypass -File ".\Windows\verify-sha256.ps1" -Manifest ".\SHA256SUMS.txt" -BaseDir .` 输出 `Summary: OK=26 MISMATCH=0 MISSING=0`；Git Bash 下 `sha256sum -c SHA256SUMS.txt` 26 行全部 `OK`。

---

## 5. 原始下载地址汇总

| 项目 | 地址 |
|---|---|
| WhateverXe Graphics 0.4.6 | https://github.com/b00t0x/WhateverXe-Graphics/releases/tag/v0.4.6 |
| WhateverXe 0.9.0 | https://github.com/b00t0x/WhateverXe/releases |
| ForbiddenItlwm 0.8.0-alpha.2（Tahoe 构建：AX201 Wi-Fi + BTLEAdvFixup 0.9.15） | https://github.com/retropineaple/ForbiddenItlwm/releases/tag/v0.8.0-alpha.2 |
| NullMoth NVIDIA driver 3.4.1（含 1401-Mac） | https://github.com/nullmoth/nvidia-macos-driver/releases/tag/v3.4.1 |
| Rufus 4.16（便携版） | https://github.com/pbatard/rufus/releases/tag/v4.16 |
| 1401 Windows 3.4.1 | https://github.com/nullmoth/1401/releases/tag/v3.4.1 |
| AMFIPass 1.4.1（官方） | https://github.com/dortania/OpenCore-Legacy-Patcher/raw/main/payloads/Kexts/Acidanthera/AMFIPass-v1.4.1-RELEASE.zip |
| SimpleHDA 1.0.3（Tahoe 归档） | https://github.com/laobamac/SimpleHDA/releases/tag/v1.0.3 （https://github.com/laobamac/SimpleHDA/releases/download/v1.0.3/SimpleHDA-Tahoe-v1.0.3-RELEASE.zip） |
| IntelSSTDMIC 1.0.8（内麦 DMIC kext，直链 `IntelSSTDMIC.kext.zip`） | https://github.com/qqaoshi888/IntelSSTDMIC/releases/tag/1.0.8 （https://github.com/qqaoshi888/IntelSSTDMIC/releases/download/1.0.8/IntelSSTDMIC.kext.zip） |
| OpenCore 1.0.8 | https://github.com/acidanthera/OpenCorePkg/releases/tag/1.0.8 |
| 7-Zip 26.06 | https://www.7-zip.org/download.html （release: https://github.com/ip7z/7zip/releases/tag/26.06） |
| DiskGenius 官网下载 | https://www.diskgenius.cn/download.php （直链 https://download_cn.eassos.com/DG6301909_x64.zip） |
| ProperTree | https://github.com/corpnewt/ProperTree |
| Apple 恢复镜像（已单独下载并校验） | macOS Tahoe 26.7.5（25G450）：由 Apple `osrecovery` AP `140-93589`（board-id `Mac-5F9802EFE386AA28`，`os=latest`）获取，见 `..\EFI-NullMoth-使用说明.md` §3.2；旧 Sequoia 15.8.5（AP `093-10615`，`Mac-AA95B1DDAB278B95`）仍保留作回退 |

下载日期：2026-12-24（`SimpleHDA-Tahoe-v1.0.3-RELEASE.zip` 与 `macOS\tools\` 的 2 个脚本为 2026-12-24 补充）。所有哈希在下载完成后已复算并与官方清单/GitHub API `digest` 对照（无独立官方哈希的 SimpleHDA、DiskGenius、ProperTree 快照、本教程编写的 `verify-sha256.ps1`/`make-macos-usb.ps1`/2 个 tools 脚本，以及从 `OpenCore-1.0.8-RELEASE.zip` 提取的 `ocvalidate.exe` 除外，已在表中注明）。2026-12-25 的温控改动（两套 EFI 的 `SSDT-PL1*.aml`/`SSDT-PL2*.aml` 与 `config.plist`、`tools\oc-postinstall-diag.sh` 的温控段）未新增受校验的软件文件，只更新了 `tools\oc-postinstall-diag.sh` 的哈希。2026-12-25 晚的未适配项尝试新增受校验文件 `macOS\IntelSSTDMIC-1.0.8-RELEASE.zip`（`macOS\` 15→16 个、受校验文件 25→26），并再次更新 `tools\oc-postinstall-diag.sh` 的哈希（加 `IntelSSTDMIC` 诊断段）。同轮还修正了 `Windows\make-macos-usb.ps1` 内嵌的路线一 config 期望哈希：原值 `cce64245…` 停在无温控时期，脚本会对当前交付版 `config.plist` 误报 WARNING；现改为 `03675223…8ac6d562`（逻辑未改，只改该字符串常量，哈希 `9d9368dd…` → `4cfdb132…`）。
