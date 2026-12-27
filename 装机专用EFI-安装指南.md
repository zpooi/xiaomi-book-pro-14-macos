# 装机专用 EFI（OpenCore 1.0.8）与离线安装指南

> 目标：**让你顺利装上 macOS Tahoe 26.7.5、进入桌面，并且开机就有可用的 Wi-Fi 网络**（已预装 Tahoe 原生 Wi-Fi 菜单驱动 `ForbiddenItlwm`，进系统直接连 Wi-Fi，不用先离线摸黑找驱动）。显卡硬件加速、触控板、蓝牙、声卡、睡眠、指纹等非联网必需项**留到进系统后再按需处理**。
> 适用机型：TIMI A34R（主板 `TM2129`，i7-11390H Tiger Lake-H35，Iris Xe `8086:9A49` 96EU + MX450，BOE 2560×1600 eDP 内屏，KIOXIA 512GB NVMe，AX201 网卡，ELAN230D I2C 触控板，`KBD0` PS/2 键盘）。
> 本套 EFI 放在独立新目录 `D:\Desktop\黑苹果\EFI-Install\`，**不会修改、不覆盖**你现有的 `EFI`、`EFI-NullMoth` 或任何已有文档/备份。

---

## 0. 安全红线（动手前必须读完，后续每一步也适用）

1. **重要资料先备份**：安装 macOS 只动你在 Windows 磁盘管理里压缩出来的“**未分配空间**”。Windows 的 `C:`、`D:`、ESP（EFI 系统分区）、MSR、WinRE 恢复分区**一律不删、不格式化、不覆盖**。
2. **绝不整盘抹掉（eraseDisk）**：
   - 在 macOS 恢复模式里**不要点“重新安装 macOS Tahoe”**（那是联网恢复：Recovery 根分区只有约 5GB 内存盘，在线下载约 18GB 安装数据必把内存盘塞爆，且强制检测 `apple.com` 可达、不支持网页认证类网络）。**只打开“终端”（Terminal）**。
   - 终端里**绝不运行** `diskutil eraseDisk ...`、`diskutil apfs eraseContainer ...`、`diskutil eraseVolume ...` 作用于整盘或 Windows 分区；**绝不运行**带 `--eraseinstall`、`--erase` 或 `-b`（`--rebootuuid`）参数的 `startosinstall`。
   - 磁盘工具里如果看到 `Scheme（方案）` 下拉框可选（例如显示 `GUID 分区图` 可选），**立刻点“取消”**！那意味着你在对整个物理硬盘操作，会把 Windows 一起抹掉。
3. **绝不碰脚本做分区/格式化**：`Copy-InstallEFI.ps1` 只做复制（默认是 dry-run，不加 `-Run` 一个字节都不会写）。U 盘的格式化/分区只能由**你自己**在 Windows 资源管理器或“磁盘管理”GUI 中操作，操作时核对容量，**确认选中的是 U 盘而不是内置铠侠 NVMe（约 476.94 GiB）**。
4. **C: 和 D: 在脚本里被硬编码禁止作为目标盘**：脚本拒绝写入 `C:`、`D:`，拒绝目标路径里已有 `EFI\Microsoft`（防止误写内置 ESP）或嵌套 `EFI\EFI`。
5. **先处理 BitLocker / 设备加密，再动分区**：你的报告里非管理员权限没读到 BitLocker 状态（但存在 `fvevol`、TPM 2.0 和 BitLocker 事件）。**先**用管理员终端查 `manage-bde -status`，若开启加密：**先备份 48 位恢复密钥到手机拍照/网盘/另一台电脑**，再暂停保护。避免进一次 UEFI/U 盘启动后 Windows 突然要求输入恢复密钥。
6. **全程接电源适配器（AC）并保证散热口通畅**：装机版 EFI 关闭了 `SSDT-PL1`/`SSDT-PL2` 自定义功耗墙，风扇策略交给原厂 EC，长时间解包/安装发热较大，务必插电并把机身垫高散热。同时关闭 Windows 快速启动（见 §3.2）。

---

## 1. 交付物清单与作用

| 路径 | 作用 |
|---|---|
| `D:\Desktop\黑苹果\EFI-Install\EFI\BOOT\BOOTx64.efi` | UEFI 启动入口 |
| `D:\Desktop\黑苹果\EFI-Install\EFI\OC\` | OpenCore 1.0.8 + `config.plist` + ACPI + Drivers + Kexts（含 `USBMap-Install.kext` 与 Wi-Fi 驱动 `ForbiddenItlwm.kext`） |
| `D:\Desktop\黑苹果\EFI-Install\SHA256SUMS.txt` | 43 个 EFI 文件的 SHA-256 清单（复制到 U 盘后自动逐个校验） |
| `D:\Desktop\黑苹果\装机专用工具\Copy-InstallEFI.ps1` | 只复制 EFI（可选 Recovery、可选 pkg）到**已格式化好**的 U 盘，拒绝格式化/分区，默认 dry-run |
| `D:\Desktop\黑苹果\装机专用工具\Verify-InstallAssistantPkg.py` | 纯 Python 标准库只读校验 `InstallAssistant.pkg`（大小 + XAR TOC 官方 SHA-1 + Apple CNKL 分块表；`--deep` 逐块校验全部 1754 个 10 MiB 分块） |
| `D:\Desktop\黑苹果\装机专用工具\InstallAssistant.pkg.integrityDataV1` | Apple 官方 63,212 字节分块校验表（已随工具附好，平时校验无需联网） |

`EFI-Install` 已在本机用 OpenCore 1.0.8 自带的 `ocvalidate.exe` 校验通过（`No issues found.`），并通过 `SHA256SUMS.txt` 回读校验。

### 这套装机 EFI 和日常 EFI（`EFI\`）的区别

- **只启用 6 个基础 ACPI 表**：`SSDT-SBUS`、`SSDT-MCHC`、`SSDT-PLUG`、`SSDT-PNLF`、`SSDT-RTCAWAC`、`SSDT-USBX`。其余（`SSDT-EC`、`SSDT-XOSI`、`SSDT-GPI0`、`SSDT-ALS0`、`SSDT-PL1`、`SSDT-PL2`、`SSDT-USB-Reset`）全部 `Enabled=False`；所有 `ACPI/Patch` 全部关闭。这样**不会触发 I2C 设备树解析卡死**（代价是触控板暂不工作），避免功耗墙脚本导致安装中降速/死机。
- **启用 11 个 kext 项**（9 个顶层 kext 文件夹 + VoodooPS2Keyboard 插件项 + 自制 USBMap）：
  `Lilu`、`AMFIAnchor`（限 `20.0.0–25.99.99` Darwin，覆盖 macOS 26 全系）、`AMFIAnchorInjector`、`WhateverXe`（只加载基础部分，显卡加速组件 `WhateverXe Graphics` 尚未安装到系统，所以进桌面仍是线性帧缓冲）、`VirtualSMC`、`SMCBatteryManager`、`SMCProcessor`、`VoodooPS2Controller` + `VoodooPS2Keyboard`、`USBMap-Install`，以及 **Wi-Fi 驱动 `ForbiddenItlwm.kext`（0.8.0-alpha.2 Tahoe 原生 Wi-Fi 菜单版，`MinKernel=25.0.0` / `MaxKernel=25.99.99`）**，并在 `DeviceProperties` 给无线网卡 `PciRoot(0x0)/Pci(0x14,0x3)` 写入了 `built-in = 01`（这只是给无线网卡 PCI 节点附的“内置”属性标记，**不是**官方文档要求的加载条件；驱动启动后还会把自身节点上的 `built-in` 覆写成 1 字节 `<00>`，属正常现象，见 §11.3 第 3 项）。
  - **为什么预装它，装完就能上网**：官方安装文档明确写明 0.8.0-alpha.2 支持 Tahoe **26.7.5 (`25G450`)**（且有用户报告在 `25G450` 上可用）；本地驱动与官方发布 zip 逐字节一致，`IOPCIMatch` 包含本机 AX201 `0xA0F08086`；它直接驱动 macOS **原生 IO80211/Skywalk Wi-Fi 栈**，连网用**系统自带 Wi-Fi 菜单 / 系统设置**，**不需要 HeliPort**。它的全部 1,143 个非弱外部符号在镜像自带的 67 MB `BootKernelExtensions.kc`（含 `IO80211Family`/`corecapture`/`IOSkywalkFamily`）以及完整系统网络扩展集合里**一个不缺**。
  - **它在 Recovery/安装阶段会怎样（OpenCore 1.0.8 源码级核实）**：OpenCore 会给文件名含 `kernel` 的 KC 做注入，而本机 Recovery 的 `boot.efi` 实际读取的是 67 MB 的 `BootKernelExtensions.kc`（内含 `IO80211Family`/`corecapture`/`IOSkywalkFamily`/`IONetworkingFamily`；静态核对 `ForbiddenItlwm` 的 1,143 个外部符号在该 KC 里全部能解析、链接模拟成功），所以 `ForbiddenItlwm` 也会被注入 Recovery 的内核集合、并可能在恢复环境里加载——Recovery 是 26.6.2（`25G83`，Darwin 25.6.0），不在 0.8.0-alpha.2 已验证 build 名单里，按上游说明会自动按“plain Wi-Fi”模式运行（不开 AirDrop/AWDL）。**离线安装全程不需要网络**；装完第一次引导内置盘的 `MacintoshHD` 就直接用 Wi-Fi。若 Recovery 阶段遇到疑似 Wi-Fi 驱动引起的异常（概率低），可在 Windows 记事本里把 U 盘 `EFI-Install/EFI/OC/config.plist` 中 `ForbiddenItlwm.kext` 条目的 `Enabled` 从 `<true/>` 改成 `<false/>` 再重试，装完第一次引导 `MacintoshHD` 前改回 `<true/>`。另一个 22 MB 的 `BaseSystemKernelExtensions.kc` 不会进入链接：它没有 `Darwin Kernel Version` 字符串，OpenCore 读到 Darwin 版本 0、低于已加载 BootKC 的 250600，`OcKernelReadAppleKernel` 因版本回退报错并直接把原始文件原样交给 `boot.efi`（`CreateRealFile`），不会改动它；`MinKernel=25.0.0` / `MaxKernel=25.99.99` 也保证它只在 Darwin 25（macOS 26）环境尝试加载。
  - **只要 Wi-Fi，不要 AirDrop，所以不加 `-btleadv`**：按官方文档，`-btleadv` 是给蓝牙 LE 广播/AirDrop 用的（还需搭配蓝牙补丁 kext）。纯 Wi-Fi 上网保持现有 `boot-args` 即可。
  - 蓝牙驱动、音频三件（`AppleALC`/`SimpleHDA`/`IntelSSTDMIC`）、`NVMeFix`、`BrightnessKeys`、`RestrictEvents`、`ECEnabler` 等装机非必需的仍不加载。
- **USB 使用系统原生驱动**：`AppleUSBXHCIPCI` 原生绑定 `8086:A0ED`（`00:14.0`）与 `8086:9A13`（`00:0D.0`）两个 xHCI 控制器，不加 `XHCI-unsupported`，不开 `XhciPortLimit`，只用无代码映射表 `USBMap-Install.kext`（`AppleUSBHostMergeProperties`）声明本机端口。
  - 主控 `XHCI`（`pcidebug = 0:20:0`）共映射 **15 个端口**（刚好达到 xHCI 驱动 15 端口创建上限，未映射的端口不占名额，所以刻意跳过指纹所在的 9 号口、以及本机未外接的 11/12 号 HS 口）：
    - 外接 USB-A 高速通道：根端口 **1、2、3、4、5、7、8**（`UsbConnector=3`）
    - 摄像头：`HS06`（根端口 **6**，`UsbConnector=255` 内置）
    - 蓝牙：`HS10`（根端口 **10**，`UsbConnector=255` 内置——Windows 设备路径已核实蓝牙在 `ACPI(HS10)`，USB2 映射不遗漏）
    - SuperSpeed（USB3 蓝口/高速通道）：根端口 **13、14、15、16、17、18**（`SSPA()` 在本机 `PCHL` 芯片组返回 `13`，故 `SS01..SS06` 对应根端口 13–18，全量映射保证每个 USB3 通道都通）
  - 雷电/USB-C 控制器 `TXHC`（`pcidebug = 0:13:0`）映射 3 个根端口：`HS01`(1)、`SS01`(2)、`SS02`(3)（`UsbConnector=9` Type-C）。本机 DSDT 没有 `MODU` 方法，走标准 `AppleUSB20/30XHCIPort` 端口类，不会触发 C 口特殊分支问题。
- **SMBIOS 保持 `MacBookPro16,2`**（主板 ID `Mac-5F9802EFE386AA28` 在 Tahoe 26.7.5 的 `supportedBoardIDs` 列表内），CPU 用 Ice Lake `0x706E5` CPUID 伪装；`SystemSerialNumber`、`MLB`、`SystemUUID`、`ROM` **全部重新随机生成**（`ROM` 为本地管理地址 `02:xx:xx:xx:xx:xx`，不是你的真实网卡 MAC，也没有沿用公开文档序列号），`ROM` 纯本地生成、**不需要登录 Apple ID/iMessage**。
- **为离线安装专门放开的两个 NVRAM 开关**（装完进系统后会教你如何还原，见 §11.1）：
  - `csr-active-config = 0x843`（`<data>` `43080000`，在 `0x803` 基础上只加 `0x40` 非根安装许可位）：让 `startosinstall` 允许把系统装到**非启动宗卷（非根宗卷）**的 APFS 目标上。它完整保留了 `0x803` 原有的 `0x1`（`CSR_ALLOW_UNTRUSTED_KEXTS`，允许加载未带 Apple 签名的第三方驱动），所以 `ForbiddenItlwm` 在 `0x843` 下正常加载。
  - `__OSIS_DISABLE_SECUREBOOT = "YES"`（同时放进 `NVRAM/Delete` 和 `NVRAM/Add` 对应 GUID）：本机没有 T2 安全芯片，这个键让安装器的 `personalizationRequired` 判定为不需要联网向 Apple TSS 服务器做“个性化签名”（即绕过 T2 联网校验）。

---

## 2. 装机阶段各硬件表现（先对齐心理预期）

| 硬件 | 装机时状态 | 说明 |
|---|---|---|
| **PS/2 笔记本键盘** | ✅ **可用**（方向键、回车、字母数字输入都可用） | `VoodooPS2Controller` + `VoodooPS2Keyboard`，`PS2E` 默认开启 |
| **USB 鼠标（有线 / 2.4G 接收器）** | ✅ **必需，强烈建议备好** | 触控板在装机阶段关闭。**请准备一个接 USB-A 口的有线鼠标或无线鼠标接收器**（U 盘和鼠标分插不同物理 USB-A 口；若 USB-A 口不够，鼠标接 Type-C 口用转接头也行） |
| **触控板 ELAN230D（I2C1）** | ❌ 装机阶段**刻意关闭** | 因为 `SSDT-XOSI` 与 `_OSI→XOSI` 补丁关闭，`_OSI("Darwin")` 返回假，`TPD0` 不枚举，规避 I2C 卡死风险。进桌面后再按 §11.3 第 2 项整套开启 |
| **内屏显示（2560×1600）** | ⚠️ **能显示，但很卡、无动画加速、亮度快捷键无效** | 未装 `WhateverXe Graphics` 加速包，靠基础帧缓冲输出。分辨率固定、拖动窗口/过渡动画掉帧属**正常现象**；亮度无法调属正常。MX450 已通过 `disable-gpu` 屏蔽，避免它干扰内屏输出 |
| **NVMe 固态硬盘** | ✅ **可用** | `8086` 标准 NVMe 控制器无 VMD，走系统原生 `IONVMeFamily`（未加载 `NVMeFix` 不影响安装和基本使用） |
| **USB-A / USB-C 外设与 U 盘** | ✅ **可用** | 按 §1 映射；装机只插 **U 盘 + USB 鼠标**（两个 USB-A 物理口）最稳妥 |
| **Wi-Fi（AX201 `8086:A0F0`）** | ✅ **驱动已内置，进系统直接连 Wi-Fi** | 预装 `ForbiddenItlwm`（Tahoe 原生菜单版，无需 HeliPort）。**离线安装过程本身完全不需要网络**；装完进入设置助理（OOBE）或桌面后，直接在系统 Wi-Fi 菜单选你家网络输密码即可联网（见 §10 与 §11.3 第 3 项的排障/保底方案） |
| **蓝牙（AX201 BT）** | ❌ 装机阶段不可用 | 端口已在映射表声明（内置），但蓝牙驱动未加载（只上网不受影响） |
| **声卡 / 扬声器 / 麦克风** | ❌ 无声 | 装机不需要；Tahoe 原生无 AppleHDA，后续按 §11.3 第 5 项处理 |
| **指纹 Goodix `27C6:581A`** | ❌ 不可用 | 端口未映射，macOS 也没有它的驱动，永远不会有 Touch ID（无 T2/安全隔区） |
| **电池电量显示 / 亮度键** | ❌ 不显示 / 无效 | `SSDT-EC`、电池热补丁和 `BrightnessKeys` 装机阶段未启用，属预期 |

> **关于风扇/温度**：装机阶段没加载功耗墙 SSDT，且没有温度监控软件，靠原厂 EC 自动控制风扇。插电、清灰口别堵住、放在硬桌面上操作即可。如果摸着烫手或风扇狂转，暂停 5 分钟再继续。

---

## 3. 在 Windows 下做准备工作（全部手动，你自己确认）

### 3.1 查 BitLocker / 设备加密状态并备份恢复密钥

用**管理员身份**打开 PowerShell 或终端（右键开始菜单 →“终端(管理员)”），运行**只读查询**：

```powershell
manage-bde -status
Get-BitLockerVolume
```

- 如果 `C:` 和 `D:` 都显示 `Protection Off` / `Protection Status: Off`（保护已关闭）：只需确认下面第 3 步“关闭快速启动”即可。
- 如果显示 `Protection On`（保护开启）：
  1. **立刻备份 48 位恢复密钥**：在“设置 → 隐私和安全性 → 设备加密 / BitLocker”里找到“备份恢复密钥”，存到微软账户之外的介质（手机拍照、U 盘文本文件、纸质抄写）。同时确认微软账户网页 `account.microsoft.com/devices/recoverykey` 里能看到。
  2. **暂停保护（推荐用 GUI，也可手动命令）**：
     - GUI（推荐）：`设置 → 隐私和安全性 → 设备加密`（或 `BitLocker 驱动器加密`）→ 对 `C:` 和 `D:` 点“**暂停保护**”（暂停不会解密数据，只是暂时不锁盘；重启进入 Windows 后如未自动恢复可手动恢复）。
     - 手动命令（可选，由你自己在管理员终端运行，不是脚本自动执行）：`manage-bde -protectors -disable C:` 和 `manage-bde -protectors -disable D:`（默认暂停一次重启；想指定重启次数可加 `-rebootcount 5`）。**装完系统、验证双系统都能正常启动后，再回到 Windows 恢复保护**：`manage-bde -protectors -enable C:`、`manage-bde -protectors -enable D:`。

> 为什么必须查：暂停保护可以避免你在 BIOS 里切换 UEFI 启动项、从 U 盘 OpenCore 启动后，回 Windows 时被 BitLocker 要求输入 48 位恢复密钥（Tahoe 装机不会动 `C:` 和 `D:` 的数据，不暂停保护数据也不会丢，但找回密钥很折腾）。

### 3.2 关闭 Windows 快速启动（Fast Startup）

控制面板 → 硬件和声音 → 电源选项 → 左侧“选择电源按钮的功能” → 点“更改当前不可用的设置” → 取消勾选“**启用快速启动（推荐）**” → 保存修改。

原因：快速启动会让 Windows 关机处于“半休眠”状态，磁盘处于脏挂载/锁定状态，容易给双系统引导、分区压缩和挂载 ESP 带来奇怪问题（本机 `HiberbootEnabled = 1`，当前是开启的）。

### 3.3 从 D:（“软件”卷）压缩出 100–120 GiB 未分配空间

先核对本机磁盘布局（来自你的配置报告）：

| 分区顺序（GPT） | 内容 | 大小 | 能否动 |
|---|---|---|---|
| 第 1 个 | EFI System（ESP，FAT32，无盘符） | 200 MiB（约 210 MB） | **绝不动** |
| 第 2 个 | Microsoft Reserved（MSR） | 16 MiB | **绝不动** |
| 第 3 个 | `C:`（NTFS，Windows 系统） | 148.83 GiB（仅剩约 33 GiB 可用） | **绝不动** |
| 第 4 个 | Recovery（WinRE，NTFS） | 979 MiB | **绝不动** |
| 第 5 个 | `D:`（卷标“软件”，NTFS） | 326.94 GiB（可用约 142.57 GiB） | **只对它“压缩卷”** |
| 磁盘末尾 | 仅有约 1.34 MiB 尾部空隙 | ≈ 0 | 可忽略 |

**关键事实**：因为 5 个分区已经基本占满整块 512GB 硬盘，`D:` 是最后一个分区。所以你在 Windows 里对 `D:` 做“压缩卷”后，多出来的**未分配空间就在 `D:` 紧后面、硬盘最末端**。这让后续“在未分配空间新建 APFS”的定位非常清晰安全（它永远贴着 `D:` 后面，不和 `C:` 相邻）。

**操作步骤（GUI，最直观）**：

1. 先清理 `D:` 上不需要的大文件：压缩 100–120 GiB 前确保 `D:` 可用空间 > 120 GiB。配置报告记录 `D:` 可用约 **142.6 GiB**、已用约 **184.4 GiB**（2026-12-27 实测可用约 **128.2 GiB**，数值随文件增减变化，以磁盘管理当前显示为准），所以压缩 **100 GiB（102400 MB）** 最稳妥（默认路线最多别超过 **115 GiB / 117760 MB**，留出缓冲；§5.5 的 16GB×2 路线要压缩 **122880 MB = 120 GiB**）。
   - 注意：`D:\pagefile.sys`（页面文件，约 18 GiB）位于 `D:`。若“压缩卷”提示可压缩空间远小于 100 GiB，通常是被不可移动文件（页面文件/系统还原点）卡住：可先临时在 `sysdm.cpl → 高级 → 性能设置 → 高级 → 虚拟内存` 把 `D:` 设为“无分页文件”并重启一次，压缩完后再改回“系统管理的大小”；同时关闭 `D:` 的系统保护/还原点（如果开着）。
2. 按 `Win + X` → **磁盘管理**（或 `Win + R` 输入 `diskmgmt.msc`）。
3. 在下方图形视图里找到那块约 **476.94 GiB（512 GB）** 的磁盘（一般是“磁盘 0”），确认上面有 200MB EFI、16MB、148.83GB、979MB、326.94GB 这几段。
4. 右键 **D:（软件）那一段（蓝色条）** → **压缩卷(H)...**：
   - “输入压缩空间量(MB)”填 **`102400`**（即 100 GiB，想要宽裕点可填 `112640` = 110 GiB）。**（只有两个 16 GB U 盘时改为填 `122880` = 120 GiB，多出的 20 GiB 用来建临时 exFAT 分区放 pkg，见 §5.5）**
   - 点“压缩”。
5. 压缩完成后，D: 右侧会出现一块**黑色的“未分配”空间**（约 100.00 GB / GiB 量级，磁盘管理里按 GiB 四舍五入显示）。
   - **到此立刻停手！** 绝对不要右键这块黑色区域“新建简单卷”，不要给它盘符，不要格式化成 NTFS/exFAT——**留成黑色“未分配”状态**交给 macOS 恢复模式里的磁盘工具去建 APFS。

> 顺便记住 `D:` 在磁盘管理里从左往右数是第几段。后面在 macOS 终端 `diskutil addPartition` 要用到 `D:` 的分区标识（通常是 `disk0s5`，但**必须以你在恢复模式里实际 `diskutil list` 看到的为准**，绝不凭记忆照抄）。

---

## 4. 下载并校验官方 `InstallAssistant.pkg`（约 18.39 GB）

### 4.1 下载地址与存放位置

Apple 官方 CDN 原版包（macOS Tahoe **26.7.5**，build **25G450**，sucatalog 产品号 `142-76409`，官方支持列表包含 `Mac-5F9802EFE386AA28`）：

- 大小（精确字节数）：**`18,389,700,804`** 字节（约 17.13 GiB / 18.39 GB，**远大于 FAT32 的 4GB 单文件上限**，所以装它的分区必须是 **exFAT**）。
- 直链：
  `https://swcdn.apple.com/content/downloads/56/25/142-76409-A_12GDBACTIY/h1z8je5npxmtjlll9qr3pnc4gsm5b6dnmf/InstallAssistant.pkg`
