# 小米笔记本 Pro 14（TIMI A34R）macOS Tahoe 26.7.5 OpenCore 套件

> 机型：TIMI A34R（Mi Laptop 家族；i7-11390H / 16 GB DDR4 / Iris Xe / NVIDIA MX450 2 GB / KIOXIA 512 GB NVMe / BOE NE140QDM-NX2 2560×1600@120 Hz / ELAN230D 触控板 / Intel AX201）
> 目标系统：**macOS Tahoe 26.7.5（25G450，Darwin 25.x）**
> 状态：**安装前准备套件 + 详细文档；尚未在真机上安装验证**（更新至 2026-12-27）。
> **2026-12-27 新增「装机专用离线 EFI」路线**：`EFI-Install/` + `装机专用EFI-安装指南.md` + `装机专用工具/` —— 专为**纯 Windows 环境下离线安装 macOS Tahoe 26.7.5、保住 Windows 双系统分区、并且进系统即可用 Wi-Fi 上网**打造：内置精简 ACPI + USB 端口映射 `USBMap-Install.kext` + Tahoe 原生 Wi-Fi 菜单驱动 `ForbiddenItlwm`（AX201 直连、**无需 HeliPort**），配套官方 `InstallAssistant.pkg` 只读校验与 U 盘复制校验工具。路线二（NullMoth）为实验性质，驱动 3.4.1 对 Turing / MX450（1F97）仍标注 Pending；MX450 无头补丁与教程见下文专题（**尚未在真机编译安装验证**）。

## 两条路线

| 路线 | 目录 | 说明 |
|---|---|---|
| **路线一（先装这个）** | `EFI/` | 只用 Iris Xe（WhateverXe 0.9.0 + AMFIAnchor + SimpleHDA + IntelSSTDMIC 内麦尝试等）；安装阶段跑在固件帧缓冲上，进系统后再装 WhateverXe Graphics 0.4.6 开启 Metal |
| **路线二（实验，不保证成功）** | `EFI-NullMoth/` | 核显 + NullMoth NVIDIA 3.4.1（`nvfb=1`、`AMFIPass` 1.4.1），目标是让 MX450 作为第二块 Metal 设备；Turing 支持未验证。`#649` 的 AuxKC 报错经复核主要是手动命令带 `-L` 所致，但无头 `NVRMFB` 在 `getDisplays: none` 时早退仍需补丁处理（见下方 MX450 专题） |
| **装机专用离线装机 EFI（2026-12-27 新增，推荐首次装系统用）** | `EFI-Install/` | OpenCore 1.0.8 独立最小配置：精简 ACPI、自制端口映射 `USBMap-Install.kext`、PS/2 键盘、基础帧缓冲输出（无 Metal 加速属预期），并预装 **`ForbiddenItlwm` 0.8.0-alpha.2（Tahoe 原生 Wi-Fi 菜单，支持 AX201 `8086:A0F0`）**，装完进 OOBE/桌面直接连 Wi-Fi。全程离线安装（不进精简 Recovery 的联网“重新安装”），严格保护 Windows 分区。详细步骤必读 `装机专用EFI-安装指南.md` |

> 不要把 `EFI-NullMoth/` 当成 MX450 一定能用的路线：`nullmoth/1401` 评估、社区先例与复核见 `未适配项-尝试记录.md` 与 `MX450-NullMoth-魔改可行性研究.md`。

### 2026-12-26 必读勘误与 MX450 无头补丁专题

- **OpenCore 1.0.5 按 `Space` 只是显示隐藏的辅助条目，不能修改 `boot-args`**（且本机两套 `config.plist` 的 `NVRAM.Delete` 都含 `boot-args`，`sudo nvram boot-args=...` 下次开机会被覆盖）。临时关闭整套 N 卡驱动请用 `nvcard.sh off`（写 `nullmoth-remove`）或在 Windows 改 U 盘 `config.plist` 加 ` -nvoff`。
- **路线一 `EFI` 里的 `disable-gpu=01000000` 拦不住 `NVRM` 主 kext**：该属性由 WhateverGreen 调 Lilu `processSwitchOff()` 生效，本机路线一未加载 WhateverGreen。一旦 `NVRM` 装进 `/Library/Extensions`，切回路线一 EFI 它仍会去跑（只是 `NVRMFB`/`NVAccel` 因缺 `nvfb=1`/`nvaccel=1` 不启动）。
- **路线一 `csr-active-config=0x0803` 不含 `0x40`（`CSR_ALLOW_UNRESTRICTED_NVRAM`）**，在路线一里 `nvram` 命令写删可能被 SIP 拒绝；写 `nullmoth-remove` 建议在 `EFI-NullMoth`（`0x0A43`）下先执行好再切 EFI。

