# 小米笔记本 Pro 14（TIMI A34R）macOS Tahoe 26.7.5 OpenCore 套件

> 机型：TIMI A34R（Mi Laptop 家族；i7-11390H / 16 GB DDR4 / Iris Xe / NVIDIA MX450 2 GB / KIOXIA 512 GB NVMe / BOE NE140QDM-NX2 2560×1600@120 Hz / ELAN230D 触控板 / Intel AX201）
> 目标系统：**macOS Tahoe 26.7.5（25G450，Darwin 25.x）**
> 状态：**安装前准备套件 + 详细文档；尚未在真机上安装验证**（截至 2026-12-25）。路线二（NullMoth）为实验性质，驱动 3.4.1 对 Turing / MX450（1F97）仍标注 Pending，且没有 #649 的核显 + N 卡同 AuxKC 共载修复。

## 两条路线

| 路线 | 目录 | 说明 |
|---|---|---|
| **路线一（先装这个）** | `EFI/` | 只用 Iris Xe（WhateverXe 0.9.0 + AMFIAnchor + SimpleHDA + IntelSSTDMIC 内麦尝试等）；安装阶段跑在固件帧缓冲上，进系统后再装 WhateverXe Graphics 0.4.6 开启 Metal |
| **路线二（实验，不保证成功）** | `EFI-NullMoth/` | 核显 + NullMoth NVIDIA 3.4.1（`nvfb=1`、`AMFIPass` 1.4.1），目标是让 MX450 作为第二块 Metal 设备；Turing 支持未验证，同 AuxKC 共载有 #649 风险 |

> 不要把 `EFI-NullMoth/` 当成 MX450 一定能用的路线：`nullmoth/1401` 评估、社区先例与失败记录见 `未适配项-尝试记录.md` §2.13 与 §8。

## 文档导航

| 文件 | 内容 |
|---|---|
| `EFI-使用说明.md` | **路线一主指南**：硬件与 EFI 结构、安装前准备、U 盘制作、首次引导与安装、WhateverXe Graphics、触控板/显示/HiDPI/音频/内麦/温控/指纹、排障、回退与校验。先读 §3–§4。 |
| `EFI-NullMoth-使用说明.md` | **路线二/实验路线教程**：从零制作系统盘、切换 `EFI-NullMoth`、安装 NullMoth NVIDIA 驱动、验证、安全入口、回退与 1401 使用边界 |
| `未适配项-尝试记录.md` | 尚未适配项的逐项尝试、失败原因、上游证据与 `nullmoth/1401` 项目复核（含 #649、CHECK=1、Xe 开关等） |
| `本机配置报告.md` | 本机完整配置报告摘要（硬件、固件、网络、电池、系统环境等；**已脱敏**，见“未包含 / 隐私说明”） |
| `本机配置详细数据.md` | 硬件采集原始整理稿与交叉核验（更详细；**已脱敏**） |
| `温控/` | 自制 SSDT-PL1/PL2 源码与测试、OEM ACPI 全表、只读 EC RAM dump 工具（`EC-dump/`）、温控说明 |
| `软件/` | 全部下载好的工具与驱动包（清单、来源与哈希见 `软件/README-软件清单.md` 与 `软件/SHA256SUMS.txt`） |
| `回退备份-20261224/`、`回退备份-20261225-温控/`、`回退备份-20261225-温控-PL2/`、`回退备份-20261225-未适配尝试/` | 各次改动前的关键文件与回退说明 |
| `EFI-NullMoth-SHA256.txt` | `EFI-NullMoth/` 全目录逐文件校验清单 |

> 文档中出现的 `D:\Desktop\黑苹果\` 是作者本地目录名；克隆到其他位置后，把它当作仓库根目录即可。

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
- config 合法性：`软件/Windows/ocvalidate.exe EFI/OC/config.plist` 与 `... EFI-NullMoth/OC/config.plist`，期望均为 `No issues found.`
- 当前 `config.plist` SHA-256：
  - `EFI/OC/config.plist`：`036752238a72fb3934bd37e1d89996dc3ce8627c10de295baed8c6798ac6d562`
  - `EFI-NullMoth/OC/config.plist`：`fb6f977d7c338ad7b344cd4ffa775d400f85945cbabafec1eec46ef1b548c137`

> 本仓库用 `.gitattributes` 的 `* -text` 禁止自动换行转换，保证脚本/清单与各文件 SHA-256 在 clone 后保持不变。4 个大文件（两套 Windows 软件包、NullMoth 驱动包、WhateverXe Graphics 包）使用 Git LFS 存储；克隆前请先安装 `git-lfs` 并执行 `git lfs install`。

## 未包含 / 隐私说明

- **未上传恢复镜像**：`macOS-Tahoe-26.7.5-Recovery/`（约 917 MiB）与 `macOS-Sequoia-15.8-Recovery/`（约 848 MiB）只保留在作者本地；获取方法见上。
- **两份本机配置报告已脱敏后包含**：`本机配置报告.md` 与 `本机配置详细数据.md` 已把整机/主板/电池/SSD 序列号、系统 UUID、主机名与本地账户、Wi-Fi SSID/BSSID/IP/MAC、蓝牙设备名称/地址、开机自启清单与已安装程序清单等替换为占位符或省略；未脱敏原文件只保留在作者本地。
- `EFI/`、`EFI-NullMoth/` 中的 `PlatformInfo → Generic`（Serial / MLB / UUID）是 `macserial` 为 `MacBookPro16,2` 生成的**示例三码**；正式使用前请按 `EFI-使用说明.md` §5.3 重新生成自己的三码（Serial 与 MLB 必须成对替换）。`ROM` 为作者本机 Wi-Fi MAC 字节（如介意可改成任意 6 字节）。
- `软件/` 下的第三方程序与驱动均为上游发布原样（清单中注明来源与许可），版权归各自作者；本仓库仅为个人非商业整理，若权利人要求可删除对应文件。

## 许可

- 本仓库原创的说明文档、脚本与自制 ACPI 源码采用 MIT License（见 `LICENSE`）。
- 第三方软件、kext、OpenCore 等保留其原有许可（例如 NullMoth 驱动为 GPL-3.0、WhateverXe 相关组件按其发布许可、1401 为 PolyForm Noncommercial 1.0.0 等），使用前请阅读 `软件/README-软件清单.md` 中的来源说明。