- **下载到 `D:`，不要下载到 `C:`**（`C:` 只剩约 33 GiB，下载加解压临时文件容易把 C 盘撑爆）。建议新建目录 `D:\Download`。（只有两个 16 GB U 盘、按 §5.5 建了 20 GiB 临时 exFAT 分区时，请直接下载到该分区根目录，例如 `E:\InstallAssistant.pkg`——把下面命令里的 `D:\Download` 换成 `E:`，校验命令的 `--pkg` 路径同步改为 `E:\InstallAssistant.pkg`。）

在 Windows PowerShell 里运行（`curl.exe` 是 Windows 10/11 自带的，支持断点续传；断了重跑同一命令即可继续）：

```powershell
New-Item -ItemType Directory -Force -Path D:\Download | Out-Null
curl.exe -L -C - --retry 5 --retry-delay 5 -o D:\Download\InstallAssistant.pkg "https://swcdn.apple.com/content/downloads/56/25/142-76409-A_12GDBACTIY/h1z8je5npxmtjlll9qr3pnc4gsm5b6dnmf/InstallAssistant.pkg"
```

（如果你本机网络直连 Apple CDN 慢，且你自己已开启代理 `http://127.0.0.1:7890`，可在 `curl.exe` 后加 `-x http://127.0.0.1:7890`；不走代理就不用加。脚本和 AI **不会**替你后台拉取这 18 GB 流量，下载由你自己发起。）

### 4.2 下载完成后立刻校验（只需几秒）

确保 `InstallAssistant.pkg` 下载到了 `D:\Download\InstallAssistant.pkg`，运行：

```powershell
python -I -X utf8 D:\Desktop\黑苹果\装机专用工具\Verify-InstallAssistantPkg.py --pkg D:\Download\InstallAssistant.pkg
```

它会依次检查：
1. 精确大小是否等于 `18,389,700,804` 字节；
2. XAR 头部魔数、zlib 压缩 TOC 的 SHA-1 是否等于 Apple 目录里的官方 `Digest`（`3480290e79753663ac631c6e654fc27aa43254cd`）——这一步不是比对整文件 SHA-1（PKG 是全文件哈希与 TOC 哈希不同的结构，1401 早期就因比错哈希导致每次 17GB 下载被误判损坏）；
3. TOC 内部 XML 校验和（自动拒绝任何 DTD/ENTITY 声明防 XXE）、`Payload` 是否存在；
4. 读取工具目录下随附的 `InstallAssistant.pkg.integrityDataV1`（63,212 B，SHA-256 `7701c30b…`），校验它的结构、自带 SHA-256 校验和以及总覆盖字节数是否正好是 18,389,700,804。

看到最后一行：
```
RESULT: PASS (container verified: exact size + Apple TOC SHA-1 + Apple CNKL authenticity; 18.4 GB payload bytes NOT hashed - add --deep to hash every byte).
       Container matches Apple's official Tahoe 26.7.5 (25G450) package metadata.
```
看到 **`RESULT: PASS`** 开头即通过容器级校验（大小精确 + TOC 官方 SHA-1 + Apple 官方分块表真实性）。注意：**默认快速校验不逐字节读取 18.4 GB 正文**，因此若你想连“下载过程中极小概率的某几个数据块比特翻转”也 100% 排除，请接着跑下面的 `--deep` 完整校验（或直接使用 `--deep` 那一步的结果作为拷入 U 盘前的最终依据）。如果网络环境让你不放心传输途中是否有比特翻转，可以加 `--deep` 再花几分钟完整扫一遍全部 1,754 个 10 MiB 分块的 SHA-256（会把 18.4 GB 从头读一遍并打印百分比进度）：

```powershell
python -I -X utf8 D:\Desktop\黑苹果\装机专用工具\Verify-InstallAssistantPkg.py --pkg D:\Download\InstallAssistant.pkg --deep
```