## 文档导航

| 文件 | 内容 |
|---|---|
| `装机专用EFI-安装指南.md` | **2026-12-27 新增｜装机专用 EFI 与纯离线安装主指南（保 Windows 双系统 + 进系统即联网）**：BitLocker/快速启动处理、D: 压缩留出未分配空间、官方 `InstallAssistant.pkg` 下载与校验、U 盘制作与哈希复制、Recovery 终端离线安装（`installer -pkg` + `startosinstall --volume`）、OOBE 直接连 Wi-Fi、Wi-Fi 排障与保底联网（`-itlwmnowpa3` / iPhone USB 热点 / RTL8153 网卡 / `itlwm`+HeliPort）、装后 NVRAM 清理与内置 ESP 迁移 |
| `装机专用工具/` | **2026-12-27 新增**：`Copy-InstallEFI.ps1`（默认 dry-run，拒绝 C:/D:、拒绝内置 ESP、复制后按 43 文件 SHA-256 清单逐个校验）+ `Verify-InstallAssistantPkg.py`（纯标准库只读校验 18,389,700,804 B 官方包大小、XAR TOC 官方 SHA-1 与 Apple CNKL 分块表，支持 `--deep` 全分块哈希）+ 官方 `InstallAssistant.pkg.integrityDataV1` 校验表 |
| `EFI-Install/` | **2026-12-27 新增**：装机专用 OpenCore 1.0.8 目录（含 `SHA256SUMS.txt` 43 项逐文件校验；`ocvalidate` 通过；`config.plist` 已随机生成独立序列号/UUID/ROM） |
| `EFI-使用说明.md` | **路线一主指南**：硬件与 EFI 结构、安装前准备、U 盘制作、首次引导与安装、WhateverXe Graphics、触控板/显示/HiDPI/音频/内麦/温控/指纹、排障、回退与校验。先读 §3–§4。 |
| `EFI-NullMoth-使用说明.md` | **路线二/实验路线教程**：从零制作系统盘、切换 `EFI-NullMoth`、安装 NullMoth NVIDIA 驱动、验证、安全入口、回退与 1401 使用边界 |
| `未适配项-尝试记录.md` | 尚未适配项的逐项尝试、失败原因、上游证据与 `nullmoth/1401` 项目复核（含 #649 源码级复核、CHECK=1、Xe 开关等，已更新至 2026-12-26） |
| `MX450-NullMoth-魔改可行性研究.md` | **MX450 / NullMoth v3.4.1 源码级研究报告**：逐行核对 `NVRMFB` 无头早退、boot hold/启动守卫机制、`NVMTLDevice.m` 访问控制、`disable-gpu` 真实机制与补丁原理（2026-12-26 新增） |
| `MX450-补丁与上手教程.md` | **MX450 无头 Metal 分阶段实操手册**：从零备份、U 盘双路线、核显 Metal 硬门禁、AuxKC 预演与双安装器接力、离线编译补丁版 `NVRMFB`、逐条验收清单、NMTrust 进阶与救砖 FAQ（2026-12-26 新增） |
| `MX450-补丁包/` | 拿来即用的补丁文件（`0001-nvrmfb-headless-n0.patch`）、预打补丁完整源码 `nvrm-fb.cpp`、离线一键编译脚本与 4 个工具脚本（`auxkc_dryrun.sh` / `check_system_state.sh` / `nvcard.sh` / `nmtrust_amfi.sh`），含包内 `SHA256SUMS.txt`（2026-12-26 新增） |
| `MX450-离线源码与固件/` | 仓库内包含 `SHA256SUMS.txt`、说明与 `fetch_offline_files.sh`（一键从官方 URL 下载并校验 4 个离线归档，自动复用仓库已有的 190 MB 驱动包）；4 个大文件本体不入库（见「未包含 / 隐私说明」） |
| `本机配置报告.md` | 本机完整配置报告摘要（硬件、固件、网络、电池、系统环境等；**已脱敏**，见“未包含 / 隐私说明”） |
| `本机配置详细数据.md` | 硬件采集原始整理稿与交叉核验（更详细；**已脱敏**） |
| `温控/` | 自制 SSDT-PL1/PL2 源码与测试、OEM ACPI 全表、只读 EC RAM dump 工具（`EC-dump/`）、温控说明 |
| `软件/` | 全部下载好的工具与驱动包（清单、来源与哈希见 `软件/README-软件清单.md` 与 `软件/SHA256SUMS.txt`） |
| `回退备份-20261224/`、`回退备份-20261225-温控/`、`回退备份-20261225-温控-PL2/`、`回退备份-20261225-未适配尝试/` | 各次改动前的关键文件与回退说明 |
| `EFI-NullMoth-SHA256.txt` | `EFI-NullMoth/` 全目录逐文件校验清单 |

> 文档中出现的 `D:\Desktop\黑苹果\` 是作者本地目录名；克隆到其他位置后，把它当作仓库根目录即可。

## 想试 MX450 无头 Metal（2026-12-26 新增）

1. **必须先确认路线一核显已正常驱动并有 Metal**（WhateverXe + WhateverXe Graphics 0.4.6），这是 `NVAccel` 放行的硬前提。
2. **先读** `MX450-补丁与上手教程.md`（或先看 `MX450-补丁包/README.md` 的 10 条避坑规则），不要直接拿 `EFI-NullMoth` 硬装。
3. **准备离线 4 文件**（在仓库根目录执行，脚本会下载官方归档并逐个核对 SHA-256；总下载约 580 MB）：
   ```bash
   bash MX450-离线源码与固件/fetch_offline_files.sh
   ```
   然后按教程 §3 把 `MX450-离线源码与固件/` 与 `MX450-补丁包/` 拷到 U 盘（或直接在本机 macOS 下指 `--offline` 到该目录）。
4. **在 macOS 下编译并安装补丁版 `NVRMFB`**（普通用户跑编译，脚本内部自动处理 sudo 安装；需完整 Xcode 或实测可用的工具链，详见教程 §5）：
   ```bash
   bash ~/MX450-补丁包/scripts/build_nvrmfb_offline.sh \
     --offline "$HOME/NullMothWork" --work "$HOME/NullMothBuild"
   bash "$HOME/NullMothBuild"/stage-*/run_patched_install.sh
   ```
5. **装后验收与状态收集**：按教程验收表核对日志；或运行 `sudo bash MX450-补丁包/scripts/check_system_state.sh` 生成 11 节诊断报告。

## 快速开始（装机专用离线 EFI：EFI-Install，进系统即有 Wi-Fi）

> 完整细节、安全红线（保 Windows 分区）和排错表请先通读 **`装机专用EFI-安装指南.md`**，下面只是路径概览。

1. **准备**：备份资料；管理员 PowerShell 查 `manage-bde -status`（开着 BitLocker 先备份 48 位密钥并暂停保护）；关闭 Windows 快速启动；在磁盘管理里对 `D:` 右键“压缩卷”压出 **100 GiB**（`102400` MB）**未分配空间**（不要格式化！）；备好一个 **USB 鼠标**。
2. **下载并校验官方安装包**（18,389,700,804 B，下载到 `D:\Download`）：
   ```powershell
   python -I -X utf8 装机专用工具\Verify-InstallAssistantPkg.py --pkg D:\Download\InstallAssistant.pkg --deep
   ```
   看到 `RESULT: PASS` 再继续。
3. **做 U 盘并复制 EFI**（U 盘 1 FAT32 放 EFI + Recovery，U 盘 2 exFAT 放 `InstallAssistant.pkg`；具体分区见指南 §5，只有两个 16 GB U 盘时见 §5.5）：
   ```powershell
   cd 装机专用工具
   powershell -NoProfile -ExecutionPolicy Bypass -File .\Copy-InstallEFI.ps1 -TargetDrive E: -WithRecovery -WhatIf
   powershell -NoProfile -ExecutionPolicy Bypass -File .\Copy-InstallEFI.ps1 -TargetDrive E: -WithRecovery -Run
   ```

   > **注意：仓库不包含 `macOS-Tahoe-26.7.5-Recovery/`**（约 1 GB，见下文「未包含 / 隐私说明」）。从 GitHub 克隆后请先按下文「快速开始（路线一）」第 3 步用 OpenCore 官方 `macrecovery` 下载 `BaseSystem.dmg`（960,530,321 B）与 `BaseSystem.chunklist`（3,604 B），放到仓库根目录的 `macOS-Tahoe-26.7.5-Recovery/` 下（或用 `-RecoverySource <目录>` 指定路径），再运行上面的 `-WithRecovery` 命令；否则脚本会在检查 Recovery 文件时直接报错退出（`-WhatIf` dry-run 也会检查）。只复制 EFI、不要 Recovery 时，去掉 `-WithRecovery` 即可。

   > **只有两个 16 GB U 盘？** `InstallAssistant.pkg`（18.39 GB）放不进 16 GB U 盘（实际可用约 14.9 GB）。见指南 **§5.5**：U 盘 1 照常做 EFI + Recovery（16 GB 足够），把 `D:` 压缩 `122880` MB（120 GiB），其中 20 GiB 新建临时 exFAT 分区（卷标 `NMINSTALL`，例如盘符 `E:`）放 pkg，剩余 100 GiB 未分配留给 `MacintoshHD`；装完回 Windows 删除该临时分区并把空间扩展回 `D:`。

4. **引导与离线安装**：`F12` 选 U 盘 OpenCore → 选 `macOS Base System` / Recovery → **只点 `Utilities → Terminal`**（**绝不点“Reinstall macOS”在线重装**）→ 手动 `diskutil mount` exFAT 分区 → 在未分配空间建 APFS `MacintoshHD`（§5.1 在 `D:` 后；§5.5 在临时 `NMINSTALL` 分区后）→ 按指南 §8 执行 `/usr/sbin/installer -pkg` 与 `startosinstall --agreetolicense --volume "$TARGET" --nointeraction`（**严禁加 `--eraseinstall`**）。
5. **重启进系统并联网**：后续每次重启继续 `F12` 选 U 盘 OpenCore，中期选内置盘 Preboot 上的 `macOS Install`，最后选 `MacintoshHD` 进入 OOBE；**在 OOBE 的 Wi-Fi 页面直接选家里 Wi-Fi 输密码联网**（Wi-Fi 驱动已内置，原生菜单无需 HeliPort；连不上时按指南 §10 / §11.3 处理），Apple ID 选“稍后设置”，创建本地账户即可上网。装完按指南 §11 清理临时 NVRAM 开关并安全迁入内置 ESP（绝不动 `EFI\Microsoft`）。

## 快速开始（路线一）

1. **先读** `EFI-使用说明.md` §3（备份/分区/BIOS）与 §4（首次引导与安装）。
2. 准备：≥16 GB U 盘、**一个 USB 有线鼠标或 2.4G 无线鼠标**（OpenCore 菜单用键盘即可，但安装器/磁盘工具/首次设置更依赖鼠标；内置触控板适配尚未真机验证）、Windows 电脑。
3. **恢复镜像不在本仓库**（约 1.8 GB，超出 GitHub 常规仓库范围；Apple 版权内容也不便再分发）。按 `EFI-使用说明.md` §3.3 方法 B 自行用 OpenCore 官方 `macrecovery` 获取：
   - 目标：macOS Tahoe 26.7.5（25G450），`board-id = Mac-5F9802EFE386AA28`
   - 期望 `BaseSystem.dmg`：960,530,321 字节，SHA-256 `edddd0d5869caaa12e29e6996a04f11590280580976a119dbd42c24fa62fe18e`
   - 把 `BaseSystem.dmg` + `BaseSystem.chunklist` 放进 U 盘根目录 `com.apple.recovery.boot\`
4. 把本仓库的 `EFI/`、`com.apple.recovery.boot/`、`软件/` 复制到 U 盘根目录（`软件/Windows/make-macos-usb.ps1` 可一键复制并逐文件校验）。
5. 按 `EFI-使用说明.md` §4 引导安装；装好后按 §5.1 安装 WhateverXe Graphics 0.4.6 并重启。

## 校验

- 路线二 EFI 全目录：`sha256sum -c EFI-NullMoth-SHA256.txt`（在仓库根目录执行；清单内路径以 `EFI-NullMoth/` 开头）
- 软件清单：`cd 软件 && sha256sum -c SHA256SUMS.txt`（26 个受校验文件，应全部 OK）
- MX450 补丁包：`cd MX450-补丁包 && shasum -a 256 -c SHA256SUMS.txt`（macOS）或 `sha256sum -c SHA256SUMS.txt`（Linux/Windows Git Bash），8 个文件全部 OK
- MX450 离线 4 文件：`bash MX450-离线源码与固件/fetch_offline_files.sh` 下载后自动按 `MX450-离线源码与固件/SHA256SUMS.txt` 全量核对
- config 合法性：`软件/Windows/ocvalidate.exe EFI/OC/config.plist` 与 `... EFI-NullMoth/OC/config.plist`，期望均为 `No issues found.`
- 装机专用 EFI：`EFI-Install/SHA256SUMS.txt`（43 个文件），在 Git Bash / Linux / macOS 下运行 `cd EFI-Install && sha256sum -c SHA256SUMS.txt`（macOS 无 `sha256sum` 时可 `shasum -a 256 -c SHA256SUMS.txt`），43 项应全部 OK；config 合法性用 `软件/Windows/ocvalidate.exe EFI-Install/EFI/OC/config.plist` 校验（期望 `No issues found.`）
- 当前 `config.plist` SHA-256：
  - `EFI/OC/config.plist`：`036752238a72fb3934bd37e1d89996dc3ce8627c10de295baed8c6798ac6d562`
  - `EFI-NullMoth/OC/config.plist`：`fb6f977d7c338ad7b344cd4ffa775d400f85945cbabafec1eec46ef1b548c137`

> 本仓库用 `.gitattributes` 的 `* -text` 禁止自动换行转换，保证脚本/清单与各文件 SHA-256 在 clone 后保持不变。4 个大文件（两套 Windows 软件包、NullMoth 驱动包、WhateverXe Graphics 包）使用 Git LFS 存储；克隆前请先安装 `git-lfs` 并执行 `git lfs install`。

## 未包含 / 隐私说明

- **未上传恢复镜像与系统 ISO**：`macOS-Tahoe-26.7.5-Recovery/`（约 917 MiB）、`macOS-Sequoia-15.8-Recovery/`（约 848 MiB）与 `Windows11-26H2-ISO/` 只保留在作者本地；macOS 恢复镜像获取方法见上。
- **未上传 MX450 离线包里的 4 个大文件本体**（仓库已附固定哈希清单与 `fetch_offline_files.sh` 一键获取脚本）：
  - `NVIDIA-Linux-x86_64-620.70.06.run`（约 525 MiB）超过 GitHub 非 LFS 100 MB 单文件上限，放入 LFS 又会耗尽仓库免费 LFS 配额；可从 NVIDIA 官方直接下载（脚本已内置地址）。
  - `nullmoth-nvidia-3.4.1.tar.gz`（约 181 MiB）与仓库已有的 LFS 文件 `软件/macOS/nullmoth-nvidia-3.4.1.tar.gz` 完全相同，不重复存储。
  - 两个源码 `.tar.gz`（约 7.5 MB / 25 MB）与 GitHub 官方 tag 归档（`nvidia-macos-driver` 的 `v3.4.1`、`open-gpu-kernel-modules` 的 `620.70.06`）SHA-256 逐字节一致，脚本直接从官方地址拉取。
- **两份本机配置报告已脱敏后包含**：`本机配置报告.md` 与 `本机配置详细数据.md` 已把整机/主板/电池/SSD 序列号、系统 UUID、主机名与本地账户、Wi-Fi SSID/BSSID/IP/MAC、蓝牙设备名称/地址、开机自启清单与已安装程序清单等替换为占位符或省略；未脱敏原文件只保留在作者本地。
- `EFI-Install/EFI/OC/config.plist` 中的 `SystemSerialNumber`、`MLB`、`SystemUUID` 与 `ROM`（本地管理地址 `02:xx:xx:xx:xx:xx`）均为**脚本随机生成的装机专用值**，不含作者真实硬件序列号或真实网卡 MAC；配置报告等脱敏文件同样未包含真实序列号。因未做 Apple 服务信誉验证，OOBE 阶段仍建议先选“稍后设置”不登录主 Apple ID。
- `EFI/`、`EFI-NullMoth/` 中的 `PlatformInfo → Generic`（Serial / MLB / UUID）是 `macserial` 为 `MacBookPro16,2` 生成的**示例三码**；正式使用前请按 `EFI-使用说明.md` §5.3 重新生成自己的三码（Serial 与 MLB 必须成对替换）。`ROM` 为作者本机 Wi-Fi MAC 字节（如介意可改成任意 6 字节）。
- `软件/` 下的第三方程序与驱动均为上游发布原样（清单中注明来源与许可），版权归各自作者；本仓库仅为个人非商业整理，若权利人要求可删除对应文件。

## 许可

- 本仓库原创的说明文档、脚本与自制 ACPI 源码采用 MIT License（见 `LICENSE`）。
- 第三方软件、kext、OpenCore 等保留其原有许可（例如 NullMoth 驱动为 GPL-3.0、WhateverXe 相关组件按其发布许可、1401 为 PolyForm Noncommercial 1.0.0 等），使用前请阅读 `软件/README-软件清单.md` 中的来源说明。