> **为什么不需要另外下载 `SharedSupport.dmg` 或 `MajorOSInfo.pkg`？**
> 已逐字节解析并核对：这个 `InstallAssistant.pkg` 文件本身的尾部就是一个合法的 UDIF 磁盘镜像（外层 `koly` 块精确指向内部 `SharedSupport.dmg` 的字节区间）。用 macOS 自带 `/usr/sbin/installer -pkg ... -target ...` 安装时，系统 PackageKit 会自动：
> 1. 解包原生 cpio `Payload`（保留 26 个框架符号链接——所以**千万别在 Windows 下解压 pkg 或 cpio**，符号链接到 FAT32/exFAT 上会全坏）到目标宗卷 `/Applications/Install macOS Tahoe.app`；
> 2. 执行它的安装后脚本 `link_shared_support.bash`，把 **`InstallAssistant.pkg` 自身复制成** `<App>/Contents/SharedSupport/SharedSupport.dmg`。
>
> 所以一个 `.pkg` 就同时提供了 `.app` 安装器和 `SharedSupport.dmg` 镜像。万一安装脚本因只读/权限原因没生成 `SharedSupport.dmg`，§8.2 给了手动 `cp` 的兜底命令。

> 旁注（可选，非必须）：你本地已有的恢复镜像目录 `D:\Desktop\黑苹果\macOS-Tahoe-26.7.5-Recovery\` 里的 `BaseSystem.dmg`（`960,530,321` B）虽然文件夹名叫 `26.7.5`，但内部 `SystemVersion.plist` 实际是 **26.6.2（25G83）**。这**不影响离线安装**：它的作用只是提供一个能打开“终端”的最小 Recovery 环境，而 `startosinstall`、安装器框架、`SharedSupport.dmg` 全都来自目标盘上 26.7.5 的 `.app` 和 `.pkg`（Darwin 同为 25.x，完全兼容）。如果你想让 Recovery 也严格对齐 26.7.x，可自行在 `D:` 盘一个新建的空文件夹里运行 OpenCore 官方 `python macrecovery.py download --os-type=latest --board-id=Mac-5F9802EFE386AA28`（注意 `download` 这个必填子命令不能漏；下载结果默认输出在当前目录的 `com.apple.recovery.boot\` 子文件夹里）下载约 1GB 的 `BaseSystem.dmg` 和 `BaseSystem.chunklist` 替换，但**默认直接用现有本地文件就行，不用再下一遍**。（如果你是从 GitHub 仓库拿到这套文件的：仓库里**没有** `macOS-Tahoe-26.7.5-Recovery\` 目录，请用上面这条 macrecovery 命令下载出 `com.apple.recovery.boot\BaseSystem.dmg` 和 `BaseSystem.chunklist`，改放到仓库根目录的 `macOS-Tahoe-26.7.5-Recovery\` 下，或在复制时用 `-RecoverySource <那个目录>` 指定；只复制 EFI、不要 Recovery 时去掉 `-WithRecovery`。）

---

## 5. 准备 U 盘（二选一）

### 5.1 方案 A（最推荐，最省事）：两个 U 盘，各管一件事

| U 盘 | 格式与大小 | 卷标（建议） | 根目录里放什么 |
|---|---|---|---|
| **U 盘 1（EFI + Recovery 盘）** | **FAT32**，容量 ≥ 4 GB（8–32 GB 最佳） | 随意，例如 `OCINST` | ① `EFI` 文件夹（里面直接是 `BOOT` 和 `OC`，**不要变成 `EFI\EFI`**）<br>② `com.apple.recovery.boot` 文件夹（里面放 `BaseSystem.dmg` 和 `BaseSystem.chunklist`） |
| **U 盘 2（安装包盘）** | **exFAT**，容量 ≥ 32 GB | 建议设为 **`NMINSTALL`**（不强制，脚本用卷标找路径方便核对） | 根目录直接放 `InstallAssistant.pkg`（即 `<U盘2盘符>:\InstallAssistant.pkg`，不要多套一层文件夹） |

> **为什么要两个 FAT32/exFAT 分开？**
> - OpenCore 引导器和 Recovery 要求放在 **FAT32** 分区上，才能被主板 UEFI 直接引导、被 macOS 恢复环境直接读取。
> - `InstallAssistant.pkg` 有 **18.39 GB > 4 GB**，FAT32 **存不下单个超过 4GB 的文件**（`copy` 会报“文件过大”或 `0x800700DF`），所以必须放在 **exFAT**（或 NTFS，但 macOS Recovery 原生 `diskutil mount` 挂载 exFAT 最省事可靠）分区上。
> - 另外：macOS Recovery **不会自动挂载 exFAT 分区**（Windows 下插着会自动分配盘符，Recovery 下要手动 `diskutil mount` 一下，见 §6.2，10 秒钟的事）。
> - **只有两个 16 GB U 盘（没有 ≥32 GB 的盘）？** 18.39 GB 的 `InstallAssistant.pkg` 放不进 16 GB U 盘（实际可用约 14.9 GB）——请用 **§5.5** 的替代做法：U 盘 1 照常放 EFI + Recovery，pkg 放到内置硬盘上从 D: 多压缩 20 GiB 建出来的临时 exFAT 分区。

### 5.2 方案 B：只有一个 U 盘（≥ 32 GB，推荐 ≥ 64 GB）——单盘双分区

1. 备份 U 盘原有资料（分区会清空 U 盘）。
2. 在 Windows 中把 U 盘分成**两个分区**（注意：Windows 自带“磁盘管理”对可移动 U 盘有时只让操作第一个分区，或用 Rufus / 分区工具 GUI 操作）：
   - 第 1 分区：**FAT32**，大小 **4 GB（约 4096 MB）**（Windows GUI 只对 ≤32GB 的分区提供 FAT32 格式化选项，所以 FAT32 分区控制在 4GB 即可）。
   - 第 2 分区：**exFAT**，剩余全部空间，卷标 `NMINSTALL`。
3. 第 1 分区根目录放 `EFI` 和 `com.apple.recovery.boot`；第 2 分区根目录放 `InstallAssistant.pkg`。
4. 如果你只有 1 个 U 盘，操作时**一定要再准备一个 USB 鼠标**（因为 U 盘只有一个物理口或占一个口，鼠标配对接收器插另一个 USB-A 口或用 Type-C 转接）。

### 5.3 格式化 U 盘时的安全核对（Windows 操作）

- 插入 U 盘后打开“此电脑”，右键 U 盘盘符 → **格式化**：
  - U 盘 1：文件系统选 **FAT32**，分配单元大小“默认”，不勾选“快速格式化”以外的特殊选项（普通快速格式化即可），核对容量和盘符是你刚插的 U 盘。
  - U 盘 2：文件系统选 **exFAT**，卷标填 `NMINSTALL`。
- **再次确认**：选中的盘容量是 U 盘容量（例如 8GB/16GB/32GB/64GB），**绝不是** 148.83GB 的 `C:`、326.94GB 的 `D:` 或 476.94GB 的内置固态。

### 5.4 用本套工具复制 EFI（推荐，会自动校验哈希）或者纯手动拖拽

#### 方式一：用 `Copy-InstallEFI.ps1`（先 dry-run 看清楚要写到哪，再真正复制）

> **前置条件（从 GitHub 仓库操作的必看）**：仓库**不包含** `macOS-Tahoe-26.7.5-Recovery\`（约 1 GB，见 README「未包含 / 隐私说明」）。请先按 §4 旁注里的 macrecovery 命令下载 `BaseSystem.dmg`（960,530,321 B）与 `BaseSystem.chunklist`（3,604 B），放到仓库根目录的 `macOS-Tahoe-26.7.5-Recovery\`；或用 `-RecoverySource <目录>` 指定实际文件夹。`-WithRecovery` 在 dry-run 阶段就会检查这两个文件，找不到会直接报错退出（不想带 Recovery 时请去掉 `-WithRecovery`）。

在 Windows PowerShell 中：

```powershell
cd D:\Desktop\黑苹果\装机专用工具

# 第 1 步：只看不写（不加 -Run 永远是 dry-run；写 -WhatIf 也一样）
powershell -NoProfile -ExecutionPolicy Bypass -File .\Copy-InstallEFI.ps1 -TargetDrive E: -WithRecovery -WhatIf

# 确认上一步打印的 "EFI target : E:\" 确实是你的 FAT32 U 盘后，正式复制 EFI + Recovery：
powershell -NoProfile -ExecutionPolicy Bypass -File .\Copy-InstallEFI.ps1 -TargetDrive E: -WithRecovery -Run
```

把上面 `E:` 换成你 **U 盘 1（FAT32）** 的实际盘符。参数说明：

- `-EfiSource`：默认就是 `D:\Desktop\黑苹果\EFI-Install\EFI`，一般不用改。
- `-WithRecovery`：顺便把 `D:\Desktop\黑苹果\macOS-Tahoe-26.7.5-Recovery\` 下的 `BaseSystem.dmg`（核对大小 960,530,321 B）和 `BaseSystem.chunklist`（3,604 B）复制到 U 盘的 `com.apple.recovery.boot\` 并做 SHA-256 比对。如果 U 盘里已经有了同名文件会直接覆盖更新，不删别的文件。
- 脚本做完会**自动按 `SHA256SUMS.txt` 逐个重新读取 U 盘上的文件算 SHA-256**，43 个全部匹配才打印 `Manifest verification OK`。
- 如果目标盘不是 FAT32（例如 NTFS）、或者盘符是 `C:`/`D:`、或者根目录下已有 `EFI\Microsoft`（说明是内置系统 ESP），脚本会**直接报错拒绝执行**。

如果你用的是**方案 B 单盘双分区**（假设 FAT32 是 `E:`，exFAT `NMINSTALL` 是 `F:`）：

```powershell
# 先把 EFI + Recovery 放到 E:，然后把校验通过、下载好的 pkg 放到 F: 根目录
powershell -NoProfile -ExecutionPolicy Bypass -File .\Copy-InstallEFI.ps1 -TargetDrive E: -WithRecovery -PkgSource D:\Download\InstallAssistant.pkg -ExfatTargetDrive F: -Run
```

pkg 复制逻辑：先检查源文件精确等于 18,389,700,804 B → 复制到目标 `InstallAssistant.pkg.part` → 校验 `.part` 大小一致才改名为 `InstallAssistant.pkg` → 重新读取计算源和目标 SHA-256 比对一致。若目标已有完整的 `InstallAssistant.pkg` 且你没加 `-Force`，脚本会拒绝覆盖（避免误覆盖好文件；除非你确定要重拷，才加 `-Force`）。

#### 方式二：纯手动在资源管理器里复制（一样可靠）

1. 打开 `D:\Desktop\黑苹果\EFI-Install\`，把里面的 **`EFI` 文件夹**整个复制到 U 盘 1（FAT32）的根目录。
   - 复制完后，U 盘根目录下应该直接能看到 `E:\EFI\BOOT\BOOTx64.efi` 和 `E:\EFI\OC\config.plist`。**绝对不要**出现 `E:\EFI\EFI\OC\config.plist` 这种多套一层的情况！
2. 在 U 盘 1 根目录新建文件夹，名字一字不差：
   ```
   com.apple.recovery.boot
   ```
   从 `D:\Desktop\黑苹果\macOS-Tahoe-26.7.5-Recovery\` 里复制这两个文件进去：
   - `BaseSystem.dmg`
   - `BaseSystem.chunklist`
3. 把校验通过的 `D:\Download\InstallAssistant.pkg` 复制到 U 盘 2（exFAT，卷标 `NMINSTALL`）的**根目录**，最终路径是 `<U盘2盘符>:\InstallAssistant.pkg`（18.39GB 复制到 USB2.0 U 盘可能要 20–40 分钟，建议插蓝色 USB 3.x 口，耐心等复制完成，**复制完后再安全弹出 U 盘**）。

### 5.5 只有两个 16 GB U 盘（没有 ≥32 GB 的盘）时的替代做法

`InstallAssistant.pkg` 是 18,389,700,804 B（17.13 GiB），而 16 GB U 盘实际可用只有约 14.9 GiB，**放不进任何一个 16 GB U 盘**。不用再买 32 GB 盘，两个 16 GB 盘依然够用——把 pkg 放到**从内置硬盘 `D:` 多压缩出来的 20 GiB 临时 exFAT 分区**里，装完再从 Windows 删掉它、把空间还给 D:：

| 介质 | 用途 |
|---|---|
| **U 盘 1（16 GB，FAT32）** | 照 §5.4 用 `Copy-InstallEFI.ps1 -TargetDrive <U盘1盘符>: -WithRecovery -Run` 放 `EFI` + `com.apple.recovery.boot`（只占约 1.1 GB） |
| **U 盘 2（16 GB）** | 可同样做成第二张 EFI + Recovery 启动盘当备份（可选，FAT32），或者留空 |
| **内置硬盘临时 exFAT 分区（20 GiB，卷标 `NMINSTALL`）** | 放 `InstallAssistant.pkg`；安装时在 Recovery 里就是 `diskutil mount` 挂载的 `/Volumes/NMINSTALL`，用法与 §5.1 方案 A 里 U 盘 2 完全一样 |

操作步骤（与前面章节的差异都已标出）：

1. **压缩 D: 时多留 20 GiB**：按 §3.3 在磁盘管理里对 `D:` 压缩卷，填 **`122880`**（120 GiB）而不是 `102400`。压缩后 D: 可用空间会明显变小（本机 2026-12-27 实测：压前可用约 128.2 GiB，压缩后剩约 8.2 GiB，属正常、够用；等装完删掉临时分区把 20 GiB 扩展回 D: 后约 28 GiB）。若可压缩上限不到 122880 MB，按 §3.3 先临时停用页面文件/系统还原点再试。此时 D: 后面有约 120 GiB 黑色未分配空间。
2. **建 20 GiB 临时 exFAT 分区**：右键这块黑色未分配区域 → **新建简单卷** → 大小填 **`20480`** MB（20 GiB）→ 分配一个盘符（假设是 **`E:`**，以你机器实际分配的为准）→ 文件系统 **exFAT** → 卷标填 **`NMINSTALL`** → 完成。
   - 建完后右侧还剩约 **100 GiB 黑色未分配空间**（正好给 `MacintoshHD`）——**对它仍然绝对不要“新建简单卷”、不要格式化**。
3. **把 pkg 放到临时分区根目录**（把 `E:` 换成第 2 步实际盘符）：
   ```powershell
   curl.exe -L -C - --retry 5 --retry-delay 5 -o E:\InstallAssistant.pkg "https://swcdn.apple.com/content/downloads/56/25/142-76409-A_12GDBACTIY/h1z8je5npxmtjlll9qr3pnc4gsm5b6dnmf/InstallAssistant.pkg"
   ```
   校验（把 `--pkg` 路径改成 `E:\InstallAssistant.pkg`）：
   ```powershell
   python -I -X utf8 D:\Desktop\黑苹果\装机专用工具\Verify-InstallAssistantPkg.py --pkg E:\InstallAssistant.pkg --deep
   ```
   看到 `RESULT: PASS` 再继续。**已经下载到 `D:\Download\InstallAssistant.pkg` 且校验通过的**：不必重下，用资源管理器复制到 `E:\InstallAssistant.pkg` 即可（或运行 `powershell -NoProfile -ExecutionPolicy Bypass -File .\Copy-InstallEFI.ps1 -TargetDrive <U盘1盘符>: -WithRecovery -ExfatTargetDrive E: -PkgSource D:\Download\InstallAssistant.pkg -SkipUsbBusCheck -Run`，脚本会先核对源大小再复制并回读 SHA-256；`-SkipUsbBusCheck` 是因为目标 E: 是内置盘分区、不是 U 盘）。
4. **U 盘 1（16 GB FAT32）照 §5.4 做**：`Copy-InstallEFI.ps1 -TargetDrive <U盘1盘符>: -WithRecovery -WhatIf` 预览 → 改成 `-Run` 复制 EFI + Recovery。**这一步不要加 `-PkgSource` / `-ExfatTargetDrive`**（pkg 已经在内置临时分区里了）。若 U 盘 2 也想做成备份启动盘，格式化成 FAT32 后再对它做一遍同样命令即可。
5. **Recovery 终端里的变化**（U 盘 1 仍按 §6.1 插着从 U 盘 OpenCore 启动，U 盘 2 不用插；只改“挂载谁、拿谁当锚点”，其余命令与 §7 / §8 完全相同）：
   - `diskutil list disk0`：此时 D:（`Microsoft Basic Data`）因为压缩过 120 GiB，十进制显示约 **222 GB**（不再是 351 GB）；它后面紧跟着一行约 **21.5 GB** 的 `Microsoft Basic Data`、卷标 **`NMINSTALL`**（假设是 `disk0s6`）——这一行才是临时 exFAT 分区。
   - `diskutil info disk0s6` 核对 `Volume Name: NMINSTALL`、大小约 21.5 GB、位于内置盘。
   - **建 APFS 的锚点改成这个临时 exFAT 分区**（它后面才是那 100 GiB 未分配空间）；**先不要挂载它**，直接执行：
     ```bash
     diskutil addPartition disk0s6 APFS MacintoshHD 0
     ```
     （不要把锚点写成 D: 的 `disk0s5`——现在紧挨 D: 后面的是临时分区而不是未分配空间，会报空间不连续/不够。）
   - 然后挂载临时分区并核对 pkg（等价于 §6.2 第 3–4 步）：
     ```bash
     diskutil mount disk0s6
     ls -l /Volumes/NMINSTALL/InstallAssistant.pkg     # 必须是 18389700804
     diskutil info /Volumes/MacintoshHD                  # APFS，约 100 GB
     ```
   - 之后 §8 的三条命令原样执行（路径就是 `/Volumes/NMINSTALL/InstallAssistant.pkg` 和 `/Volumes/MacintoshHD`）。
6. **装完回收这 20 GiB**：等全部安装结束、已经用 OpenCore 正常进入 `MacintoshHD` 桌面之后，回到 Windows → 磁盘管理 → 右键 **`NMINSTALL` 分区 → 删除卷** → 右键 **D: → 扩展卷**（把紧邻的 20480 MB 未分配空间加回来）→ D: 恢复压缩前的容量。删的只是那个临时 exFAT 分区，不会动 MacintoshHD，也不会动 Windows 的 C:。

> 为什么不把 pkg 直接留在 D: 里让 Recovery 读？macOS 对 NTFS 只能只读挂载，遇到 BitLocker/设备加密或脏挂载位还会挂不上，不如 exFAT 稳；也不建议把 pkg 拆成多块分放两个 16 GB U 盘（FAT32 有 4GB 单文件上限，还要在 Recovery 里拼接，麻烦且多一个出错点）。

---

## 6. 从 U 盘启动并进入恢复模式终端

### 6.1 从 U 盘 OpenCore 启动

1. **插好 U 盘**：方案 A 把 **U 盘 1（FAT32 EFI+Recovery）和 U 盘 2（exFAT 安装包）都插上**；方案 B 插好单 U 盘。**USB 鼠标**也插好。笔记本接着电源适配器。
2. 完全关机（在 Windows 开始菜单按住 `Shift` 点“关机”，或者正常关机——前面已关掉快速启动，正常关机即可）。
3. 开机看到 Logo 时**连续点按 `F12`** 进入一次性启动菜单（Boot Menu）。
   - 如果 F12 没反应，开机连按 `F2` 进 BIOS 设置，找 `Boot`（启动）菜单，确认 `Secure Boot` 为 **Disabled**（你本机本来就是关的），保存退出后重启再按 F12。
4. 在启动菜单里选择你的 **U 盘对应的 `UEFI OS` / `UEFI: <U盘品牌>`** 那一项（通常带有 UEFI 前缀，**不要**选 `Windows Boot Manager`——那个是硬盘里的 Windows）。
5. 进入 **OpenCore 启动选择器（Picker）**：
   - 装机 EFI 设置了 `ShowPicker=True`、`Timeout=0`（**不会自动倒计时启动**，停在选择界面等你按键）、`HideAuxiliary=False`（恢复模式等辅助项直接显示）、`ScanPolicy=0`（扫描所有介质，包括 U 盘 Recovery 和内置盘 Preboot）。
   - 用**笔记本键盘方向键**移动高亮条，你会看到类似以下的条目（不同界面文字略有差异）：
     - `EFI` / `Windows Boot Manager` 之类（内置 Windows 项——**现在别选**）
     - **`macOS Base System` 或 `Recovery` 或带 U 盘名字的 Recovery 项**（这就是我们要进的离线恢复环境）
     - 末尾可能有 `Reset NVRAM`（**绝对不要选它**，选它虽然多数设置能从 config 重建，但没必要清 NVRAM 添乱）
   - 选择 Recovery / `macOS Base System` 那一项，按 **回车（Enter）** 启动。
6. 屏幕会进入 **`-v` 详细模式滚屏**（因为我们 `boot-args` 里加了 `-v debug=0x100 keepsyms=1`，会看到一屏屏英文内核日志快速滚动——**这是正常的，方便万一卡死时拍照给我看卡在哪一行**）。滚屏停止后会出现苹果 Logo 和进度条，1–5 分钟内进入 macOS 恢复界面。
   - 若提示选择语言：直接选 **简体中文** 或 **English**（后面终端命令完全一样，下面指南统一给**英文菜单名**并括号备注中文）。

### 6.2 只打开“终端”！顺便手动挂载 exFAT 安装包盘

进入恢复界面后：
1. 顶部菜单栏点击 **Utilities（实用工具） → Terminal（终端）**。
   - **再次提醒：不要点窗口里的“Reinstall macOS Tahoe（重新安装 macOS Tahoe）”！** 那个按钮走精简 Recovery 的联网恢复流程：强制检测 `apple.com` 连通性（失败报 `0xcf`），不支持网页认证网络，而且会把约 18GB 安装数据下载到 Recovery 仅约 5GB 的内存盘里（必然塞爆失败）。我们全程在终端里用 U 盘里的离线安装包操作，不依赖任何网络。
2. 在终端里先列出所有磁盘和分区：
   ```bash
   diskutil list
   ```
   仔细看清输出。你会看到类似结构（**编号 `diskX` 每次可能不同，必须以你屏幕上实际显示的为准**）：
   - **内置硬盘**（`/dev/disk0`（internal, physical），总容量约 **500 GB / 512 GB** 或标 **512,110,190,592** 字节量级，Device Location 显示 `Internal`）：
     ```
     0:      GUID_partition_scheme                        *512.1 GB   disk0
     1:                        EFI EFI                    209.7 MB   disk0s1
     2:                 Microsoft Reserved                 16.8 MB   disk0s2
     3:               Microsoft Basic Data                 159.8 GB   disk0s3   (Windows C:)
     4:                     Apple_Boot / Windows Recovery ~1.0 GB     disk0s4
     5:               Microsoft Basic Data                351.2 GB   disk0s5   (Windows D:)
     ```
     （分区编号 1–5 对应你 GPT 里的 5 个分区；`diskutil list` 中显示的大小是十进制 GB，例如 `D:` 显示约 `351.2 GB` 而不是 326.94 GiB，别被单位迷惑。）
   - **U 盘**：`external, physical`（或者通过容量辨认：你的 FAT32 U 盘只有 4–32GB，exFAT 盘 ≥32GB）。
     找到 exFAT 安装包所在的那一行，它的 `TYPE` 列是 `Microsoft Basic Data` 或 `Windows_NTFS`/`ExFAT`，卷标列（NAME）显示 **`NMINSTALL`**（如果格式化时填了卷标），大小在 32GB 以上，位于最右侧的标识形如 **`disk2s1`**、**`disk3s2`** 等。
     假设它显示为 **`disk2s1`**（**此处只是举例！替换成你自己屏幕上 NMINSTALL 对应的最右一列标识**）。

3. 手动挂载这个 exFAT 分区（Recovery 不会自动挂载 exFAT）：
   ```bash
   diskutil mount disk2s1
   ```
   正常会输出：`Volume NMINSTALL on disk2s1 mounted`。
   如果普通挂载报权限/挂载点错误，用显式挂载点方式：
   ```bash
   mkdir -p /Volumes/NMINSTALL
   diskutil mount -mountPoint /Volumes/NMINSTALL disk2s1
   ```
4. 验证安装包已经能读到、且大小正确：
   ```bash
   ls -lh /Volumes/NMINSTALL/InstallAssistant.pkg
   ls -l /Volumes/NMINSTALL/InstallAssistant.pkg
   ```
   - `ls -lh` 应显示约 **`17G`**（GiB）或 **`18G`**；
   - `ls -l`（长格式）第 5 列精确字节数必须是 **`18389700804`**。如果不是这个精确数字（比如只有几百 MB 或几 GB），说明 `.part` 没拷完或拷错了文件——**停下来回 Windows 重新复制/校验**，不要往下走。

> 提示：Recovery 根目录 `/` 和 `/Volumes/...` 之外的部分临时目录在内存盘里，内存盘只有约 5GB。**不要把 `InstallAssistant.pkg` 复制到 Recovery 桌面或 `/tmp`**！直接从 `/Volumes/NMINSTALL/InstallAssistant.pkg` 读取即可，空间无限够。

---

## 7. 在“未分配空间”里创建 APFS 目标宗卷（保双系统的核心一步）

目标：只在第 3.3 步压缩出来的那块黑色**未分配空间**里创建一个**不加密的 APFS 宗卷**，名字就叫 `MacintoshHD`。**绝不格式化整块硬盘，绝不碰任何带 EFI / Microsoft / NTFS / Recovery 字样的已有分区。**

先再执行一次确认：
```bash
diskutil list
diskutil info disk0 | grep -E "Device Node|Internal|Disk Size|Protocol|Device Location"
```
确认你的内置铠侠 NVMe 对应的 `disk` 编号（本机只有一块内置 NVMe，通常就是 **`disk0`**，`Protocol: PCI-Express`、`Internal` 或 `Solid State: Yes`，容量约 512 GB）。下面以 `disk0` 为例，**如果你的内置盘不是 `disk0`（极少见），请把所有示例里的 `disk0` 换成你实际的内置盘编号**。

### 方法 A：磁盘工具 GUI（直观，但有必须检查的安全细节）

1. 顶部菜单栏 **Utilities（实用工具） → Disk Utility（磁盘工具）**。
2. 左上角点 **View（显示） → Show All Devices（显示所有设备）**（必须打开这一项，否则看不到物理硬盘下面的“未分配空间”，很容易误擦整块硬盘！）。
3. 左侧树状列表展开内置物理硬盘（标识通常是 `KBG40ZNV512G` 或 `APPLE SSD` 之外的 `KIOXIA`/`KBG...`，容量约 512 GB）。
   - 在它下面，你会看到各个**现有分区**以及最后一个标为 **`(free space)` / `（可用空间）` 或 `未分配`** 的行。
   - **单击选中那一行 `（可用空间）` / `(free space)` 本身**（它的容量应该正好是 **100 GB 或 110 GB 左右**，也就是你刚才压缩出来的大小；如果选中的是整块 `KBG40ZNV512G Media` 物理盘或某个有名字的 Windows 分区，点上方 `+` 之前要三思）。
4. 点工具栏 **`+`**（添加分区）按钮。
5. **⚠️ 关键安全检查——看弹窗里的 `Scheme（方案）` 下拉框：**
   - ✅ **安全情形**：`Scheme` 下拉框是**灰色不可选**状态（显示 `GUID Partition Map` 灰字，或者根本不弹出 Scheme 选项）。这说明磁盘工具只是在选中分区的后面插入一个新分区，不动分区表方案，**不会抹掉现有分区**。继续下一步。
   - ❌ **危险情形**：如果弹窗里 `Scheme` 下拉框是**亮的、可以点击切换（例如可以选 GUID Partition Map / APM / MBR）**，或者顶部标题写的是 **“Erase（抹掉）整个 Media”**——**立刻点 `Cancel（取消）` 退出！** 这表示你选中的是整块物理磁盘而不是 `(free space)`，一旦点继续会连同 Windows 5 个分区一起清空！回到左侧重新仔细选中灰色的 `(free space)` 行再点 `+`（如果界面怎么选都亮 Scheme，别纠结 GUI，直接取消，改用下面的 **方法 B 终端命令**，更精确）。
6. 在确认安全的弹窗中填写：
   - `Name`（名称）：**`MacintoshHD`**（一字不差，后面命令要用这个名字）
   - `Format`（格式）：**`APFS`**（不要选 `APFS (Case-sensitive)`，不要选 `APFS (Encrypted)`——**不加密、不区分大小写**，最简单可靠）
   - `Size`（大小）：保持默认最大可用（填满这块未分配空间）即可
7. 点 **Add（添加）**，等几秒钟进度条走完点 `Done（完成）`。
8. 回到终端验证结果：
   ```bash
   diskutil list
   diskutil info /Volumes/MacintoshHD
   ```
   确认 `diskutil info` 输出里：
   - `Type (Bundle): apfs`（或 `Partition Type: Apple_APFS`）
   - `Volume Name: MacintoshHD`
   - `Device Node: /dev/disk0s...`（在 `disk0` 内置盘上，总容量约 `107.4 GB` / `118.1 GB` 量级，取决于你压了 100 还是 110 GiB）
   - 确认 `diskutil list` 里原来的 `EFI`、`Microsoft Basic Data`（Windows 的 C 和 D）大小**完全没变**！

### 方法 B：终端命令（推荐，不会选错对象，一步精确创建）

`diskutil addPartition` 的作用已直接从本机 Recovery 的 `diskutil` 二进制帮助文本核实：

> `diskutil addPartition MountPoint|DiskIdentifier|DeviceNode <fileSystemPersonality> <volumeName> <size>|0`
> 新分区会**紧接在你指定的那个已有分区的末尾之后**（在它后面的连续空闲空间里）创建；`<size>` 填 `0` 表示“填满后面所有连续未分配空间”（fit-to-fill）。它**只在这块未分配空间里新建并格式化新分区**，不会改动你指定分区的内容。

因为第 3.3 步你是对 `D:` 压缩卷，而未分配空间**紧贴在 `D:` 后面**，所以我们只要指定**紧挨着这块未分配空间前面的那个分区**（就是 `D:` 所在的分区，通常是 `disk0s5`）即可。

**操作步骤（绝不硬编码分区号，按屏幕读数填）**：

1. 运行：
   ```bash
   diskutil list disk0
   ```
2. 看你的屏幕上哪一行是 Windows 的 `D:`（NTFS / Microsoft Basic Data，大小约 **351 GB** 十进制，注意区别 `C:` 是约 **160 GB** 十进制）：
   - 假设输出最后一行分区是 `5: Microsoft Basic Data 351.2 GB disk0s5`，那么它后面的未分配空间大小约 `107.4 GB`（100 GiB）或 `118.1 GB`（110 GiB）。
   - 如果 `D:` 后面还有别的分区（理论上本机不会，因为你压的是最后一个分区 D），**停下来核对**。
3. 用 `diskutil info disk0s5` 再核实一次（把 `disk0s5` 换成你刚确认的 `D:` 分区标识）：
   - `Volume Name` 显示 `软件` 或 `D`（或为空但 `File System Personality: NTFS`）；
   - `Partition Size` 约 351 GB（或 351,2xx,xxx,xxx 字节）——**确认不是 159.8 GB 的 `C:`，更不是 209.7 MB 的 EFI**！
4. 确认无误后，执行（把 `disk0s5` 替换为你确认的 **`D:` 分区**标识；末尾的 `0` 表示用满剩余未分配空间）：
   ```bash
   diskutil addPartition disk0s5 APFS MacintoshHD 0
   ```
   （在 zsh/bash 里单写 `%` 没问题；如果你看到 `diskutil addPartition disk0s5 %Apple_APFS% %noformat% 0` 这种写法，那是另一个等价形式，但**直接用上面 `disk0s5 APFS MacintoshHD 0` 最直观**，它会直接格式化成名为 `MacintoshHD` 的 APFS 宗卷。）

5. 执行完检查：
   ```bash
   diskutil list
   diskutil info /Volumes/MacintoshHD
   ```
   看到 `/Volumes/MacintoshHD` 已经挂载（`Mount Point: /Volumes/MacintoshHD`）、格式为 `apfs`、大小约 100–120 GB，且 Windows 各分区大小毫发无损，就可以进入正式安装。

> 如果 `diskutil addPartition` 提示空间不连续（错误里含 `not enough space` / `contiguous`）：说明你指定的那个分区后面不是紧挨未分配空间（比如中间隔了 WinRE 分区）。此时改用“对未分配空间本身建容器”的形式前**务必先回 Windows 磁盘管理核对**。在本机 `D:` 是最后一个分区、直接从 `D:` 压缩的前提下不会遇到这个问题。

---

## 8. 执行离线安装（三条核心命令 + 兜底方案）

### 8.1 正式执行安装

保持 U 盘插着，确认 `/Volumes/NMINSTALL/InstallAssistant.pkg` 已挂载且字节数正确（§6.2）。在 Recovery 终端**逐段复制粘贴执行**（每段等它跑完看输出，不要一口气盲敲）：

```bash
# 1. 确认安装包存在且精确字节数为 18389700804
ls -l /Volumes/NMINSTALL/InstallAssistant.pkg
```

```bash
# 2. 确认目标卷是刚建好的 MacintoshHD，且是 APFS
TARGET="/Volumes/MacintoshHD"
diskutil info "$TARGET"
```
核对 `Mount Point: /Volumes/MacintoshHD`、`Type (Bundle): apfs`、容量约 100–120GB 后继续：

```bash
# 3. 用系统原生 PackageKit 把 InstallAssistant.pkg 安装到目标卷
/usr/sbin/installer -pkg /Volumes/NMINSTALL/InstallAssistant.pkg -target "$TARGET"
```

- 这一步会把 `.pkg` 里的 `Payload` 解压成 `/Volumes/MacintoshHD/Applications/Install macOS Tahoe.app`，然后由 `.pkg` 自带的安装脚本把 18.39GB 的 `.pkg` 自身复制为 `SharedSupport.dmg`。
- 在 exFAT U 盘读取 + NVMe 写入的情况下，耗时大约 **5–20 分钟**。期间终端可能只滚动几行 `installer: Package name is ...`、`installer: Installing at ...`、`installer: Preparing for installation…` 然后长时间看似安静——**只要硬盘灯/风扇在动，或者时间没超过 25 分钟，不要关窗口、不要按 Ctrl+C！**
- 看到 **`installer: The install was successful.`** 表示解包与复制成功。

接着检查生成的 `.app` 和 `SharedSupport.dmg`：

```bash
APP=$(ls -d "$TARGET"/Applications/Install\ macOS*.app 2>/dev/null | head -1)
echo "APP=$APP"
ls -lh "$APP"
ls -lh "$APP/Contents/SharedSupport/SharedSupport.dmg"
```

### 8.2 如果 `SharedSupport.dmg` 不存在（手动兜底，30 秒解决）

如果上面最后一条 `ls` 提示 `No such file or directory`，说明自动复制脚本没跑或没写成，直接从已经验证过的 U 盘 `.pkg` 手动复制一份（等价于它的安装后脚本逻辑）：

```bash
mkdir -p "/Volumes/MacintoshHD/Applications/Install macOS Tahoe.app/Contents/SharedSupport"
cp "/Volumes/NMINSTALL/InstallAssistant.pkg" "/Volumes/MacintoshHD/Applications/Install macOS Tahoe.app/Contents/SharedSupport/SharedSupport.dmg"
ls -lh "/Volumes/MacintoshHD/Applications/Install macOS Tahoe.app/Contents/SharedSupport/SharedSupport.dmg"
```
确认复制出来的是约 `17G`（精确 18,389,700,804 B）即可。复制时 U 盘灯闪一阵是正常的。

### 8.3 启动真正的系统安装器 `startosinstall`

确认 `$APP` 变量仍然有效（如果中途重开过终端窗口，`APP` 和 `TARGET` 变量会清空，重新执行一次下面的前三行即可）：

```bash
TARGET="/Volumes/MacintoshHD"
APP=$(ls -d "$TARGET"/Applications/Install\ macOS*.app 2>/dev/null | head -1)
echo "APP=$APP"
ls -l "$APP/Contents/Resources/startosinstall"
```

然后执行**核心离线安装命令**（注意：**没有任何 `--eraseinstall`，不会清空 MacintoshHD，更不会碰 Windows**）：

```bash
"$APP/Contents/Resources/startosinstall" --agreetolicense --volume "$TARGET" --nointeraction
```

参数解释（让你知道为什么带这几个、不带另外几个）：
- `--agreetolicense`：同意许可协议，否则 `--nointeraction` 会停在许可确认上。
- `--volume "$TARGET"`：指定装到 `MacintoshHD`（即刚才建在 D 盘后面未分配空间上的 APFS 宗卷）。
- `--nointeraction`：非交互自动往下走（仍会自动重启进入后续阶段）。
- **绝不加**：`--eraseinstall`（会抹盘）、`--installpackage`、`-b`/`--rebootuuid`（指定引导 UUID，跨 OC 容易引导错）、`--seed`（Beta 种子）。

**为什么这条命令在你机器上能离线跑通**（对应代码级核查结论）：
- `installType=0`：因为 `Install macOS Tahoe.app` 来自目标宗卷本地安装（`_pathForInstallerDocument` 非空），安装器会把 `installType` 设为 `0`，**跳过在线下载 `OSISDownloadOperation` 和挂载在线共享镜像 `OSISAttachSharedSupportOperation`**，直接用本地 `SharedSupport.dmg`。
- `csr-active-config = 0x843`：安装器里的 `OSISNonRootTargetAllowedByCSR` 会检查 SIP/CSR 配置里的特定 bit（`0x40`/`0x10`/`0x100` 为 1 表示允许非根目标卷安装）。我们预先设好的 `0x843` 正好打开这个许可，使 `--volume` 指向非启动宗卷不被 SIP 拒绝。
- `__OSIS_DISABLE_SECUREBOOT = YES`：让 `OSISUtilities personalizationRequired` 返回 0，从而**跳过 `OSISPersonalizeOperation` 联网请求 Apple TSS 服务器签名**（没有 T2 的 PC 本来也不需要，但联网请求超时会导致离线安装卡死/失败）。

### 8.4 安装过程需要多久、会发生什么、看什么日志

- 命令发出后，终端会打印 `Preparing to run macOS Installer...` 以及进度百分比（或周期性日志），随后进入准备阶段，接着**自动重启**。
- 整个过程通常 **30 分钟到 1.5 小时**（Tiger Lake-H 笔记本 + 非硬件加速早期阶段 + 跨 U 盘 Preboot 阶段），期间会**自动重启 2–4 次**。
- 想实时看详细安装日志，**不要打断正在跑的 `startosinstall` 主窗口**：你可以从顶部菜单再开一个终端窗口（`Shell → New Window` 或 `Utilities → Terminal` 新开一个标签），运行：
  ```bash
  tail -f /var/log/install.log
  ```
  看到满屏 `osinstallersetupd` 或 `OSIS...` 日志滚动说明在正常干活。按 `Ctrl+C` 只是退出 `tail` 看日志，**不会停止安装**，但主窗口里的 `startosinstall` 在准备完成前不要动它。

### 8.5 如果 `startosinstall` 报错怎么办（按报错对症处理）

| 现象 / 报错关键词 | 原因与处理 |
|---|---|
| `startosinstall` 一运行就报 `non-root target` / `not allowed` / `SIP` / `CSR` 相关错误 | 检查 NVRAM 里的 `csr-active-config` 是否被改回去了。**Recovery 终端默认就是 root，且镜像里没有 `sudo` 命令（加 `sudo` 会报 `command not found`），直接运行 `nvram`**：<br>查看：`nvram csr-active-config`（字节 `43 08 00 00` 中 `0x43` 是可打印字符 `'C'`，所以正常输出是 **`csr-active-config C%08%00%00`**；也可运行 `nvram -X csr-active-config` 看十六进制输出 `0x43080000`）。<br>若值不对，直接执行写入（`%43%08%00%00` 会被 nvram 精确解码为 4 字节 `43 08 00 00`）：<br>`nvram csr-active-config=%43%08%00%00`<br>再用 `nvram csr-active-config` 复查变为 `C%08%00%00` 后，**重启一次 Recovery**（左上角苹果菜单 → 重新启动 → 按 `F12` 选 U 盘 OpenCore → 再进 `macOS Base System`/Recovery；**千万别选 Reset NVRAM**；只要 `EFI-Install` 的 config 没动，OpenCore 每次启动也会按 `NVRAM/Add` 重新写入 `0x843`），重新打开终端用 `nvram -X csr-active-config` 确认输出 `0x43080000` 后再重跑 §8.3。原因：`csr_check` 只认**本次内核启动时**从 NVRAM 读入的 CSR 配置，在同一个 Recovery 会话里改 NVRAM 不会改变正在运行内核的判定 |
| 报 `personalization` / `TSS` / `network` / `internet` / `unable to contact` 超时类错误 | 检查 `nvram __OSIS_DISABLE_SECUREBOOT` 是否显示 `YES`。若为空，直接运行 `nvram __OSIS_DISABLE_SECUREBOOT=YES`（不要加 `sudo`）后重跑 §8.3（这一项安装器读的是实时的 IORegistry 属性，**不需要重启**，与上一行 `csr-active-config` 不同） |
| 报目标卷不支持 / `volume` / `file system` 格式错误 | 确认 `$TARGET` 是 **APFS 且不加密**、且不在外置 U 盘上（`diskutil info "$TARGET"` 核对内部盘和大小），MacintoshHD 里没有预先塞满大文件 |
| `startosinstall` 以其他奇怪参数/兼容性错误退出（试了上面都没用） | **换图形安装器兜底**（它的签名 entitlements 含 `nonroottarget=true` 和 `alloweraseinstall=true`）。注意：精简版 Recovery 里**没有 `open` 命令**（`/usr/bin/open` 只存在于完整 macOS），请**直接运行安装器二进制**（下面前三行会重新设置变量，即使在新开的终端窗口里也能直接粘贴）：<br>```bash<br>TARGET="/Volumes/MacintoshHD"<br>APP=""<br>for d in "$TARGET"/Applications/Install\ macOS*.app; do APP="$d"; break; done<br>echo "$APP"<br>"$APP/Contents/MacOS/InstallAssistant"<br>```<br>它会启动图形安装流程，到“选择要将 macOS 安装到哪个磁盘”界面时，**只选 `MacintoshHD`**（就是你建的那块 100–120GB APFS 分区，千万别选 Windows 分区或整块硬盘，更不要点“抹掉”）。后面同样按 §9 的 F12 引导顺序操作。 |
| 安装中途卡死/重启回到原界面/黑屏不动 | 看屏幕最后一屏 `-v` 或 panic 文字（我们加了 `debug=0x100` 会在 panic 时停住显示完整调用栈而不是自动重启消失）。**用手机拍一张清晰全屏照片**。常见两类：① USB 设备枚举卡住 → 换一个 USB-A 口插 U 盘或拔掉多余 USB 设备只留 U 盘重试；② 显示输出卡住（画面看似死机）→ 等 5 分钟并按 Caps Lock 看灯是否切换，若有响应可继续等或冷启动重选 `macOS Install` |

---

## 9. 重启引导顺序（最关键：装完阶段别选错启动项）

保持 **U 盘 1（FAT32，插着 EFI）一直插在电脑上不要拔**（前几次重启 OpenCore 必须从 U 盘启动！）。U 盘 2（exFAT）在完成 `/usr/sbin/installer` 和 `SharedSupport.dmg` 复制后可以拔掉，也可以一直插着（不碍事）。

每次重启时：

1. **按 `F12`** → 选择你的 **U 盘 UEFI 项**（从 U 盘 OpenCore 引导）。
   - **⚠️ 不要直接回车让电脑自己从硬盘启动**，因为内置硬盘 ESP 上的 `Windows Boot Manager` 只认识 Windows 引导器，不认识 macOS `Preboot`（APFS 快照引导），会直接进 Windows 或找不到系统。
2. 在 OpenCore 选择界面（黑底白字或图标，按方向键选择、回车确认）：
   - **第 1～2 次重启（安装中期）**：列表里会多出一个叫 **`macOS Install`**（有时显示为 `macOS Installer`）的项，通常位于 **`Preboot`** 分区上（OpenCore 副标题/下方小字会标 `PciRoot...` 或 APFS 卷名 `Preboot`）。
     → **用方向键选中 `macOS Install`（注意看下方路径/宗卷是内置盘上的 Preboot，不是 U 盘上的 Recovery），按回车。**
     - **不要**再选 `macOS Base System` / `Recovery`（选了又会回到恢复工具界面）。
     - 万一不小心进了 Recovery，直接点左上角苹果菜单 `Restart`（重启），重新 F12 选 `macOS Install` 即可，不会破坏已写入的数据。
   - **最后一次重启**：`macOS Install` 选项消失，取而代之的是 **`MacintoshHD`**（也在内置盘 `Preboot` 上，OpenCore 会识别为 macOS 系统盘）。
     → **选中 `MacintoshHD`，按回车！** 这次启动会进入新系统的初始化设置向导（OOBE）。
   - 如果 OpenCore 里同时有带磁吸盘/U 盘图标的项，优先选下面标注内置 NVMe 路径（不是 USB `PciRoot` 外接路径）的 `MacintoshHD`。

> 想去 Windows？**任何时候**重启按 `F12` 选 **`Windows Boot Manager`** 都能照常进 Windows，完全不受 macOS 安装影响（双系统并存）。

---

## 10. 首次进入系统向导（OOBE 设置助理）——直接连 Wi-Fi 上网

进入 `MacintoshHD` 后，可能会经历几分钟白苹果进度条（含非加速帧缓冲下的慢速过渡），随后进入“设置助理（Setup Assistant）”。

1. **语言与国家/地区**：选“简体中文”/“中国大陆”（或你习惯的语言）。
2. **键盘布局**：选 **ABC / 美式英语（U.S.）** 或“简体拼音”（输入法不影响键盘识别）。
3. **Wi-Fi 网络页面**：**在这一页直接连你家 Wi-Fi**（装机 EFI 已预装 `ForbiddenItlwm` 原生 Wi-Fi 驱动）：
   - 先等 **10–30 秒**让无线网卡初始化、后台扫描周边信号，列表里会刷出 Wi-Fi 名称（SSID）。选中你家 Wi-Fi → 点“继续/下一步” → **输入 Wi-Fi 密码**（WPA2 或 WPA3 密码）→ 加入。
   - 连上后右上角菜单栏会出现 Wi-Fi 信号图标，直接点“继续”。
   - **连上 Wi-Fi ≠ 必须登录 Apple ID**：联网只是让系统有网络，下一步 Apple ID 页面照样选“稍后设置”（见下条），进桌面后用浏览器/App 照样上网。
   - **如果列表是空的、一直转圈超过 2 分钟、或密码正确却连不上**：**千万别在这一页卡住不动**！点页面下方“**其他选项…**” → “**继续而不使用互联网**”（英文 `Other Options...` → `Continue Without Internet` 或 `Not Now` / `稍后设置`），**先离线进桌面**，然后按 **§11.3 第 3 项（Wi-Fi 使用、排障与保底联网）** 一步步处理——里面有命令行连网、WPA3 兼容参数和保底联网办法。
4. **Apple ID 登录页面**：点“**稍后设置**”（`Set Up Later` / `稍后设置`）→ 弹窗确认“不登录/跳过”。
   - **⚠️ OOBE 阶段绝对不要登录你的主 Apple ID！** 我们用的 `MacBookPro16,2` 是**全新随机生成**的序列号/MLB/ROM/UUID（非真实苹果机器出货五码），用于装机能正常跑，但未验证 Apple 服务信誉，OOBE 阶段强行登录主账号有触发账号风控的风险，也更容易卡在联网验证。先进桌面！
5. **定位服务 / 触控 ID / Siri / 分析与改进 / 屏幕使用时间**：
   - 全部点“**稍后再说**”、“**暂不启用**”、“**跳过**”或关闭勾选。
   - 触控 ID 页面直接跳过（本机指纹在 macOS 下不可用）。
6. **创建本地电脑账户**：
   - 起一个好记的英文名（例如小写拼音，作为登录用户名）和**好记的本地密码**（可以先设简单点如 `123456` 或你喜欢的密码，进系统后能改；装软件、执行 `sudo` 都要用它）。
   - 提示“允许这台电脑用于查找我的 Mac”等选项全部取消勾选。
7. 点“继续”等几十秒到 2 分钟，进入 macOS 桌面！
   - **此时鼠标**：用你的 **USB 鼠标**（触控板还没开）。
   - **画面很卡、动画像幻灯片**：正常！`WhateverXe` 只加载了基础 kext，没装 `WhateverXe Graphics` 硬件加速包，当前是 CPU 线性帧缓冲渲染，能进桌面、能读写硬盘、能用 Wi-Fi 联网就已经达成核心目标。
   - **如果黑屏但鼠标能动/或彻底黑屏**：这是 `MacBookPro16,2` 在非 Metal 帧缓冲下偶发的桌面合成器黑屏现象（社区 #86 类似情况）。先耐心等 3–5 分钟；试试动鼠标看有没有箭头、按一下大写锁定键 `Caps Lock` 看键盘灯亮不亮；若 5 分钟仍全黑，长按电源键强制关机（或短按电源键再按回车），开机 **`F12` → U 盘 OpenCore → 选 `MacintoshHD`** 冷启动一次，一般就能正常进桌面。若反复黑屏，拍照/记录给下一步排查（注意本套用的是 WhateverXe、没有 WhateverGreen，`-igfxvesa` 对它**无效、不要加**；确需隔离显卡加速排查时，可在 `NVRAM/Add` 的 `boot-args` 末尾临时加 WhateverXe 自己的 `-wex-noaccel`（只关掉加速请求、保留帧缓冲显示，桌面会很卡），测完务必删除；其余按 `EFI-使用说明.md` 的 WhateverXe/回退章节处理。多数情况第二次冷启动即恢复）。

---

## 11. 进入 macOS 桌面后的收尾与驱动补装（按顺序做）

现在你已经**进入系统**了（Wi-Fi 驱动也已预装，正常情况进系统就能上网）。以下每一步做完确认正常再进下一步，**一次只改一组驱动**，改出问题方便回退。

### 11.1 清理安装残留并清理“装机专用”临时 NVRAM 开关

进 macOS 桌面后，打开“终端”（`Terminal.app`）：

1. **删掉 `/Applications/Install macOS Tahoe.app`（立省约 18.4 GB 空间）**
   推荐直接在 **访达（Finder）→ 应用程序 → Install macOS Tahoe** 右键“移到废纸篓”（输入你刚设的本地密码），然后在废纸篓上右键“清倒废纸篓”。
   （**确认自己已经稳稳进入 `MacintoshHD` 桌面后再删**，安装完成后它就不再需要了。）

2. **还原 NVRAM 里的临时装机开关（去掉 `__OSIS_DISABLE_SECUREBOOT` 和过高的 CSR）**
   原因：装机版 config 里 `NVRAM/Delete` 已经列了 `__OSIS_DISABLE_SECUREBOOT`，`NVRAM/Add` 也写了它。正确做法是**改 config.plist**（而不是手动改 NVRAM，因为每次 OC 启动都会重写 Add 里的值）：
   - 用 OpenCore Configurator 或 ProperTree 打开**即将长期使用的 EFI 的 `config.plist`**（见 11.2 的内置盘拷贝，建议后续直接基于你原有的 `EFI\` 日常配置去补全驱动，装机 `EFI-Install` 的使命已经完成）：
     - 删除 `NVRAM → Add → 7C436110-AB2A-4BBB-A880-FE41995C9F82` 里的 `__OSIS_DISABLE_SECUREBOOT` 条目（`Delete` 列表里保留它，这样下次启动 OC 会顺手把旧变量从 NVRAM 抹掉，干干净净）。
     - 把 `csr-active-config` 从 `<data>` `43080000`（`0x843`）改回 **`03080000`**（即 `0x803`）。`WhateverXe` 硬件加速包里社区配置用的是 `0x803` 且 AMFI 保持开启（配合 `AMFIAnchor`），不需要一直开着 `0x843` 的非根安装放宽权限。`0x803` 和 `0x843` 都包含 `0x1`（允许加载未带 Apple 签名的 kext），所以**改回 `0x803` 不会影响 `ForbiddenItlwm` Wi-Fi 驱动加载**。
     - **如果你装完直接改用日常 `EFI\` 引导（§11.3 用法 B）**：日常 `config.plist` 的 `NVRAM/Add` 和 `NVRAM/Delete` 里本来都**没有** `__OSIS_DISABLE_SECUREBOOT`，所以 OpenCore 不会帮你删掉安装期间写进 NVRAM 的 `YES`。请在进入完整 macOS 后打开“终端”执行一次 `sudo nvram -d __OSIS_DISABLE_SECUREBOOT`，再用 `nvram __OSIS_DISABLE_SECUREBOOT` 确认提示找不到该变量（或临时把 `__OSIS_DISABLE_SECUREBOOT` 加进日常 config 的 `NVRAM/Delete`，用 OpenCore 重启一次后再删除它）。继续用装机 `EFI-Install`（用法 A）且按上面保留 `Delete` 的，下次用它启动会自动清掉，无需手动执行。
     - **⚠️ 时机红线**：`csr-active-config` **只在确认全部安装阶段结束、已经稳定进入桌面之后才能改**！如果你正处于 `macOS Install` 多次重启的安装中途（还没进 OOBE/桌面），**绝对不要动它**，否则后续阶段可能因为非根目标检查未通过而报错。其实保持 `0x843` 不降下来也完全能正常用，改回 `0x803` 只是为了收紧权限。
     - 如果想顺便把启动界面调简洁：装完不再需要 `HideAuxiliary=False` 或 `Timeout=0`，可改回日常偏好；`boot-args` 里的 `-v`（啰嗦滚屏）在系统稳定后也可去掉（建议保留 `debug=0x100 keepsyms=1` 方便排错）。

### 11.2 把 OpenCore 搬到内置硬盘的 EFI 分区（脱离 U 盘也能启动）

现在每次都要按 `F12` 选 U 盘才能用 OC 引导 macOS。搬进内置盘 ESP 后，不按 F12 也能用 OC（甚至直接在 OC 里选 `MacintoshHD` 或 Windows，Windows Boot Manager 原样保留）。

macOS 默认不会挂载内置 ESP，在终端手动挂载（假设内置 ESP 是 `disk0s1`，**先用 `diskutil list` 和 `diskutil info` 核对是约 210 MB / 200 MiB 的 EFI 分区再操作**）：

```bash
diskutil list
# 核对标识：Size ~209.7 MB (200 MiB) 且 TYPE 为 EFI 的那个分区
diskutil info disk0s1
# 确认 Volume Name 为 EFI、Protocol PCI-Express、内部盘后再挂载：
sudo diskutil mount disk0s1
```

挂载后桌面会出现一个名为 **`EFI`** 的磁盘图标（位于 `/Volumes/EFI`）。用访达打开它，你会看到里面已经有 **`EFI/Microsoft/`**（以及可能的 `EFI/Boot/`、`EFI/Microsoft/Boot/` 等 Windows 启动文件）：

- **⚠️ 绝对红线**：**不要删除或覆盖 `/Volumes/EFI/EFI/Microsoft` 和 `/Volumes/EFI/EFI/Boot` 里的任何 Windows 文件！** 否则 Windows 无法启动。
- 用 U 盘里的 `EFI/OC` 文件夹和 `EFI/BOOT` 文件夹复制进去：
  - 内置 ESP 的 `EFI/` 下会新增一个 `OC` 文件夹，与已有的 `Microsoft` 文件夹**并排共存**（就像 U 盘上的 FAT32 一样，`EFI/OC` + `EFI/Microsoft` + `EFI/BOOT` 互不干扰）。
  - 如果内置 `EFI/BOOT/BOOTx64.efi` 已经存在且属于 Windows 的 fallback bootx64，先确认再覆盖；通常只要把 `OC` 文件夹放进 `EFI/` 并在 BIOS 里把 OpenCore 加为启动项即可（OC 自带 `LauncherOption='Disabled'`，不会主动去改 NVRAM 的 `BootOrder` 抢第一启动项，这对你保留 Windows 反而是好事）。
- 进 BIOS（开机 `F2`）在 `Boot Order`（启动顺序）里添加/选择指向 `EFI\OC\OpenCore.efi` 的启动项（或用 `EFI\BOOT\BOOTx64.efi`），排在 `Windows Boot Manager` 前面或后面随你喜好：
  - 排在前面：开机默认进 OpenCore 选择菜单（可在 OC `config.plist` 里设 `Timeout=5` 让它 5 秒默认进 `MacintoshHD`，方向键随时可选 Windows）。
  - 排在后面（保留 Windows 默认启动）：平时开机直接进 Windows，想用 macOS 时按 **`F12` 选 `OpenCore` / UEFI OS 项**即可。对双系统最稳妥。
- 完成后弹出 EFI 盘并**拔掉所有 U 盘**测试一次：重启按 `F12` 选内置硬盘的 OpenCore 项能进 `MacintoshHD`，选 `Windows Boot Manager` 能进 Windows，才算完全独立。

### 11.3 后续驱动怎么接回你原有的日常方案（重要路线图）

你硬盘 `D:\Desktop\黑苹果\` 下已经有一套现成的日常 `EFI\`（含 `EFI-使用说明.md`）和独立 MX450 实验方案 `EFI-NullMoth\`（含 `EFI-NullMoth-使用说明.md`）。现在装机 `EFI-Install` 本身已经把「进系统 + Wi-Fi 上网」配齐了，你有两种用法：
- **用法 A（最稳，建议先用它保住网络）**：继续用 `EFI-Install`（拷进内置 ESP 后脱离 U 盘启动），先确认桌面能进、Wi-Fi 能上网，然后**在 `EFI-Install` 的 `config.plist` 上小步添加**显卡加速和触控板。
- **用法 B（直接用你原来的日常 `EFI\`）**：日常 `EFI\` 里触控板、蓝牙、声卡、`ForbiddenItlwm` 等本来就已经配成一套了，可以直接用日常 `EFI\` 引导（同样建议先拷到 U 盘测试能进系统再放进内置 ESP；**注意日常 config 的 `NVRAM/Delete` 里没有 `__OSIS_DISABLE_SECUREBOOT`，首次进桌面后要按 §11.1 用 `sudo nvram -d __OSIS_DISABLE_SECUREBOOT` 手动清掉它**）。

**无论走 A 还是 B，记住两条铁律**：① **最终生效的那份 `config.plist` 里，`ForbiddenItlwm` 只能有一份启用项，绝不能同时启用 `itlwm.kext` 或 `AirportItlwm.kext`**；② 改 U 盘上的配置出问题不影响另一份，随时可以用另一份 U 盘引导救回来。

结合已有文档与本机未实测项，建议顺序（每步前先把当前能进系统的 `EFI\OC` 备份一份到 U 盘或 `D:` 盘）：

1. **先稳住核显硬件加速（最重要，决定桌面卡不卡）**
   - 你日常 `EFI\OC\Kexts` 里已有 `AMFIAnchor` 0.1.2 + `AMFIAnchorInjector`（配合 `csr-active-config = 0x803` 保持 AMFI 开启），`WhateverXe` 0.9.0 也已具备。
   - 缺的是 **`WhateverXe Graphics` 0.4.6**（b00t0x 的显卡加速用户态/框架补丁包）安装到 `/Library` 并重建 AuxKC。具体命令和说明见你已有的《`EFI-使用说明.md`》。
   - **注意本机是 H35 96EU（`8086:9A49`），而 WhateverXe 作者笔记本实测的是 48EU**，所以 96EU 属于“未验证”：装 Graphics 包时严格按你现有文档流程；文档里提到的 `-wex-tgl-edp-keep`（保留 eDP 内屏参数）和回退手段也要一并了解。装机版 `boot-args` 已经带了 `-wex-tgl-edp-keep -igfxdvmt -disablegfxfirmware -allow3d`，切回日常 EFI 时对照现有文档里的 `boot-args` 统一，不要两边参数冲突。
   - 如果装完 Graphics 包后内屏黑屏：先外接/冷启动测试或回退 AuxKC（按你《EFI-使用说明.md》的回退章节操作），不要连续瞎改。

2. **触控板 ELAN230D（I2C）——必须“一整套”一起开，不能只开一半**
   - 装机版刻意只关了触控板相关的一半，是为了防卡死。进系统后开启时必须**作为一整套同时恢复**（参考你原有的日常 `EFI\OC\config.plist`，里面已经是配好的一套）：
     1. `VoodooI2C.kext`（含 `VoodooI2CServices`、`VoodooGPIO`、`VoodooInput` 插件）+ `VoodooI2CHID.kext` 加入 `Kernel/Add` 并 `Enabled=True`（同时确保文件夹在 `Kexts/` 下）；
     2. `ACPI/Add` 里 `SSDT-GPI0.aml` 改为 `Enabled=True`（它负责把 `GPI0` 的 `_STA` 切给 Darwin 或改名）；
     3. `SSDT-XOSI.aml` 改为 `Enabled=True` **并且**把 `ACPI/Patch` 里对应的 `_OSI` → `XOSI` 补丁（`Enabled`）同步打开；
     4. `boot-args` 若原有 `-vi2c-force-polling` 按你日常配置保留。
   - 原理：只开 `SSDT-GPI0` 不开 `XOSI`/`_OSI` 补丁会导致 I2C 控制器或 `TPD0` GPIO 描述符不匹配（卡死/触控板无反应）；只开 XOSI 不开 GPI0 同样不匹配。**日常 `EFI\` 里这 4 项是现成的完整组合**，优先直接对照原配置恢复。
   - 若开启后开机卡死在苹果 Logo（`-v` 停在 `VoodooI2C` 或 `AppleIntelI2C` / `GPI0` 字样）：用 U 盘里保留的**装机版 `EFI-Install`** 启动进 `MacintoshHD`，挂载内置 ESP 把日常 config 里这几项改回 `Enabled=False` 即可救回来（这就是保留装机 U 盘当“救援盘”的价值——**建议这张装机 U 盘留着先别格式化**）。

3. **Wi-Fi（AX201 `8086:A0F0`）——已预装 `ForbiddenItlwm`，无需再装驱动，这里是连网与排障指南**

   **正常连网方式（无需 HeliPort）**
   - **图形界面（首选）**：点屏幕右上角菜单栏的 **Wi-Fi 扇形图标**（或「系统设置 → Wi-Fi」），打开 Wi-Fi 开关，在列表里选中你家网络名称，输入密码点“加入”即可。如果密码框弹出慢，等十几秒（当前无 Metal 硬件加速，界面动画卡是渲染问题，不是网络问题）。
   - **终端命令行（图形界面卡或列表刷不出时用）**：打开「启动台 → 其他 → 终端」，依次执行：
     ```bash
     # 1. 查看 Wi-Fi 对应的接口名（找到 Hardware Port: Wi-Fi 那一行，记下它的 Device，通常是 en0）
     networksetup -listallhardwareports

     # 2. 连接 Wi-Fi（把下面 en0 换成上一步看到的接口名；引号里分别填你的 Wi-Fi 名和密码）
     networksetup -setairportnetwork en0 "你的WiFi名称" "你的WiFi密码"

     # 3. 等 5~10 秒后检查是否拿到 IP 地址、能否真正访问互联网
     networksetup -getairportnetwork en0
     ipconfig getifaddr en0
     ping -c 4 223.5.5.5
     curl -I --max-time 10 https://www.baidu.com
     ```
     - **密码含特殊字符时改用单引号**：上面的双引号 `"..."` 在 zsh 里仍会展开 `$`、反引号、`\` 等；如果 Wi-Fi 名称/密码含 `$`、反引号（`` ` ``）、`"` 或 `\`，请改用**单引号**包住（单引号内不做任何展开），例如 `networksetup -setairportnetwork en0 '你的WiFi名称' '你的WiFi密码'`（密码本身含单引号时，用 `'\''` 把单引号拼进去）。
     - `ipconfig getifaddr en0` 打印出 `192.168.x.x` 之类地址 + `ping 223.5.5.5` 有回复 = 网络已通。
     - 如果 IP 能 ping 通但 `curl` 报证书/域名错误：多半是**系统时间不准**导致 HTTPS 证书校验失败。去「系统设置 → 通用 → 日期与时间」打开“自动设置日期与时间”，或在终端跑 `sudo sntp -sS time.apple.com` 对时后再试（若提示命令不可用，在「系统设置 → 通用 → 日期与时间」里手动把日期时间改准即可）。
     - 如果系统里开着代理软件（如 Clash 的 TUN/增强模式），**排查网络时先退出代理软件**，排除虚拟网卡路由抢占造成的“Wi-Fi 显示已连接但网页打不开”。

   **Wi-Fi 不正常时的诊断命令（在完整 macOS 的“终端”里跑，把输出发给我）**
   ```bash
   sw_vers
   kmutil showloaded | grep -i -E "itlwm|80211"
   ioreg -l -w0 | grep -i -E "AirportItlwm|ForbiddenItlwm|ItlwmAWDLBuildCheck"
   ioreg -l -w0 | grep '"built-in"'
   system_profiler SPAirPortDataType
   log show --last 10m --style compact --predicate 'eventMessage CONTAINS[c] "itlwm" OR eventMessage CONTAINS[c] "ForbiddenItlwm"'
   ```
   （最后一条 `log show` 跑十几秒才出结果属正常；若提示权限受限可在前面加 `sudo `。）

   （注意：驱动启动后会把自身节点上的 `built-in` 覆写成 1 字节 Data `<00>`（`AirportItlwm` 与 `IOPCIEDeviceWrapper` 都会），所以在 `ioreg` 里看到 `<00>` 是正常现象，**不代表** `config.plist` 的 `DeviceProperties` 没写进去，也不能用 `built-in` 判断驱动是否加载——请以 `kmutil showloaded` 和日志为准。）

   **按现象对症处理（按顺序试，每改一项重启一次测试）**
   1. **Wi-Fi 图标显示“未安装 Wi-Fi 硬件”/开关灰色，或 `kmutil showloaded` 里看不到 `ForbiddenItlwm`**：
      - **先做彻底冷启动（解决 AX201 固件卡死最常见）**：关机 → **拔掉电源线** → 长按电源键 10 秒放电 → 等 30 秒 → 插回电源开机。不要只做“重启”（从 Windows/Linux 热重启过来时 AX201 可能残留 PCIe 电源状态）。
      - 检查 `config.plist`：
        - `Kernel → Add` 里 `ForbiddenItlwm.kext` 的 `Enabled` 为 `True`，`MinKernel = 25.0.0`、`MaxKernel = 25.99.99`；
        - **没有**同时启用 `itlwm.kext` 或 `AirportItlwm.kext`；
        - `Kernel → Block` 里**没有** `com.apple.iokit.IOSkywalkFamily`（OpenCore Legacy Patcher 的 Modern Wireless 补丁残留会屏蔽它，本机没做 OCLP 一般没有）。
        - 本套装机 EFI 已经配好了这三处，**主要是当你切回/混用其他 config 时去核对**（`DeviceProperties` 的 `built-in` 只是属性标记，不是加载条件，也没法用 `ioreg` 里的值判断驱动是否加载——见上面诊断命令后的说明）。
   2. **能搜到 Wi-Fi 但连不上、提示密码错误或频繁掉线（路由器 WPA3 兼容问题）**：
      - 本版 0.8.0-alpha.2 在 Wi-Fi 6 网卡上**默认开启 WPA3（SAE/H2E）**。部分国产路由器在「WPA2/WPA3 混合」或「WPA3 纯模式」下握手兼容性不佳。
      - **先试不改系统的方法**：进路由器后台，把该 Wi-Fi 的安全模式临时改成 **WPA2-PSK（AES）** 再连。
      - **或加官方启动参数关闭 WPA3**：用文本编辑器/ProperTree 打开当前引导用的 `config.plist`，找到 `NVRAM → Add → 7C436110-AB2A-4BBB-A880-FE41995C9F82 → boot-args`，在末尾**先加一个空格再追加** `-itlwmnowpa3`（例如末尾变成 `... -igfxdvmt -itlwmnowpa3`），保存重启后再连 Wi-Fi。
   3. **确认 SIP/CSR 没有挡住这个未签名的 kext**：
      - `ForbiddenItlwm` 是社区编译、没有 Apple 签名的二进制，它依赖 `csr-active-config` 里的 `0x1` 位（`CSR_ALLOW_UNTRUSTED_KEXTS`）加载。默认的 `0x843` 和建议改回的 `0x803` **都已经带 `0x1`**，所以这两种值都兼容。
      - **不要为了 Wi-Fi 去把 SIP 全关掉，也不要在 `macOS Install` 安装中途改 `csr-active-config`**（只有完全装完进桌面后才能调整）。检查当前值可在终端运行 `nvram csr-active-config` 查看（输出 `csr-active-config C%08%00%00` 对应 `0x843`，输出含 `%03%08%00%00` 对应 `0x803`，两者都含允许第三方 kext 的 `0x1` 位，均可正常用）。
   4. **诚实预期与“万一驱动在这台机器上起不来”的保底联网办法**：
      - **已验证的部分**：驱动文件与官方 `0.8.0-alpha.2` 发布包逐字节一致；官方 INSTALL 明确写出支持目标系统 `26.7.5 (25G450)` 并有用户报告在 `25G450` 可用；本机 AX201 设备 ID `8086:A0F0` 在驱动的 `IOPCIMatch` 列表内；内核版本区间、设备 ID 匹配、SIP 配置、1,143 个外部符号依赖都已对照核实通过（`built-in` 不是官方要求项，仅作属性标记保留）。
      - **未实测的部分**：这套配置还没在你这台 AX201 + `25G450` 真机上启动过（作者自己的实测机是 AX211）。**绝大多数情况预装即可直接连网**，但万一它在你这台机器上加载后扫不到热点或不工作，按下面顺序保底联网（**先保证能上网，再慢慢调 Wi-Fi**）：
        - **保底 1：iPhone USB 热点（手边有 iPhone 时最快，进完整 macOS 后免装软件）**
          用数据线把 iPhone 接到笔记本 USB 口 → iPhone「设置 → 个人热点」打开“允许其他人加入” → 手机上弹“信任此电脑”点**信任**并输入锁屏密码 → Mac 上如果弹“允许配件连接”点**允许** → Mac 的「系统设置 → 网络」里会出现 **iPhone USB** 接口，稍等十几秒自动联网。系统内核集合里已确认带有 `AppleUSBNCM`（`com.apple.driver.usb.cdc.ncm`）驱动。
          （注意：这要求你已经**进入完整 macOS 桌面**。在精简 Recovery 里 iPhone 信任授权弹窗处理不了，不要指望在 Recovery 里靠它联网——离线安装本来也不需要网络。）
        - **保底 2：USB 有线网卡插网线（最稳定的有线保底）**
          如果你或朋友有 **RTL8153 芯片**的 USB 千兆有线网卡（绿联/山泽/联想常见款，十几到几十元），插上 Type-C 或 USB-A 口再插网线，即插即用（Recovery 和完整 macOS 内核集合里都已核实带 `AppleUSBRealtek8153Patcher`/`AppleUSBNCM`/`AppleUSBECM`）。**购买关键词只认 `RTL8153`**，避开 `AX88179/AX88179A`（驱动不匹配）和 `RTL8156`（2.5G，不保证免驱）。
        - **安卓手机 USB 网络共享说明（不推荐当保底）**：安卓 USB 共享默认走 **RNDIS 协议，macOS 原生不带 RNDIS 驱动**（精简 Recovery 和完整 macOS 都没有），所以**别指望安卓 USB 共享能直接给 Mac 供网**；安卓想临时给电脑供网就用热点 Wi-Fi 给别的设备，或用随身 Wi-Fi 设备。
        - **保底 3：进桌面后换经典 `itlwm.kext` + HeliPort（久经验证的原生 Wi-Fi 替代路线）**
          如果 `ForbiddenItlwm`（原生菜单版）在你这台机器上确实不稳定，可以用 U 盘在 Windows 下操作：下载 OpenIntelWireless 的稳定版 **`itlwm.kext`** 和图形连网工具 **`HeliPort.app`**（github.com/OpenIntelWireless/itlwm/releases），把 `itlwm.kext` 放进 `EFI/OC/Kexts/`，在 `config.plist` 里**把 `ForbiddenItlwm.kext` 条目设 `Enabled=False`（或删除）并新增 `itlwm.kext`（`Enabled=True`，`ExecutablePath=Contents/MacOS/itlwm`）**，确保两份 Wi-Fi 驱动绝不同时开启。`itlwm` 把网卡作为标准以太网接口工作，不依赖 Tahoe 私有 Wi-Fi 框架的类布局；进系统后打开 `HeliPort.app` 选 SSID 输密码即可联网。联网后再慢慢研究 `ForbiddenItlwm` 或更新驱动版本。

4. **蓝牙（AX201 BT `8087:0026`）**
   - 装机版已经在 `USBMap-Install` 里把 `HS10`（根端口 10，`UsbConnector=255`）声明为内置口，但切换回日常 `EFI` 后，要用**日常 `EFI` 的 USB 映射方案**（例如日常配置里的 `USBToolBox`/`UTBDefault` 或核对后的自定义映射，确保 `HS10` 映射为 255 内置，否则 macOS 蓝牙固件加载器会找不到设备或休眠后丢失蓝牙）。
   - 内核扩展按官方组合恢复（**你日常 `EFI\` 里已经配好，直接照搬最稳**）：`IntelBluetoothFirmware.kext` + `BlueToolFixup.kext`（`MinKernel=21.0.0`）+ `BTLEAdvFixup.kext`（`MinKernel=25.0.0` / `MaxKernel=25.99.99`），同时**保持 `IntelBTPatcher.kext` 为 `Enabled=False`**；配套日常 `boot-args` 里原有的 `-btleadv`（你日常已带 `-btleadv` 和 `-ibtcompatbeta`，切回日常 EFI 时保持那套完整参数即可；装机 `EFI-Install` 里这些蓝牙 kext 全部是关的）。
   - **⚠️ 互斥红线：`IntelBTPatcher.kext` 与 `BTLEAdvFixup.kext` 绝对不能同时启用**——两者 hook 同一个函数，同开会导致 Lilu 内核 panic（官方 `FI_INSTALL.md` 明确警告）。`-ibtcompatbeta` 只属于 `IntelBTPatcher` 那套方案，对 `BTLEAdvFixup` 不起作用；如果只想纯 Wi-Fi（不加 `-btleadv`、不用蓝牙 LE 广播/AirDrop），才反过来停用 `BTLEAdvFixup`、保留 `IntelBTPatcher`——两种方案二选一。

5. **音频（Senary CX11970 + Intel SST）——预期放低**
   - macOS 26 Tahoe **原生移除了 AppleHDA**，所以日常配置用了 `SimpleHDA`（恢复 AppleHDA 框架）+ `AppleALC`（`alcid=13` 推测匹配，备选 12/14）来尝试扬声器；内置麦克风走 Intel SST（`IntelSSTDMIC`）**大概率不可用**。
   - 如果折腾几轮扬声器/麦克风仍不理想，**最省心的方案是外接 USB 声卡 / USB-C 转 3.5mm DAC**（免驱即插即用，装机版映射的 USB 口已全部覆盖）。长时间用外接 DAC 比跟 SST 数字麦克风死磕体验好得多。

6. **MX450 独显（可选，非必需）**
   - 内屏物理上接在 Intel 核显上（由核显输出），MX450 在 macOS 下不能驱动内屏，也不支持 Optimus 自动切换（`nmhybrid` 在 WhateverXe + Tiger Lake 上不可用）。
   - 它的唯一潜在用途是作为无头第二块 Metal 计算设备跑特定计算任务（你已有独立的 `EFI-NullMoth\` 实验 EFI 和说明文档，需要研究时再单独切那套测试）。**日常双系统使用建议继续用 `disable-gpu` 屏蔽它省电降温**。

7. **睡眠与电源（本机固件限制，提前知晓）**
   - 你的 BIOS 只提供 **S0 低功耗待机（Modern Standby）+ 休眠（Hibernation）**，**没有传统 S3 睡眠**。日常 EFI 里的 `SSDT-PL1`（PL1 限 25W）/ `SSDT-PL2`（PL2 限 35W）功耗墙在进系统稳定后可以恢复启用（`ACPI/Add` 里改 `Enabled=True`，并把同名 `.aml` 放到 `ACPI/` 下——装机版已经把这 13 个 `.aml` 文件全部拷进 `EFI-Install/EFI/OC/ACPI/` 了，所以你插着的装机 U 盘里就有这两个 `.aml` 文件，直接可用）。
   - WhateverXe + VoodooI2C 在睡眠唤醒上属于实验性（社区 issue #582 有唤醒竞态问题）。在硬件加速和触控板调稳之前，建议在 macOS“系统设置 → 电池/能源”里把“显示器关闭后进入睡眠”设为“**永不**”、关闭盒盖睡眠或只合盖外接电源不用，需要离开时直接关机，比睡眠唤醒更稳。

8. **NVMeFix（可选）**
   - `NVMeFix.kext` 主要改善部分 NVMe 的电源管理/异常日志，不带它系统一样正常使用。要加的话放回 `Kexts/` 并在 `Kernel/Add` 启用（你原 `config.plist` 里 `MinKernel=18.0.0` 兼容 Darwin 25）。

### 11.4 装完后在 Windows 恢复 BitLocker / 设备加密

1. 确认**不带 U 盘**时，Windows 能正常从 `Windows Boot Manager` 启动，macOS 也能通过 U 盘或内置 ESP 的 OpenCore 启动 `MacintoshHD`（两边都验证成功）。
2. 回到 Windows，打开管理员 PowerShell 检查状态：
   ```powershell
   manage-bde -status
   ```
3. 如果你之前是“暂停保护（suspended）”，通常几次重启后 Windows 会自动恢复保护，也可手动立即恢复（**由你自己决定并执行**）：
   ```powershell
   manage-bde -protectors -enable C:
   manage-bde -protectors -enable D:
   ```
   或在“设置 → 隐私和安全性 → 设备加密 / BitLocker”里点“**恢复保护**”。
4. 如果之后改了 BIOS 启动顺序、开关 Secure Boot，或替换了 `BOOTx64.efi`，Windows 有可能再次提示输入 48 位恢复密钥——**只要把 48 位恢复密钥保存好了就完全不用慌**，输一次进去即可。
   - 注：BitLocker 只加密 Windows 的 `C:`/`D:` NTFS 分区，不会加密你的 APFS 分区；macOS 不会读取被 BitLocker 加密的 `C:`/`D:` 内容（这对双系统隔离反而更安全）。

---

## 12. 一页速查：从下载到进桌面的完整顺序

1. **备份资料**；管理员 PowerShell 跑 `manage-bde -status` 查 BitLocker，开着就**备份 48 位密钥 + 暂停保护**（§3.1）。
2. **关闭 Windows 快速启动**（控制面板电源选项 GUI，§3.2）。
3. `Win+X → 磁盘管理` 对 **`D:`（软件）压缩卷 `102400` MB**（100 GiB），**留成黑色“未分配”空间，绝不在 Windows 里格式化/新建卷**（§3.3）。**（只有两个 16 GB U 盘时填 `122880` MB，并按 §5.5 建 20 GiB 临时 exFAT 分区放 pkg）**
4. 把官方 **`InstallAssistant.pkg`（18,389,700,804 B）下载到 `D:\Download`**（别下到 C:），在 PowerShell 运行 `python -I -X utf8 D:\Desktop\黑苹果\装机专用工具\Verify-InstallAssistantPkg.py --pkg D:\Download\InstallAssistant.pkg` 看到 **`RESULT: PASS`**（§4）。（§5.5 的 16GB×2 做法：下载/校验到临时分区的 `E:\InstallAssistant.pkg`。）
5. 做 U 盘（推荐 2 个 U 盘；先 `cd D:\Desktop\黑苹果\装机专用工具` 再执行下面命令）：
   - U 盘 1 **FAT32**：用 `powershell -NoProfile -ExecutionPolicy Bypass -File .\Copy-InstallEFI.ps1 -TargetDrive E: -WithRecovery -WhatIf` 先预览，再去掉 `-WhatIf` 改成 `-Run`（把 `E:` 换成 U 盘 1 实际盘符），得到根目录 `EFI` + `com.apple.recovery.boot`。
   - U 盘 2 **exFAT（卷标 `NMINSTALL`）**：把 `InstallAssistant.pkg` 放到根目录 `InstallAssistant.pkg`（或用 `-PkgSource ... -ExfatTargetDrive F:` 让脚本复制并校验 SHA-256）。
6. 准备好 **USB 鼠标（有线或 2.4G 接收器）**，接好电源适配器，两个 U 盘都插上。
7. 开机 **`F12`** → 选 **U 盘 1 的 UEFI 项** → OpenCore 里选 **`macOS Base System` / Recovery** → 进恢复界面。
8. 只点顶部菜单 **`Utilities → Terminal`**（**绝不点“Reinstall macOS”在线重装**）。
9. 终端里 `diskutil list` 找到 `NMINSTALL` 对应的分区标识（例如 `disk2s1`）→ `diskutil mount disk2s1`（失败就 `mkdir -p /Volumes/NMINSTALL && diskutil mount -mountPoint /Volumes/NMINSTALL disk2s1`）→ `ls -l /Volumes/NMINSTALL/InstallAssistant.pkg` 核对精确字节数 `18389700804`。
10. 建 APFS 目标（二选一）：
    - 磁盘工具 GUI：`View → Show All Devices` → 只点选 **`(free space)`**（约 100GB）→ `+` → **确认 `Scheme` 下拉框是灰色的（不灰就立刻 Cancel）** → 名字 `MacintoshHD`，格式 `APFS`（不加密、不区分大小写）。
    - 终端（推荐）：`diskutil list disk0` 找到 **`D:` 对应的 `Microsoft Basic Data`（约 351 GB）那一行**的分区标识（例如 `disk0s5`），核实后运行 `diskutil addPartition disk0s5 APFS MacintoshHD 0`。（§5.5 的 16GB×2 做法：D: 约 222 GB，锚点改成紧随其后的 20 GiB 临时 exFAT 分区 `disk0s6`——`diskutil addPartition disk0s6 APFS MacintoshHD 0`，然后用 `diskutil mount disk0s6` 挂载读 pkg。）
11. 执行离线安装三件套：
    ```bash
    TARGET="/Volumes/MacintoshHD"
    /usr/sbin/installer -pkg /Volumes/NMINSTALL/InstallAssistant.pkg -target "$TARGET"
    APP=$(ls -d "$TARGET"/Applications/Install\ macOS*.app 2>/dev/null | head -1)
    ```
    确认 `ls -lh "$APP/Contents/SharedSupport/SharedSupport.dmg"` 存在（没有就按 §8.2 手动 `cp`），然后：
    ```bash
    "$APP/Contents/Resources/startosinstall" --agreetolicense --volume "$TARGET" --nointeraction
    ```
    报错走 §8.5 对症处理（含直接运行 `"$APP/Contents/MacOS/InstallAssistant"` 图形安装器兜底）。
12. 保持 U 盘 1 插着，每次重启 **`F12` → U 盘 OpenCore**：
    - 前 1–2 次选 **`macOS Install`**（内置盘 Preboot 上），
    - 最后 `macOS Install` 消失、出现 **`MacintoshHD`** 时选 **`MacintoshHD`**。
13. 进 OOBE 向导：**在 Wi-Fi 页面直接选你家 Wi-Fi 输密码联网**（若刷不出列表/连不上，点“其他选项 → 不使用互联网继续”先离线进桌面再按 §11.3 第 3 项排障）→ **跳过 Apple ID（稍后设置）** → 关闭定位/Siri 等 → 创建本地账户 → 用 USB 鼠标进桌面！进桌面后打开浏览器确认网页能正常打开。
14. 进桌面后按 §11：确认 Wi-Fi 上网正常（若没连上先看 §11.3 第 3 项：冷启动 / `-itlwmnowpa3` / iPhone USB 热点 / RTL8153 网卡）；清理 `Install macOS Tahoe.app`、去掉 config 里的 `__OSIS_DISABLE_SECUREBOOT`（可选把 `csr-active-config` 改回 `03080000`，**仅限全部安装结束进桌面后改**）、把 `OC` 安全拷入内置 ESP（**绝不动 `EFI\Microsoft`**），再按“核显 Graphics 包 → 触控板四件套 →（Wi-Fi 已内置，只在出问题时排障）→ 蓝牙 → 音频”的顺序逐项处理，最后回 Windows 恢复 BitLocker。
