# EFI 使用说明 —— TIMI A34R（i7-11390H / Iris Xe / macOS Tahoe 26.7.5）

> 交付位置：`D:\Desktop\黑苹果\EFI\`（共 98 个文件，48,806,113 字节，约 46.6 MiB）
> 引导器：**OpenCore 1.0.8 RELEASE（X64）**
> 校验：OpenCore 1.0.8 自带 `ocvalidate` 对 `EFI/OC/config.plist` 校验 **0 问题**；`config.plist` 中 13 个 ACPI、3 个驱动、33 个 Kext 条目已与磁盘文件逐项核对一致；`config.plist` SHA-256 `036752238a72fb3934bd37e1d89996dc3ce8627c10de295baed8c6798ac6d562`。
> **性质：实验性方案。** 11 代 Tiger Lake 不在 Apple 官方支持范围内，CPU 靠 CPUID 伪装，核显加速依赖第三方项目 **WhateverXe / WhateverXe Graphics / AMFIAnchor**。它能引导、能进系统、内屏与图形加速有相当机会可用，但不保证稳定，也不适合作为唯一系统或存放重要数据。
>
> **最近更新（2026-12-25 晚，未适配项尝试：内置麦克风 —— 路线一 EFI 新增 IntelSSTDMIC 1.0.8）**：新增第三方 `IntelSSTDMIC.kext` 1.0.8（qqaoshi888/IntelSSTDMIC，Tiger Lake cAVS 2.5 + 2 个 PDM 麦；上游已在 Tahoe + SimpleHDA + AppleALC layout 13 上实测内麦录音成功，PR #11），路线一 `Kernel→Add` 新增第 12 条（共 33 条 / 29 启用、`OC\Kexts` 27 个顶层 kext）、boot-args 末尾加 `-sstdmiclayout=1`；**本机未真机验证**（依赖 `alcid=13` 的 AppleHDA 输入引擎；失败时 kext 自动回落原生路径，不影响现有音频）。诊断脚本同步增加 IntelSSTDMIC 段；归档 zip 在 `软件\macOS\IntelSSTDMIC-1.0.8-RELEASE.zip`；`软件\Windows\make-macos-usb.ps1` 内嵌的路线一 config 期望哈希同步从旧值 `cce64245…` 改为当前 `03675223…`（原值停在无温控时期，会对交付版误报 WARNING）。其余未适配项的逐项尝试与结论见同目录 **`未适配项-尝试记录.md`**；温控 EC 只读 dump 新增免 Linux 的 UEFI 小工具 `温控\EC-dump\ecdump.efi`。**回退**在 `回退备份-20261225-未适配尝试\`。详见 **§5.12**。
>
> **此前更新（2026-12-25，温控第 2 版：PL1 动态化 + 新增 PL2 功耗墙 + OEM 全表结论）**：两套 EFI 的 `SSDT-PL1.aml` 升级为按硬件 `\PWRU` 功率单位动态换算（不再假定 1/8 W；备选 15/20/25/30/35 W 同目录，复制覆盖即可切换），并新增自制 `SSDT-PL2.aml` 把短时功耗上限 PL2 限到 35 W（`ACPI→Add` 启用；备选 25/30/35/40/45/50 W）；两套 config 的 `ACPI→Add` 现为 13 条、`OC\ACPI\` 24 个 .aml。本机 16 张 OEM ACPI 表已从 Windows 注册表全部导出并逐一分析（`温控\ACPI-全表\`）：**确认没有可用的 ACPI 风扇调速接口**（TFN1 的 `_FSL` 为空方法、PTID 只是遥测桩、EC RAM 的 ACPI 字段无风扇寄存器），风扇由 EC 固件自主控制；OEM 的功耗策略在 Intel DTT 表里，macOS 不运行它。诊断脚本同步更新（`ZTHM/ZTH2`、`ThermL2`、`PWRU`）；源码/原理/离线测试/全表分析在 `温控\`；**回退文件**在 `回退备份-20261225-温控-PL2\`（回到第 1 版）与 `回退备份-20261225-温控\`（回到无温控表）。详见 **§5.11**。
>
> **此前更新（2026-12-24，触控板 / 显示 / 音频 / 蓝牙等基础适配 + 复核修订）**：新增 SimpleHDA 1.0.3（恢复 Tahoe 上被移除的 AppleHDA，与 AppleALC 协作）；禁用 IntelBTPatcher 并加 `-btleadv`；VoodooI2C 的 Tiger Lake 控制器计时改为 TGL-LP 值（尝试性，可能被 ACPI SSCN/FMCN 覆盖，见 §5.6）；boot-args 改为 `revpatch=sbvmm,cpuname` 并加 `alcid=13`；`prev-lang:kbd` 改为 `zh-Hans:252` 并加入 `NVRAM→Delete` 以确保覆盖旧值；关闭 `DevirtualiseMmio`；修正 `UEFI→Audio→AudioDevice` 路径与若干注释。**回退文件**随包放在 `回退备份-20261224\`；**指纹**结论见 §5.10（不可用及原因；2026-12-25 补查：连只做开机/注销后的登录窗口也不行）。详见 **§5.5–§5.11**。
>
> **另：** 想尝试 MX450 作为第二块 Metal 设备的实验路线，见同目录 `EFI-NullMoth-使用说明.md`（独立 EFI `EFI-NullMoth\`）；本文件对应的 `EFI\` 也已同步按 **macOS Tahoe 26.7.5** 更新（ForbiddenItlwm / BTLEAdvFixup 换 Tahoe 构建，boot-args 含 `-ibtcompatbeta revpatch=sbvmm,cpuname -btleadv alcid=13`）。

---

## 1. 适配概览（本机硬件 → EFI 处理方式）

| 部件 | 本机情况 | EFI 中的对应配置 |
|---|---|---|
| 机型 SMBIOS | — | `MacBookPro16,2`（13" 4 核机型；`Automatic=True`、`UpdateSMBIOSMode=Custom`） |
| CPU | i7-11390H（Tiger Lake-H35，4C8T） | `Kernel → Emulate`：`Cpuid1Data=e5060700…`、`Cpuid1Mask=ffffffff…`（伪装成 Ice Lake）；`ProvideCurrentCpuInfo=True`、`AppleXcpmCfgLock=True`、`AppleXcpmExtraMsrs=True`；`SSDT-PLUG` 注入 `plugin-type=1`；RestrictEvents 改 CPU 名称显示为 “11th Gen Intel(R) Core(TM) i7-11390H” |
| 核显 | Intel Iris Xe（8086:9A49，96 EU） | Lilu → **AMFIAnchor → AMFIAnchorInjector → WhateverXe 0.9.0**；`csr-active-config=03080000`（0x803）；boot-args `-allow3d -disablegfxfirmware`；`SSDT-PNLF`；DVMT 60MB 兜底：`-igfxdvmt` + `framebuffer-patch-enable` / `framebuffer-stolenmem=0000C003`（0x03C00000 = 60 MiB）；`-wex-tgl-edp-keep`；`revpatch=sbvmm,cpuname`（RestrictEvents，CPU 名称与 OTA；boot-arg 优先于 NVRAM）；`-ibtcompatbeta` 保留但已无作用（只有已禁用的 IntelBTPatcher 读取，见蓝牙行） |
| 独显 | NVIDIA MX450（10DE:1F97，不驱动内屏） | `DeviceProperties`：`PciRoot(0x0)/Pci(0x6,0x0)/Pci(0x0,0x0)` → `disable-gpu=01000000`（屏蔽） |
| 内屏 | BOE NE140QDM-NX2 2560×1600 120Hz eDP（EDID 8 bpc） | 由 WhateverXe 接管；`SSDT-PNLF` 亮度；`-wex-tgl-edp-keep` 保留固件训练好的时序/色深（8 bpc），防止切入 macOS 时内屏变黑；分辨率 / 120 Hz / HiDPI 的说明与自检见 **§5.5** |
| 音频 | Senary（Conexant CX11970，14F1:20D0，Conexant CX8400） | `HDAS→HDEF` 改名（3 处 ACPI 补丁之一）+ AppleALC 1.9.8 + 新增 **SimpleHDA 1.0.3**；`layout-id=13`（`0D000000`）+ boot-arg `alcid=13`。macOS 26 Tahoe 移除了 AppleHDA，**没有 SimpleHDA 时 AppleALC 不会出声**；SimpleHDA 负责恢复 AppleHDA/DSP，AppleALC 负责控制器/codec/layout/pin 补丁（外置 AppleALC 协作模式），见 **§5.7** |
| 内置麦克风 | Intel SST 2 麦 PDM 阵列，挂 cAVS 2.5（8086:A0C8），不在 CX11970 codec 上 | 路线一新增 **IntelSSTDMIC 1.0.8**（`Kernel→Add` 第 12 条）+ boot-arg `-sstdmiclayout=1`（Tiger Lake 2 麦 layout 1，备选 3 = 单声道混音）：把 DSP 采到的 DMIC 数据喂给 SimpleHDA 恢复的 AppleHDA 输入引擎；上游已在 Tahoe + SimpleHDA + AppleALC layout 13 验证（ALC287），本机 CX11970/A0C8 未验证；失败时自动回落原生路径。见 **§5.12** |
| Wi-Fi | Intel AX201（8086:A0F0，CNVi） | **ForbiddenItlwm 0.8.0-alpha.2（Tahoe 构建）**（Min–Max Kernel `25.0.0–25.99.99`；原生菜单，无需 HeliPort）；`built-in=01` |
| 蓝牙 | Intel AX201 配套（USB 8087:0026） | IntelBluetoothFirmware 2.5.0 + BlueToolFixup 2.7.3 + **BTLEAdvFixup 0.9.15（Tahoe 构建，25.0.0–25.99.99）**，boot-arg `-btleadv`；**IntelBTPatcher 2.5.0 已禁用**（其 README 要求用 BTLEAdvFixup 时禁用它；两者钩同一组函数，IntelBTPatcher 先加载时 BTLEAdvFixup 会让路不 panic，后加载才 panic；职责已由 BTLEAdvFixup 接管）；`-ibtcompatbeta` 保留但只被 IntelBTPatcher 读取，现已无效，见 **§5.7** |
| 触控板 | ELAN230D I2C HID（固件 SSDT 的 TPD0，挂 I2C1 A0E9） | VoodooI2C 2.9.1（**Info.plist 中 Tiger Lake 控制器计时尝试改为 TGL-LP：120 MHz / 230 ns hold；可能被 ACPI SSCN/FMCN 覆盖，实际以 BusConfig 为准，见 §5.6**）+ VoodooGPIO + VoodooInput + VoodooI2CServices + VoodooI2CHID；`SSDT-GPI0` + GPI0 `_STA→XSTA` 改名；boot-arg `-vi2c-force-polling`（**必须保留**：VoodooGPIO 1.1 只匹配 INTC1055，二进制里没有 Tiger Lake GPIO 类），见 **§5.6** |
| 键盘 | PS/2（ACPI\TIMI1601） | VoodooPS2Controller 2.3.8 + VoodooPS2Keyboard（Mouse/Trackpad 插件已禁用） |
| 摄像头 | XiaoMi USB 2.0 Webcam（UVC） | 免驱（前提：USB 端口映射正常） |
| 指纹 | Goodix 27C6:581A（USB，GM168SEC，match-on-host） | **不支持**：macOS 无驱动、无 Touch ID 硬件前提（无 T2/Secure Enclave）；EFI 不添加任何指纹组件，仅由诊断脚本记录设备是否可见。原因、社区现状与参考见 **§5.10** |
| 电池 / EC | 欣旺达 R14B03W | VirtualSMC 1.3.9 + SMCBatteryManager + ECEnabler 1.0.6 + `SSDT-EC`（LPCB 下假 EC）；`SSDT-RTCAWAC` 在 Darwin 下置 `STAS=1`（启用 RTC、禁用 AWAC） |
| 存储 | KIOXIA KBG40ZNV512G NVMe | NVMeFix 1.1.4（APST 等） |
| USB / 芯片组 | 2× xHCI（A0ED 为 TGL-LP 主控制器，9A13 为第二控制器）；A0ED 的 RHUB 超过 15 端口上限（DSDT 按固件 PCHS 分支：PCHL 时约 18 个端口地址 HS01–HS12 + SS01–SS06，PCHH 时 26 个；本机 Windows 报 GPIO `INT34C5`，按 DSDT 逻辑 PCHS≠PCHH，应为 PCHL） | `SSDT-RHUB`（`SSDT-USB-Reset.aml`）、`SSDT-USBX`、XHCI-unsupported 0.9.2、USBToolBox 1.2.0 + UTBDefault（空映射占位，见 §6） |
| 其他 ACPI | — | `SSDT-ALS0`、`SSDT-SBUS`（BUS0）、`SSDT-MCHC`、`SSDT-XOSI`（配合 `_OSI→XOSI` 改名） |
| 温控（CPU 功耗墙） | 原厂温控依赖 Windows 的 Intel DTT 服务，macOS 不运行 | 自制 `SSDT-PL1.aml` + `SSDT-PL2.aml`（`ACPI→Add`，2026-12-25 第 2 版）：仅 Darwin 下把 CPU 长期功耗 **PL1 限到 25 W**、短时功耗 **PL2 限到 35 W**（MCHBAR+0x59A0 / +0x59A4，按 `\PWRU` 动态换算，只降不抬，不碰 EC）；备选 15–35 W / 25–50 W 复制覆盖即可切换。风扇由 EC 自主、无 ACPI 接口（16 张 OEM 全表已核对），见 **§5.11** |
| 安全 / 引导 | Secure Boot 关、TPM 2.0（Intel PTT） | `SecureBootModel=Disabled`、`ScanPolicy=0`、`RequestBootVarRouting=True`、`ReleaseUsbOwnership=True` |

**boot-args（NVRAM 中实际写入）**：

```
-v debug=0x100 keepsyms=1 -allow3d -disablegfxfirmware -wex-tgl-edp-keep -vi2c-force-polling -igfxdvmt -ibtcompatbeta revpatch=sbvmm,cpuname -btleadv alcid=13 -sstdmiclayout=1
```

> 安装完成、确认图形加速正常后，可酌情去掉 `-v debug=0x100 keepsyms=1`（不再滚屏）。其余参数的含义与取舍：
> - `-allow3d -disablegfxfirmware -wex-tgl-edp-keep`：WhateverXe 0.9.0 + Graphics 0.4.6 的必需/推荐参数，**保留**。
> - `-vi2c-force-polling`：触控板轮询，**必须保留**（VoodooGPIO 1.1 没有 Tiger Lake GPIO 类，去掉后 VoodooI2CDeviceNub 无法获得 GPIO 中断，触控板不工作）。
> - `-igfxdvmt`：DVMT 60MB 兜底（配 `DeviceProperties` 的 `framebuffer-patch-enable` / `framebuffer-stolenmem`）；BIOS 能设 96MB 时四项一起删（见 §6）。
> - `revpatch=sbvmm,cpuname`：RestrictEvents 的 OTA 与 CPU 名称；boot-arg 优先于 NVRAM，所以必须写全 `sbvmm,cpuname`（旧值只有 `sbvmm`，会把 NVRAM 里的 `cpuname` 顶掉）。
> - `-btleadv`：BTLEAdvFixup 0.9.15 的开关（蓝牙 BLE 广播 / AirDrop / LE 键鼠配对修正）；不加时该 kext 什么都不做。**升级 macOS 前先去掉该参数启动一次**（见 §5.7）。
> - `alcid=13`：音频 layout 13（SimpleHDA 的 `alcid` 与 AppleALC 都识别；与 `DeviceProperties` 的 `layout-id=0D000000` 一致）。
> - `-sstdmiclayout=1`：IntelSSTDMIC 1.0.8 的主开关（选 Tiger Lake 2 麦 layout 1；改成 `3` = 单声道混音；`0` 或 `-sstdmicoff` 关闭；删掉该参数时该 kext 不建 DSP 引擎、完全走原生路径）。只对路线一有意义（该 kext 只在路线一 EFI 里），见 §5.12。
> - `-ibtcompatbeta`：只被已禁用的 IntelBTPatcher 读取，**现已无效**；保留仅为与旧配置/1401 脚本兼容，删掉也不影响。

---

## 2. EFI 目录结构

```
EFI/
├─ BOOT/
│  └─ BOOTx64.efi
└─ OC/
   ├─ OpenCore.efi
   ├─ config.plist
   ├─ ACPI/   （24 个 .aml：ACPI→Add 启用 13 条 + 5 个 PL1 备选 + 6 个 PL2 备选）
   │  ├─ SSDT-ALS0.aml        SSDT-SBUS.aml       SSDT-EC.aml
   │  ├─ SSDT-GPI0.aml        SSDT-MCHC.aml       SSDT-PL1.aml       ← 本轮升级（25 W，动态 PWRU，启用）
   │  ├─ SSDT-PL1-15W.aml     SSDT-PL1-20W.aml    SSDT-PL1-25W.aml   ← PL1 备选（不启用）
   │  ├─ SSDT-PL1-30W.aml     SSDT-PL1-35W.aml    SSDT-PL2.aml       ← 本轮新增（35 W，启用）
   │  ├─ SSDT-PL2-25W.aml     SSDT-PL2-30W.aml    SSDT-PL2-35W.aml   ← PL2 备选（不启用）
   │  ├─ SSDT-PL2-40W.aml     SSDT-PL2-45W.aml    SSDT-PL2-50W.aml
   │  ├─ SSDT-PLUG.aml        SSDT-PNLF.aml       SSDT-RTCAWAC.aml
   │  ├─ SSDT-USB-Reset.aml   SSDT-USBX.aml       SSDT-XOSI.aml
   ├─ Drivers/
   │  ├─ HfsPlus.efi           （读取 HFS+ 安装盘/卷）
   │  ├─ OpenRuntime.efi       （Quirks 与引导必需）
   │  └─ ResetNvramEntry.efi   （引导菜单按 空格 出现 Reset NVRAM）
   └─ Kexts/  （27 个顶层 kext，config 中 33 条 Kernel→Add 条目，29 条启用）
```

### 2.1 Kernel → Add（按加载顺序，共 33 条）

| # | Bundle | 版本 | 启用 | Min–Max Kernel | 说明 |
|---|---|---|---|---|---|
| 1 | Lilu.kext | 1.7.2 | ✔ | — | 补丁引擎，必须第一 |
| 2 | AMFIAnchor.kext | 0.1.2 | ✔ | 20.0.0–25.99.99 | AMFI 锚点（保持 AMFI 开启） |
| 3 | AMFIAnchorInjector.kext | 1.0.0 | ✔ | 20.0.0–25.99.99 | 无二进制注入器（信任 WhateverXe Graphics 签名 CA） |
| 4 | WhateverXe.kext | 0.9.0 | ✔ | — | Tiger Lake Xe 图形驱动 |
| 5 | VirtualSMC.kext | 1.3.9 | ✔ | — | SMC 模拟 |
| 6 | SMCBatteryManager.kext | 1.3.9 | ✔ | — | 电池 |
| 7 | SMCLightSensor.kext | 1.3.9 | ✔ | — | 环境光（配合 SSDT-ALS0） |
| 8 | SMCProcessor.kext | 1.3.9 | ✔ | — | CPU 温度/功耗传感器 |
| 9 | SMCSuperIO.kext | 1.3.9 | ✘ | — | 笔记本无 SuperIO，禁用占位 |
| 10 | AppleALC.kext | 1.9.8 | ✔ | — | 声卡 codec/layout/pin 补丁（layout 13）；与 SimpleHDA 协作 |
| 11 | SimpleHDA.kext | 1.0.3 | ✔ | 25.0.0– | **新增**：恢复 Tahoe 上被移除的 AppleHDA（外置 AppleALC 协作模式） |
| 12 | IntelSSTDMIC.kext | 1.0.8 | ✔ | — | **新增（2026-12-25 晚）**：Intel SST DMIC 内置麦克风（Tiger Lake 2 麦 layout 1，boot-arg `-sstdmiclayout=1`）；挂 SimpleHDA 恢复的 AppleHDA 输入引擎，未在 CX11970 上验证，见 §5.12 |
| 13 | IntelBluetoothFirmware.kext | 2.5.0 | ✔ | — | 蓝牙固件上传 |
| 14 | IntelBTPatcher.kext | 2.5.0 | ✘ | — | **已禁用**：BTLEAdvFixup README 要求禁用它以接管蓝牙修正；两者钩同一组函数（本条目在 BTLEAdvFixup 之前，0.9.15+ 会安全让路；若反过来后加载才 panic），见 §5.7 |
| 15 | BlueToolFixup.kext | 2.7.3 | ✔ | 21.0.0– | 蓝牙修复 |
| 16 | BTLEAdvFixup.kext | 0.9.15 | ✔ | 25.0.0–25.99.99 | Tahoe BLE 广播修复（需 `-btleadv`，已接管 IntelBTPatcher 的工作） |
| 17 | ForbiddenItlwm.kext | 0.8.0-alpha.2 | ✔ | 25.0.0–25.99.99 | AX201 Wi-Fi（Tahoe 构建，原生菜单） |
| 18 | BrightnessKeys.kext | 1.0.4 | ✔ | — | 亮度快捷键 |
| 19 | NVMeFix.kext | 1.1.4 | ✔ | 18.0.0– | NVMe 电源管理 |
| 20 | RestrictEvents.kext | 1.1.7 | ✔ | — | CPU 名称 / OTA（`revpatch=sbvmm,cpuname`） |
| 21 | ECEnabler.kext | 1.0.6 | ✔ | — | 多字节 EC 字段读取（电池） |
| 22 | VoodooPS2Controller.kext | 2.3.8 | ✔ | — | PS/2 控制器 |
| 23 | └ VoodooPS2Keyboard.kext | 2.3.8 | ✔ | — | 键盘 |
| 24 | └ VoodooPS2Mouse.kext | 2.3.8 | ✘ | — | 触摸板走 I2C，禁用 |
| 25 | └ VoodooPS2Trackpad.kext | 2.3.8 | ✘ | — | 同上，禁用 |
| 26 | VoodooI2C/…/VoodooI2CServices.kext | 1 | ✔ | — | I2C 服务 |
| 27 | VoodooI2C/…/VoodooGPIO.kext | 1.1 | ✔ | — | Intel GPIO（plist 仅匹配 INTC1055；本机 INT34C5 靠轮询） |
| 28 | VoodooI2C/…/VoodooInput.kext | 1.1.7 | ✔ | — | 输入聚合 |
| 29 | VoodooI2C.kext | 2.9.1 | ✔ | — | I2C 总线（第三方/Dortania CI 构建，取自 amirr EFI；Info.plist 计时尝试改为 TGL-LP 120 MHz / 230 ns，可能被 ACPI SSCN/FMCN 覆盖，见 §5.6） |
| 30 | VoodooI2CHID.kext | 1 | ✔ | — | HID 触控板 |
| 31 | XHCI-unsupported.kext | 0.9.2 | ✔ | — | plist-only（无二进制）；AppleUSBXHCISPT 匹配 `0x43ed8086`/`0xa0ed8086`（8086:43ED 与 8086:A0ED；9A13/9A1B 未覆盖） |
| 32 | USBToolBox.kext | 1.2.0 | ✔ | — | USB 端口映射引擎 |
| 33 | UTBDefault.kext | 1.0 | ✔ | — | 默认空映射（请换成自建 UTBMap，见 §6.4） |

### 2.2 ACPI → Patch（3 条，全部针对 DSDT，`Count=0` 即全部匹配）

| 补丁 | Find → Replace | 用途 |
|---|---|---|
| GPI0 `_STA` → `XSTA` | `4C14145F535441` → `4C141458535441` | 仅匹配 1 处（DSDT 中 `\_SB.GPI0._STA`），让 `SSDT-GPI0` 的 `_STA` 生效 |
| HDAS → HDEF | `48444153` → `48444546` | 让 AppleALC 绑定声卡（17 处） |
| `_OSI` → `XOSI` | `5F4F53490D` → `584F53490D` | 只改带字符串参数的 `_OSI("…")` 调用（12 处），配合 `SSDT-XOSI`；不破坏 `\_SB.OSIN` 等符号 |

### 2.3 DeviceProperties → Add

| 路径 | 属性 | 值 | 说明 |
|---|---|---|---|
| `PciRoot(0x0)/Pci(0x2,0x0)` | `framebuffer-patch-enable` | `01000000` | DVMT 60MB 兜底（配合 `-igfxdvmt`） |
| 同上 | `framebuffer-stolenmem` | `0000C003` | 按 WhateverXe 文档：固件固定 60MB 时与 `-igfxdvmt` 搭配（0x03C00000 = 60 MiB；设 96MB 后两项均应删除） |
| `PciRoot(0x0)/Pci(0x6,0x0)/Pci(0x0,0x0)` | `disable-gpu` | `01000000` | 屏蔽 MX450 |
| `PciRoot(0x0)/Pci(0x1F,0x3)` | `layout-id` | `0D000000` | AppleALC / SimpleHDA layout 13（与 boot-arg `alcid=13` 一致） |
| `PciRoot(0x0)/Pci(0x14,0x3)` | `built-in` | `01` | AX201 作为内建 |

> 其他与基础项有关的设置：`UEFI → Audio`：`AudioSupport=False`、`AudioDevice=PciRoot(0x0)/Pci(0x1F,0x3)`（HDEF 所在路径；只有以后想启用 OpenCore 自带开机提示音时才会用到）；`Booter → Quirks → DevirtualiseMmio=False`、`Booter → MmioWhitelist` 为空（原因见 §5.8）；`Kernel → Quirks → DisableLinkeditJettison=True`（SimpleHDA 原生模式与 WhateverXe Graphics 都要求）。

### 2.4 NVRAM

- `7C436110-…`：`boot-args`（见 §1）、`csr-active-config=03080000`、`ForceDisplayRotationInEFI=0`、`SystemAudioVolume=46`、`prev-lang:kbd=zh-Hans:252`（默认语言中文；SimpleHDA 把 `zh-Hans` 归到 `zh_CN`；同时列在 `NVRAM→Delete` 里，确保覆盖旧 NVRAM 值）、`run-efi-updater=No`、`bluetoothExternalDongleFailed=00`、`bluetoothInternalControllerInfo=00×14`
- `4D1FDA02-…`：`background-color=00000000`、`rtc-blacklist`（空）、`revcpu=1`、`revcpuname="11th Gen Intel(R) Core(TM) i7-11390H"`、`revpatch="sbvmm,cpuname"`（注意：RestrictEvents 以 boot-arg 的 `revpatch=` 为准，所以 boot-args 里也必须写全 `sbvmm,cpuname`，见 §5.8）
- `WriteFlash=True`；`LegacyOverwrite=False`

### 2.5 PlatformInfo（当前为示例值，建议自行重新生成，见 §5.3）

| 字段 | 值 |
|---|---|
| SystemProductName | `MacBookPro16,2` |
| SystemSerialNumber | `C02D6SYEML7H` |
| MLB | `C020321304NP8PGAD` |
| SystemUUID | `3763BD77-4DAE-43B6-8BDA-909B6A79708E` |
| ROM | `d4548bf2c678`（= 本机 AX201 Wi-Fi MAC `D4:54:8B:F2:C6:78`） |
| ProcessorType / SpoofVendor / SystemMemoryStatus | `0` / `True` / `Auto` |

---

## 3. 安装前准备（Windows 侧）

### 3.1 必做：备份与磁盘确认

1. **确认 BitLocker 状态**（本报告采集时因权限未能读到，务必以管理员 PowerShell 确认）：
   ```powershell
   manage-bde -status
   ```
   若 C: 或 D:（或实际显示 `Protection On` 的那个盘符，下面用 `X:` 表示）显示 `Protection On`：先备份恢复密钥（`manage-bde -protectors -get X:`），并对其“挂起保护”（`manage-bde -protectors -disable X: -rc 2`）；分区调整完成后用 `manage-bde -protectors -enable X:` 恢复。**没有恢复密钥不要动分区。**
2. **备份 ESP**：本机 ESP 仅 200 MiB（C: 盘前，卷内可用约 164 MiB），且与 Windows Boot Manager 共用，**在 U 盘引导验证成功之前不要往内置 ESP 写任何东西**。可用 DiskGenius 或管理员 `mountvol S: /S` 挂载后整体复制。
3. **关闭 Windows 快速启动**（本机 `HiberbootEnabled=1`，双系统共用分区/ESP 时可能导致异常）：
   控制面板 → 硬件和声音 → 电源选项 → 选择电源按钮的功能 → 更改当前不可用的设置 → 取消勾选“启用快速启动” → 保存。
4. **选定安装位置**（本机仅一块 512 GB NVMe，无未分配空间；C: 可用 32.96 GiB，D: 可用 142.57 GiB）：
   - **推荐先试外置 USB SSD/硬盘盒**：零风险，U 盘 EFI 能启动并装进外置盘验证一切正常后，再考虑内置盘。
   - **装到内置盘**：在 Windows 磁盘管理中对 **D:** “压缩卷”，留出建议 **≥ 80–100 GB**（勿动 C:、恢复分区、ESP、MSR）；压缩后的“未分配”空间可保持不动，或在 macOS 安装器“磁盘工具”里选中该空闲空间新建 APFS 宗卷。若在 Windows 里新建了简单卷，到“磁盘工具”里对该分区“抹掉 → APFS”即可。
5. 关闭睡眠/休眠导致的磁盘加密锁：确保 macOS 安装期间不进入睡眠。

### 3.2 BIOS 设置

开机按 **F2** 进 BIOS、**F12** 调出一次性启动菜单（以开机画面提示为准；小米/红米机型通常如此，部分版本为 Fn+F2/F12）：

| 选项 | 建议 |
|---|---|
| Secure Boot | **保持关闭**（本机已关闭） |
| Fast Boot | 有则关闭 |
| VT-d | 有则关闭（不关也行：`DisableIoMapper=True` 已处理） |
| DVMT Pre-Allocated | **有 96MB 就选 96MB**；找不到/不能改就保持默认（多数小米 BIOS 无此项，EFI 已按 60MB 兜底配置） |
| 虚拟化 (VT-x) | 可保持开启；Windows 的 VBS 运行与否不影响 macOS |
| SATA Mode | 无 SATA 控制器，无关 |

### 3.3 制作安装 U 盘（二选一）

> 目标系统：**macOS Tahoe 26.7.5（25G450，Darwin 25.x）**。WhateverXe 0.9.0 / WhateverXe Graphics 0.4.6 的兼容表写明支持 **Tahoe 26.7 或更新**（截至 2026-12-21 Apple 目录最新为 26.7.5；26.7.x 内的小更新可跟随，26.8+ 等未来版本可能要等上游更新）。**macOS 27 不受支持**；Sequoia 15.8.x 也仍在上游支持表内（旧镜像保留在 `macOS-Sequoia-15.8-Recovery\` 可回退），但本套 EFI 已切换为 Tahoe 配置。
> 建议 U 盘 ≥ 16 GB，FAT32 分区。
>
> **更详细的“从零制作系统盘”教程**：见 `EFI-NullMoth-使用说明.md` §5（§5.1 原理 → §5.3 四种格式化方式：资源管理器 / Rufus 4.16 便携版 / DiskGenius / diskpart → §5.4 手动复制或 `make-macos-usb.ps1` 一键脚本 → §5.5 校验 → §5.6 启动测试 → §5.9 1401-Windows 图形化备选）。所需软件已全部下载在 `D:\Desktop\黑苹果\软件\`（清单见 `软件\README-软件清单.md`）。本节保留路线一最简洁的做法。

#### 方法 A（推荐）：有另一台 Mac

1. 在 Mac 上获取 Tahoe 26.7.x 完整安装器（App Store 或 `softwareupdate --list-full-installers` / `mist`）。
2. 制作安装盘：
   ```bash
   sudo /Applications/Install\ macOS\ Tahoe.app/Contents/Resources/createinstallmedia --volume /Volumes/MyUSB
   ```
3. 挂载 U 盘的 EFI 分区（如 `diskutil list` 找到 `EFI`，`sudo diskutil mount diskXs1`），把本交付的 `EFI` 文件夹内容放进去，形成 `/Volumes/EFI/EFI/OC/...` 与 `/Volumes/EFI/EFI/BOOT/...`（与 Mac 原有的 `EFI/Apple` 等共存即可）。

#### 方法 B（仅 Windows）：macrecovery 恢复镜像

OpenCore 官方工具 `macrecovery`（本机临时目录已有一份：`%TEMP%\oc-work\oc-release\Utilities\macrecovery\`；若已清理，可从 OpenCorePkg 发布包 `Utilities/macrecovery` 获取）。

```powershell
cd <macrecovery 所在目录>
python macrecovery.py -b Mac-5F9802EFE386AA28 -m 00000000000000000 -os latest download
```

- 说明：`-b Mac-5F9802EFE386AA28` 是 OpenCore 1.0.8 `boards.json` 中映射到 **26.7** 分支的板号之一（与我们的 SMBIOS `MacBookPro16,2` 一致），`-os latest` 会取到 **macOS Tahoe 26.7.5（25G450）** 恢复镜像（约 916 MiB / 960,530,321 字节，SHA-256 `edddd0d5869caaa12e29e6996a04f11590280580976a119dbd42c24fa62fe18e`）。**镜像已经下好并校验**：直接使用本交付的 `D:\Desktop\黑苹果\macOS-Tahoe-26.7.5-Recovery\` 里的 `BaseSystem.dmg` 与 `BaseSystem.chunklist` 即可，无需再运行 macrecovery。
- 如果要自己重新下载：运行上面的命令，得到 `com.apple.recovery.boot\BaseSystem.dmg` 和 `BaseSystem.chunklist` 后，把整个 `com.apple.recovery.boot` 文件夹复制到 U 盘根目录（FAT32 分区）；下载后请核对 SHA-256 是否与上面一致。macOS 27 尚无支持的板号/镜像，不要用 `-os latest` 去追 27。
- 该方法**不需要**完整安装器，进入 Recovery 后同样可运行“磁盘工具”与“重新安装 macOS Tahoe（Reinstall macOS Tahoe）”；只是首次启动到安装器界面较慢。

#### 把 EFI 放进 U 盘（两种方法通用）

U 盘应是 GPT + FAT32（若 U 盘是 NTFS/exFAT，先在“磁盘管理”里删除该卷并新建 FAT32 卷，或用 `diskpart` 谨慎操作——**务必核对磁盘号，切勿选错盘**）。最终 U 盘根目录：

```
U盘:\
├─ EFI\           ← 本交付的 EFI 文件夹（内含 BOOT\ 与 OC\）
└─ com.apple.recovery.boot\BaseSystem.dmg
                          \BaseSystem.chunklist     （方法 B 才有）
```

---

## 4. 首次引导与安装

1. 插 U 盘 → 开机按 **F12** → 选 `UEFI: <你的U盘>` 进入 OpenCore。
2. OpenCore 引导菜单（默认 5 秒自动进入第一个系统条目；按 **空格** 显示辅助条目）：
   - 方法 A：`Install macOS Tahoe`
   - 方法 B：`Recovery` / `macOS Base System`（由 `com.apple.recovery.boot` 生成）
   - 辅助条目里有 `Reset NVRAM`（慎用，可能清掉 Windows 启动顺序）。
3. 回车启动。`-v` 详细模式会滚很多行（WhateverXe 相关日志属正常）。**此时尚未安装 WhateverXe Graphics 包，显示为基础帧缓冲（未加速），桌面/安装器可能偏慢或有轻微闪烁，这是预期现象**，完成 §5.1 后才会有 Metal 加速。
4. 进入安装器后：
   - 先“磁盘工具”：选中你在 §3.1 准备好的分区（或未分配空间）→ **抹掉 → APFS / GUID**。**千万不要选错整块磁盘**，Windows 分区与 ESP 不要动。
   - 退出磁盘工具 → “安装 macOS Tahoe” → 选刚才的 APFS 宗卷 → 开始安装（约 20–40 分钟，中途重启 2–3 次）。
   - 重启时若回到 OpenCore 菜单，选择新出现的 `macOS Installer`（后续阶段）或已装好的 `macOS Tahoe` 继续。
5. 首次进入系统：按设置助理完成（语言、Apple ID 可跳过、不要开启 FileVault）。此时系统可登录但未加速。

> **输入设备提示（2026-12-25 补充）**：OpenCore 菜单用机身键盘即可（方向键选择、回车确认、空格显示辅助条目），不需要鼠标；内置键盘由 `VoodooPS2Controller` 驱动。进入 macOS 安装器、磁盘工具和首次设置助理后，界面更依赖鼠标/触控板。本 EFI 已配置内置触控板（VoodooI2C 轮询链路，见 §5.6），但整套触控板适配**尚未在真机上验证**，不能保证在安装器里可用。稳妥起见，装系统当天准备一个**有线 USB 鼠标**（或带 USB 接收器的 2.4G 无线鼠标；蓝牙鼠标在安装器里无法配对），直接插机身 USB-A 口，装好并确认触控板可用后再撤掉。

---

## 5. 安装后必做

### 5.1 安装 WhateverXe Graphics 0.4.6 包（启用图形加速）

1. 准备发布包（约 95.4 MB，文件大小 95,417,440 字节，SHA-256 `70d5045937c3d34dabf6c5b7faf001bec904f6c64b6c1d4d0d350bea62200933`）：
   - **已下载到本地**：`D:\Desktop\黑苹果\软件\macOS\WhateverXe-Graphics-0.4.6.pkg`（按本指南 §5.1 用它复制/安装即可；说明书 `EFI-NullMoth-使用说明.md` §3.3 有完整软件清单）。若把 `软件` 文件夹拷到 U 盘，则在 U 盘 `\软件\macOS\` 下。
   - 如需重新下载：发布页 `https://github.com/b00t0x/WhateverXe-Graphics/releases`（v0.4.6），同页 `SHA256SUMS` 可用于校验。
2. 安装（**pkg 未签名/未公证**，双击若被拦截：系统设置 → 隐私与安全性 → “仍要打开”；或终端执行）：
   ```bash
   # 本地/U 盘里的 pkg 先复制到“下载”文件夹；若名字一致直接用下面命令
   sudo installer -pkg ~/Downloads/WhateverXe-Graphics-0.4.6.pkg -target /
   ```
   等安装器提示成功。**若报错先解决再重启**（日志：`/var/log/install.log`）。
3. 重启。安装器只做两件事：把图形负载装到 `/Library`（不修改系统快照），并用 AMFIAnchorInjector 信任的 CA 重建 AuxKC。
4. 验证：
   ```bash
   ioreg -r -c AMFIAnchor -l | grep -E "InstallStatus|LoadedAnchors"   # 期望 InstallStatus = 1，LoadedAnchors 含 anchor
   system_profiler SPDisplaysDataType                                  # 显卡应为 Intel Iris Xe，带 Metal 支持
   ```
   系统信息 → 更多信息里“芯片组/图形卡”应显示 Intel 图形；`system_profiler SPDisplaysDataType` 应显示 Metal 支持。
5. 不要做的事：不要加 `amfi=0x80`、`ipc_control_port_options=0`；不要装 WhateverGreen（与 WhateverXe 互斥）；不要把 `csr-active-config` 改成 0（关闭 SIP 完整版不受支持，必须是 `03080000`）。
6. 可选（重装系统时的“自动加速”）：作者提供 AutoPkg 流程——把 `AutoPkg-Assets.pkg` 放到安装 U 盘的 `Library/Packages/`，OpenCore 里额外加 `AutoPkgInstaller` 1.0.4 kext 并把 `csr-active-config` 改为 `030A0000`，安装完在进设置助理前自动装好图形（Tahoe 下上游说明还需 boot-arg `-autopkgbeta`）。本 EFI **未包含**此路径，属进阶选项，新手仍建议常规安装后再装 pkg。
7. 卸载（恢复原状）：用已下载的 `D:\Desktop\黑苹果\软件\macOS\WhateverXe-Graphics-uninstall.sh`（或 U 盘 `\软件\macOS\` 下的同名文件），在 macOS 终端执行 `sudo bash WhateverXe-Graphics-uninstall.sh` 后重启；也可以从仓库 `https://raw.githubusercontent.com/b00t0x/WhateverXe-Graphics/main/uninstall.sh` 重新获取。

### 5.2 把 EFI 放回本机硬盘（脱离 U 盘）

在 macOS 中（已通过 U 盘 EFI 进入系统）：

```bash
diskutil list                         # 找到内置盘（如 disk0）的 EFI 分区：EFI EFI  200 MiB  disk0s1
mkdir -p /tmp/espwin
sudo diskutil mount -mountPoint /tmp/espwin disk0s1
ls /tmp/espwin/EFI                    # 应看到 Microsoft/（Windows 的引导文件）
sudo cp -R /tmp/espwin/EFI /tmp/espwin/EFI-Windows-Backup   # 先备份
# 复制本 EFI 的 BOOT 与 OC（保留 Windows 的 Microsoft 不动）
sudo cp -R /Volumes/<U盘>/EFI/OC /tmp/espwin/EFI/OC
# BOOT 目录：若已有 BOOTx64.efi，先备份再覆盖
sudo mv /tmp/espwin/EFI/BOOT /tmp/espwin/EFI/BOOT-Backup
sudo cp -R /Volumes/<U盘>/EFI/BOOT /tmp/espwin/EFI/BOOT
```

空间核对：本 EFI 为 48,806,113 字节（约 46.6 MiB），内置 ESP 剩余约 164 MiB，放得下。
重启后：**F12 → 选内置盘的 `UEFI OS`/`OpenCore` 条目**（或 BIOS 启动顺序里把它排到第一）。也可在 macOS “系统设置 → 通用 → 启动磁盘”选择 macOS 卷（OpenCore 的 `RequestBootVarRouting=True` 会接住引导）。想永久写入固件启动项，可把 `Misc → Boot → LauncherOption` 改为 `Full` 后重启一次，再按需改回 `Disabled`。

### 5.3 重新生成自己的 SMBIOS（强烈建议）

当前 `SystemSerialNumber` / `MLB` / `SystemUUID` 是用 OpenCore `macserial` 为 `MacBookPro16,2` 生成的示例值。为避免与他人重复影响 iCloud/App Store 等，建议：

1. 用 GenSMBIOS（或 `macserial -m MacBookPro16,2`）生成一组新的 `Serial` + `MLB`，并用 `macserial`/GenSMBIOS 校验有效。
2. 修改 `EFI/OC/config.plist → PlatformInfo → Generic` 的 `SystemSerialNumber`、`MLB`、`SystemUUID`（新生成一个 UUID，保持与 `SystemInformation` 一致即可，不要求与硬件的 UUID 相同）；`ROM` 保持 `d4548bf2c678`（与 Wi-Fi MAC 一致）或改成任意 6 字节。
3. 用 `ocvalidate` 再校验一次。必须 Serial 与 MLB 成对更换，不要只改其一。

### 5.4 安装后自检清单

```bash
csrutil status                          # 应为自定义 0x803 配置（非完全启用）
kmutil showloaded | grep -iE "lilu|whateverxe|amfianchor|applealc|simplehda|intelsstdmic|voodoo|forbiddenitlwm|virtualsmc"
pmset -g                                # 电源设置
ioreg -l | grep -iE "AppleALC|SimpleHDA|IntelSSTDMIC|layout-id" # 音频 layout 13 / SimpleHDA 状态 / 内麦 kext 状态
```

逐项确认：内屏显示/亮度调节（Fn 亮度键）、分辨率与刷新率（§5.5）、扬声器发声（§5.7）、内置麦克风录音（§5.12，未验证）、触控板移动/点击/手势（§5.6）、键盘、Wi-Fi 菜单、蓝牙（§5.7）、电池百分比、摄像头、USB-A/USB-C 外设、外接 HDMI/USB-C 显示（若硬件支持）。

**一键只读诊断报告（推荐）**：把 U 盘 `\软件\macOS\tools\oc-postinstall-diag.sh` 拷到 Mac（如 `~/Downloads`）后执行：

```bash
bash ~/Downloads/oc-postinstall-diag.sh      # 报告写到 ~/Desktop/oc-postinstall-report-<时间>.txt
```

脚本只读取状态（`nvram`、`kmutil showloaded`、`ioreg`、`system_profiler`、`log show` 等），不需要 sudo，不联网、不改任何设置；把桌面上的报告文件发回来即可逐项定位触控板/显示/音频/蓝牙/睡眠/USB 问题。报告末尾附有“Quick reading guide”速读说明。

### 5.5 屏幕分辨率、刷新率与 HiDPI

**面板事实（已核实，来自 EDID）**：内屏 BOE NE140QDM-NX2，EDID PnP ID `BOE0A92`（厂商 0x09E5 = 2533，产品 0x0A92 = 2706）；原生 2560×1600；首选时序 2560×1600@120 Hz（像素时钟 538.56 MHz，总像素 2720×1650），另有时序 2560×1600@90 Hz（403.92 MHz）；EDID 第 0x14 字节为 `0xA5` —— 数字输入、每通道 8 bit（**8 bpc**）。Windows 下当前缩放 200%（逻辑 1280×800）。

**WhateverXe 能做什么、不能做什么（已核实）**：
- WhateverXe 0.9.0 + Graphics 0.4.6 在 Tahoe 26.7+ 下驱动内屏 eDP；`-wex-tgl-edp-keep` 让驱动保留固件训练好的模式/色深（因此是 8 bpc）。**不要**为了追求 10 bpc 或强行 120 Hz 而加任何非官方开关：0.9.0 没有 `-wex-edp-*` / `-wex-panel-only` / `-igfxmpc` / `-wex-tgl-edp-legacy` 等参数（那些是旧版或传言），也不要伪造 EDID（`AAPL00,override-no-connect`）或改 `device-id`。
- 系统设置 → 显示器 里能选到的分辨率/刷新率取决于 WhateverXe 向 WindowServer 暴露的模式列表。若列表里有 120 Hz / 90 Hz，直接选即可；若只有 60 Hz，先按下面的自检命令确认驱动报告的时序与像素时钟，不要靠乱加 boot-arg 解决。
- 外接显示器（HDMI / USB-C→DP）走核显：社区报告 USB-C 重连后可能黑屏、DP 重连可能黑屏/冻结；尽量插好再开机；Thunderbolt 设备开机时插着可能卡 BIOS。

**自检命令**：

```bash
system_profiler SPDisplaysDataType
ioreg -lw0 -r -c AppleIntelTGLFrameBuffer | grep -E 'TGLStolenMemory|TGLTopology|TGLBootDepth|TGLRetainedDepth|TGLPanelDepth|TGLWEGPort|IODisplayEDID|Refresh|Link|Lane|CDCLK|CD clock'
ioreg -lw0 -r -c IODisplay | grep -E 'IODisplayEDID|DisplayProductID|DisplayVendorID|IODisplayPrefsKey'
```

`TGLStolenMemoryApplied` 期望为 `62914560`（60 MiB，对应 `-igfxdvmt` + `0x03C00000`）。

**HiDPI（2× Retina 缩放）**：
- 原生 2560×1600 对应 **1280×800 HiDPI**（2× 像素正好等于面板原生像素，**不经过缩放器**），是最推荐、最可能保持 120 Hz 的一档。
- 其余可选档位（`--looks` 列表，系统显示为对应逻辑分辨率，实际 backing 是 2 倍）：

| 逻辑（looks like） | backing 像素 | 单表面字节数（W×H×4） | 说明 |
|---|---|---|---|
| 1024×640 | 2048×1280 | 10.0 MiB | 小于原生，靠缩放器放大，清晰度一般 |
| **1280×800** | **2560×1600** | **15.6 MiB** | **原生 1:1，首选** |
| 1440×900 | 2880×1800 | 19.8 MiB | 需缩放器 |
| 1600×1000 | 3200×2000 | 24.4 MiB | 需缩放器 |
| 1680×1050 | 3360×2100 | 26.9 MiB | 需缩放器 |
| 1920×1200 | 3840×2400 | 35.2 MiB | 需缩放器，负载最高 |

- 缩放档位需要显示缩放器（scaler），带宽/时钟受限时可能被限制到 60/90 Hz 或直接被驱动拒绝；1280×800 以外的档位属“能出来算惊喜”。
- **60 MiB stolen 预算（推测性说明）**：`TGLStolenMemoryApplied=62914560`（60 MiB）里除了当前画面还要放前缓冲/光标/其它 surface。单表面都小于 60 MiB，但 1920×1200 档单面就 35.2 MiB，一旦驱动同时保留两个 3840×2400 表面（约 70.3 MiB）就超预算；这是最高档最容易失败的原因之一。成功判据：注销/重启后 `system_profiler SPDisplaysDataType` 出现对应 HiDPI 分辨率且能选中、画面正常。
- 安装/恢复用套件里的脚本（**只写 `/Library/Displays/Contents/Resources/Overrides/`、`/Library/Displays/HiDPIOverrideBackups/` 和 `/Library/Preferences/com.apple.windowserver` 的 `DisplayResolutionEnabled` 偏好，不动系统、SIP、NVRAM、EDID**）：

```bash
bash ~/Downloads/hidpi-override.sh dry-run --looks 1280x800        # 只看将要写入的 plist（不写任何文件）
sudo bash ~/Downloads/hidpi-override.sh apply --looks 1280x800     # 安装（自动备份已有文件到 /Library/Displays/HiDPIOverrideBackups/）
sudo bash ~/Downloads/hidpi-override.sh restore                    # 撤销最近一次 apply（保留 DisplayResolutionEnabled 偏好）
bash ~/Downloads/hidpi-override.sh show                            # 查看现有 override / 偏好 / 备份
```

  安装位置 `/Library/Displays/Contents/Resources/Overrides/DisplayVendorID-9e5/DisplayProductID-a92`，`apply` 会写入 `DisplayResolutionEnabled=YES` 并修正 vendor 目录属主/权限；若被 macOS 接受，注销/重启后生效；不被接受时 `restore` 撤销 plist（`DisplayResolutionEnabled` 偏好会保留，不影响系统）。
- 脚本默认写 8 字节 plain 条目 + 16 字节 `(2W,2H,0x00000001,0x00200000)` 的 HiDPI 条目（经典 one-key-hidpi 约定）。若 macOS 不认，可加 `--tahoe-flags` 改用 BOE 0x09E5 社区 override 里见到的第二标志字 `0x00000009 / 0x00A00000`（含义未证实，**不是**“120 Hz/10 bpc 官方定义”），或 `--legacy12` 追加 12 字节 `(2W,2H,1)` 条目；这些都是社区先例，macOS 26 + Intel 下未验证，三种都失败就 `restore`。
- 外部工具（**未随套件打包**，可选）：据其文档，BetterDisplay 在 Tahoe 26.3+ 支持 Intel 机型（部分功能属 Pro 收费版；连接级刷新率切换仅 Apple Silicon）；其 FAQ（社区转述）提示软件缩放/HiDPI 会增加渲染面、可能限制刷新率或回退到 LoDPI。displayplacer（2023 年后未更新，只能切换系统已有模式，不能新增模式）；one-key-hidpi / RDM 已多年未更新。

### 5.6 触控板（ELAN230D）——轮询链路与 TGL-LP 计时（尝试性修正）

**硬件 / ACPI 事实（已核实，来自固件 ACPI 转储与 Windows 设备）**：触控板是 I2C HID，固件 SSDT（SSDT-08）在 `\_SB.PC00.I2C1` 下定义 `TPD0`：`_HID=ELAN230D`（兼容 `GXT7863`）、`_CID=PNP0C50`、`_UID=2`；`_STA` 只有在 `OSYS ≥ 0x7DD`、`TPMD==1`（Intel PTT/TPM 存在）且 `TPTP ∈ {4,2}` 时返回 `0x0F`。`_CRS` 为 SBFE/SBFS + GPIO 资源（pin GNUM `0x09000003`）。I2C1 控制器 PCI ID `8086:A0E9`，GPIO 控制器是 Tiger Lake-LP 的 `INT34C5`。**因此不需要也不应再自建 SSDT-TPD0**；既有 `SSDT-GPI0.aml`（`ACPI→Add` 启用，配合 `ACPI→Patch` 的 GPI0 `_STA→XSTA` 改名）只负责让 `GPI0._STA` 在 Darwin 下返回 `0x0F`。本机 BIOS 已开 Intel PTT，且 `SSDT-XOSI` + `_OSI→XOSI` 改名让 `OSYS` 满足条件。
- 到 macOS 后先确认 `ioreg -p IOACPIPlane -r -n TPD0 -lw0` 的 `_STA` 是 `0x0F`、`GPI0` 的 `_STA` 是 `0x0F`。若看不到 TPD0 或 `_STA` 不是 `0x0F`：① 查 `SSDT-XOSI` 是否加载、`_OSI→XOSI` 补丁是否生效（OSYS 期望 `0x7DF`，见报告里 `OSYS` 取值）；② 回 BIOS 确认 Intel PTT/TPM 仍为开启（TPMD 需为 1，TPTP 为 2 或 4）；③ 用 `acpidump`/`iasl` 反编译固件 ACPI 对照 SSDT-08 里 TPD0 `_STA` 的上述条件与 GNVS 字段（`OSYS`/`TPMD`/`TPTP`），把结果带回反馈。**不要**盲目另加 SSDT-TPD0（会与固件里的 TPD0 重名/重复定义，可能直接导致 ACPI 加载失败），也先不要动 GPI0 补丁。

**为什么必须 `-vi2c-force-polling`**：VoodooI2C 2.9.1 的 `VoodooI2CPCITigerLakeController` 匹配 `0xa0e88086&0xFFFCFFFF`（覆盖 A0E8–A0EB，含 A0E9），所以 I2C 总线这一层能认；但随包的 **VoodooGPIO 1.1 只在 Info.plist 里列了 `INTC1055`**，二进制里也没有 Tiger Lake 的 GPIO 类，所以 VoodooI2CDeviceNub 拿不到 GPIO 中断控制器 → 只能用轮询。官方给出的安全模式约“活跃时 2 ms 轮询 + 1 ms 睡眠、空闲 50 ms”。
- **不要把 `-vi2c-force-polling` 去掉来“试试”**：去掉后不是变回中断模式，而是直接没有 GPIO 控制器、触控板无响应。
- 不要去改 VoodooGPIO 的 plist 或二进制（它带 `_CodeSignature`，改 plist 白搭，改二进制会破坏签名）。

**VoodooI2C 计时调整（本轮改动，两套 EFI 相同；尝试性，可能被 ACPI 覆盖）**：`EFI/OC/Kexts/VoodooI2C.kext/Contents/Info.plist`（XML，未签名）的 `VoodooI2CPCITigerLakeController` 原先写的是 Broxton / TGL-H 一组值（`I2CClkRate=133000000`、`I2CSdaHoldTimeNs=42`、`I2CSclFallingTimeNs=208`、`I2CSdaFallingTimeNs=171`，即上游 PR #586 里 `TigerLakeHController` 的值）。本轮改为 Tiger Lake-LP 的值（与 Linux `spt_i2c_info` 及 PR #586 的 `TigerLakeLPController` 一致）：

| 键 | 原值 | 现值 | 来源 |
|---|---|---|---|
| `I2CClkRate` | 133000000 | **120000000** | Linux `spt_i2c_info`（120 MHz） |
| `I2CSdaHoldTimeNs` | 42 | **230** | 同上 / PR #586 |
| `I2CSclFallingTimeNs` | 208 | **删去（用驱动默认 300 ns）** | `VoodooI2CControllerDriver.cpp` 默认 300 |
| `I2CSdaFallingTimeNs` | 171 | **删去（默认 300 ns）** | 同上 |

**重要：Info.plist 的计时不一定生效——ACPI SSCN/FMCN 优先**（已核实源码 + 本机 DSDT）：
- VoodooI2C 2.9.1 的 `VoodooI2CControllerDriver::getBusConfig()` 先读 Info.plist 的上述键，随后调用 `nub->getACPIParams("SSCN")` 与 `getACPIParams("FMCN", …, &sda_hold)`，源码注释为 “higher priority ACPI configuration”；一旦 ACPI 方法返回数组，hcnt/lcnt/sda_hold 会被**无条件覆盖**（返回 0 也会覆盖 sda_hold）。
- 本机固件 DSDT 在 `_SB.PC00.I2C1` 的 `If (USTP)` 块里正好定义了 `SSCN`/`FMCN`，分别返回 GNVS 字段（SSH1/SSL1/SSD1 与 FMH1/FML1/FMD1）。运行期的 `USTP`/GNVS 实际值未测：若 `USTP=1` 且 GNVS 非 0，Info.plist 的 120 MHz/230 ns 会被静默覆盖；若 `USTP=0`（方法不存在），日志会出现 `SSCN/FMCN not implemented in ACPI tables`，此时才用 Info.plist/驱动回退值。
- **驱动不打印时序数值**（只打印 `Got bus configuration values`），`log show` 做 133→120 的 A/B 看不到变化；有效值要看 IORegistry 的 `BusConfig`（`setBusConfigProperties()` 把五个值发布为属性）。判断规则：

| `BusConfig` 键 | TGL-LP 目标值（Info.plist 生效时） | 原 H 值（ACPI 通用值/旧配置换算） |
|---|---|---|
| `SS_HCNT` | **513** | 552 |
| `SS_LCNT` | **599** | 652 |
| `FS_HCNT` | **105** | 100 |
| `FS_LCNT` | **191** | 200 |
| `SDA_HOLD` | **65564（0x1001c）** | 65542（0x10006） |

  查看命令：`ioreg -lw0 -p IOService -r -c VoodooI2CControllerDriver | grep -E 'BusConfig|SS_HCNT|SS_LCNT|FS_HCNT|FS_LCNT|SDA_HOLD'`。若是 LP 五值 → Info.plist 生效；若是 H 五值或其他值 → ACPI SSCN/FMCN 在覆盖（或 GNVS 值不同），此时改 Info.plist 不会影响实际时序，需要从 ACPI 侧（DSDT/SSDT 补丁改 `USTP`/GNVS 或覆盖 `SSCN`/`FMCN`）处理，这属于后续真机实验，本轮未做。
- 说明：这个改动证据较强（社区 PR + Linux 驱动常量），但**未在 ELAN230D 真机上做过 A/B**，且可能被上述 ACPI 覆盖；若触控板反而异常，用 `回退备份-20261224\` 里的原 Info.plist 恢复（见 §5.9）。另外本地这份 VoodooI2C 二进制是第三方/Dortania CI 构建（取自 amirr EFI，commit 未核实；与官方 v2.9.1、Dortania 2134ba8、lz-300 的哈希都不同），其单一 `TigerLake` personality 把 LP 匹配与 H 时序写在一起（上游 master 已拆成 LP/H 两个 personality），来源与差异见 §8。

**驱动链与自检**：

```bash
ioreg -lw0 -p IOService -r -c VoodooI2CPCIController | grep -E 'IOClass|IOPCIMatch|Interrupt Mode'
ioreg -lw0 -p IOService -r -c VoodooI2CControllerDriver | grep -E 'BusConfig|SS_HCNT|SS_LCNT|FS_HCNT|FS_LCNT|SDA_HOLD'
ioreg -lw0 -p IOService -r -c VoodooI2CDeviceNub | grep -E 'IOClass|compatible|Interrupt Mode|IOProbeScore'
ioreg -lw0 -p IOService -r -c VoodooI2CHIDDevice | head -30
ioreg -lw0 -p IOService -r -c VoodooI2CPrecisionTouchpadHIDEventDriver | head -20
ioreg -lw0 -p IOService -r -c VoodooI2CMultitouchInterface | head -20
ioreg -lw0 -p IOService -r -c VoodooI2CNativeEngine | head -20
ioreg -lw0 -p IOService -r -c VoodooInput | head -20
ioreg -lw0 -p IOService -r -c VoodooInputSimulatorDevice | grep -E 'IOClass|VendorID|ProductID|LocationID'
ioreg -lw0 -p IOService -r -c AppleMultitouchTrackpadHIDEventDriver | grep -E 'IOClass|IOProviderClass|CFBundleIdentifier|ProductID|VendorID'
log show --last boot --style compact --predicate 'process == "kernel"' | grep -iE 'VoodooI2C|VoodooGPIO|VoodooInput|I2C|SSCN|FMCN|BusConfig|polling|Precision Touchpad'
```

**链路顺序（已核实源码/kext 绑定关系）**：`VoodooI2CPCIController`（A0E9，`IOPCIMatch=0xa0e88086&0xFFFCFFFF`）→ `VoodooI2CControllerNub` → `VoodooI2CControllerDriver`（发布 `BusConfig`）→ `VoodooI2CDeviceNub`（TPD0，`compatible=PNP0C50`，`Interrupt Mode=Polling`）→ `VoodooI2CHIDDevice` → `VoodooI2CPrecisionTouchpadHIDEventDriver`（日志 `Putting device into Precision Touchpad Mode`）→ `VoodooI2CMultitouchInterface` → `VoodooI2CNativeEngine`（设 `VoodooInputSupported=true` 与 logical/physical max）→ `VoodooInput` → `VoodooInputSimulatorDevice`（运行时 `VendorID=0x5AC`、`ProductID=0x281`=641，macOS 12+）→ `IOHIDInterface` → `AppleMultitouchTrackpadHIDEventDriver`。每一环都可用上面 `ioreg -c` 核对；哪一环缺失就停在哪一环排查。

期望：日志有 `Got bus configuration values`、`Forced polling mode, skipping GPIO interrupts`、VoodooI2CHID 的 `using polling instead`、`Putting device into Precision Touchpad Mode`；没有 `Could not find GPIO controller`、没有 I2C timeout/NAK。`BusConfig` 对照上一节。系统设置里应出现“触控板”，支持轻点、双指滚动、三指/四指手势。

- **`[628]` 过滤器与运行时 PID 0x281 的关系（已核实；是否命中待真机确认）**：VoodooI2C.kext 的 `Custom MT2 Personality` 以 `IOProviderClass=IOHIDInterface`、`VendorID=1452`（0x5AC）、`ProductIDArray=[628]`、`IOProbeScore=9999`、`CFBundleIdentifier=com.apple.driver.AppleTopCaseHIDEventDriver` 让 Apple 自带的 TopCase/Multitouch 驱动绑定到 VoodooInput 的虚拟 HID 接口。也就是说 **628 只是匹配过滤器，不是运行时 Simulator 的 PID（0x281=641）**；`AppleMultitouchTrackpadHIDEventDriver` 节点出现才证明这一层绑上了。可先用 `kmutil showloaded | grep -iE 'AppleTopCase|AppleMultitouchTrackpad'` 与上面带 `IOProviderClass|CFBundleIdentifier` 的 ioreg 命令确认它属于哪个 kext、provider 是谁。如果真机上触控板能动（设备层正常）但系统设置不出现“触控板”/手势不生效、且该驱动未绑定：做**单一变量实验**——把 `VoodooI2C.kext/Contents/Info.plist` 的 `ProductIDArray` 改为包含 `641`（如 `628, 641`；先备份、`plutil -lint` 校验），重启观察；无效就还原。注意 Apple 内建 TopCase 规则可能按 VID/PID/usage 组合匹配（一加平板项目用的是 Apple VID `0x05AC` + PID `0x0265`=613 + mouse usage），所以改 `ProductIDArray` 未必是正确杠杆，属于探索性实验；本轮**没有**预先改它（缺真机证据，避免同时改多个变量）。
- 睡眠唤醒后触控板失灵：VoodooI2C 2.9.1 有已知的唤醒竞态（issue #582）；先按 §6 建议避免睡眠。社区经验：重启后触控板消失时做一次完全关机再开机（与 WhateverXe 的处理一致）。

### 5.7 音频（SimpleHDA 1.0.3）与蓝牙修正

**音频：为什么加 SimpleHDA（上游/社区报告；本机未真机验证）**：据 SimpleHDA 上游 README 与社区报告，macOS 26 Tahoe 移除了 AppleHDA，AppleALC 只做代码补丁、本身不带可用的 AppleHDA，所以在 Tahoe 上单独用 AppleALC 不会出声（这一点不是本机或 Apple 官方已核实事实）。**SimpleHDA 1.0.3**（laobamac/SimpleHDA，正式 Release，包内 `Verification.json` 的 `hardware_audio_verified:false`）通过 OpenCore 注入恢复原版 AppleHDA（600.2）与 DSP/资源服务；它内置 AppleALC 核心，但在 README 的“外置 AppleALC 协作模式”里：若外置 AppleALC 已加载并启动、且没有 `-alcoff`，SimpleHDA 只恢复 AppleHDA/DSP，控制器/codec/layout/pin 补丁交给外置 AppleALC，内置 ALC 跳过。其内置的 110 个 codec 配置包含 CX8400（CX11970 同族），layout 12/13/14。注意 SimpleHDA 版权为 All rights reserved，上游注明真机播放/录音/插孔/睡眠唤醒仍待验证。
- 本 EFI 的做法：`Lilu → AppleALC 1.9.8 → SimpleHDA 1.0.3`，`DeviceProperties layout-id=0D000000` + boot-arg `alcid=13` → 走协作模式（layout 13 沿用之前对 CX8400 的推断匹配）。选择协作而不是“SimpleHDA 单飞”的原因：① 社区已有两台同代小米/红米本实测先例（Mou7s RedmiBook 16 2024：AppleALC 1.9.8 layout-id=13 + SimpleHDA 1.0.2，同款 BOE 2560×1600 120 Hz 屏；williamalexanda RedmiBook Pro 15 2021：Lilu → AppleALC → SimpleHDA + alcid=38）；② 保留 AppleALC 的 layout 选择与补丁配置习惯。风险：SimpleHDA README 明说协作路径只做了构建与模拟验证、未做真机共同注入验证（证据级别：社区先例 + 官方 release 说明“原有 AppleALC 配置可继续保留”）。
- 安装/验证：`SimpleHDA-Tahoe-v1.0.3-RELEASE.zip` 已解包进 `EFI/OC/Kexts/SimpleHDA.kext`，同时在 `软件\macOS\` 留了 zip（SHA-256 `b7876d9d…0a8dc3e`）供核对。重启后：

```bash
kmutil showloaded | grep -iE 'SimpleHDA|AppleALC|AppleHDA'
ioreg -lw0 | grep -E 'SimpleHDA(Backend|BackendRequested|State|AudioEnabled|ALCProvider)|SimpleHDAConflict'
system_profiler SPAudioDataType
```

  期望：`AppleHDA` 已加载；`SimpleHDAAudioEnabled` 为真；`SimpleHDABackend` 显示原生协作路径；`SimpleHDAALCProvider` 是外置 AppleALC 的标识（不是 `embedded`/`not-applicable`）；`SimpleHDAConflictDriver` 不存在。系统设置 → 声音里出现输出/输入设备，播放音乐听扬声器、插耳机听耳机口。
- 故障排查：
  - 没声音但 AppleHDA 已加载：换 layout 试 `alcid=12` / `alcid=14`（改 boot-args 里的 `alcid=`，或把 `layout-id` 改成 `0C000000`/`0E000000`；`shdaid=` 优先于 `alcid=`）。
  - 想试“SimpleHDA 单飞”：把 `AppleALC.kext` 条目禁用（`Enabled=False`），其余不动；SimpleHDA 自动改用内置 ALC（`SimpleHDAALCProvider=embedded`），layout 仍可由 `alcid=13` 指定。
  - 临时关掉全部 SimpleHDA：加 `-shdaoff`。想换通用 VoodooHDA 风格后端：`-shdavd`（本机不建议首选）。
  - 若改用 NMXAudio（NullMoth 安装包 `--audio-only`，见 `EFI-NullMoth-使用说明.md` §8.2）：**不要与 SimpleHDA 同时生效**，二选一（用 `-shdaoff` 或禁用 SimpleHDA.kext，或直接用 `EFI-NullMoth`）。SimpleHDA 遇到外置 VoodooHDA 会停止自身初始化。
  - 可选 HAL 包：zip 内 `SimpleHDA-HAL-1.0.3.pkg` → `/Library/Audio/Plug-Ins/SimpleHDA/AppleHDAHALPlugIn.bundle`，只有需要 AppleHDA 专用 CoreAudio 属性/控制接口时才装；本 EFI 未装。卸载用 zip 内 `Tools/uninstall_hal.zsh`。
  - 内置麦克风是 Intel SST 数字阵列（不在 CX11970 codec 上）；2026-12-25 晚已尝试加 IntelSSTDMIC 1.0.8 + `-sstdmiclayout=1`（见 **§5.12**）。在真机验证成功前按“预计无输入”对待；耳机/外接 USB 声卡不受影响。
  - 若以后升级 macOS 26.x 后 SimpleHDA 失效：先看 SimpleHDA 发布页是否更新（内核边界 Darwin 25–27）；临时可用 `-shdaoff` 回退到无声，或用 NMXAudio。

**蓝牙：禁用 IntelBTPatcher + `-btleadv`（来自 BTLEAdvFixup 0.9.15 README/源码）**：
- BTLEAdvFixup 与 IntelBTPatcher 钩同一组函数，Lilu 规定两个插件钩同一函数会 panic（README：“Disable IntelBTPatcher when you use BTLEAdvFixup”）。0.9.11+ 当 IntelBTPatcher 先加载时 BTLEAdvFixup 会让路并把 `BTLEAdvHookRouted` 记为 2，但自身蓝牙命令修正关闭；IntelBTPatcher 后加载仍 panic（#131）。BTLEAdvFixup 已接管 IntelBTPatcher 的工作（首次扫描前的 fix-up、0.9.1 起新 LE 键鼠配对修正）。
- 因此本轮：`IntelBTPatcher.kext` 条目 `Enabled=False`；boot-args 加 `-btleadv`（不加该参数时 BTLEAdvFixup 什么都不做）。`IntelBluetoothFirmware 2.5.0`（固件上传）与 `BlueToolFixup 2.7.3` 保持启用。
- `-ibtcompatbeta`：只被 IntelBTPatcher 读取，IntelBTPatcher 禁用后它已无效；保留无害（旧配置/某些脚本会检查它），删掉也可以。
- 自检：`kmutil showloaded | grep -iE 'IntelBluetooth|BTLEAdv|BlueTool|IntelBTPatcher'`——应看到 IntelBluetoothFirmware、BTLEAdvFixup、BlueToolFixup，**不应**看到 IntelBTPatcher；`log show --last boot --style compact --predicate 'process == "kernel"' | grep -iE 'BTLEAdv|IntelBTPatch|BlueTool'` 看 `BTLEAdvHookRouted` / 补丁是否生效。系统设置 → 蓝牙能开关、搜索、连接。
- **系统更新注意**：BTLEAdvFixup README 要求升级 macOS 前先以不带 `-btleadv` 的方式启动一次（kext 活跃时 `bluetoothd` 读到的是被内存补丁改过的页，增量更新校验文件可能失败）。做法：升级前临时从 config 的 boot-args 删掉 `-btleadv` 启动，装完更新、确认新版本仍在 Tahoe 构建匹配范围（26.7.5 已匹配；26.7.x 小版本以发布说明为准）后再加回并重启。
- **回退 Sequoia 15.8.x 时**：BTLEAdvFixup 是 Tahoe 构建（`MinKernel 25.0.0`），在 Sequoia 上不会加载；若需要 IntelBTPatcher 的功能，可把 `IntelBTPatcher.kext` 条目改回 `Enabled=True`（此时没有 BTLEAdvFixup 冲突）并去掉 `-btleadv`。留在 Tahoe 26.x 时不要启用它。
- **在 Tahoe 26.x 上放弃 BTLEAdvFixup、退回 IntelBTPatcher 的安全三步**：① 把 `BTLEAdvFixup.kext` 条目改为 `Enabled=False`；② 把 `IntelBTPatcher.kext` 条目改为 `Enabled=True`（保持它在 BTLEAdvFixup 之前的位置，当前 #13 在 #15 之前，无需调序）；③ boot-args 去掉 `-btleadv`，保留 `-ibtcompatbeta`；保存后 `ocvalidate` 校验并重启。重启后 `kmutil showloaded | grep -iE 'IntelBTPatch|BTLEAdv'` 应只看到 IntelBTPatcher。
- **`-btleadv` 与配对**：BTLEAdvFixup 的修复要 `-btleadv` 才生效；README 提醒不加该参数时 BLE 键鼠可能永远配对不上。若之前带着问题配对失败过，删掉旧配对记录重配一次。

### 5.8 其他基础项修正

| 项目 | 原值 → 新值 | 原因 / 依据（证据级别） |
|---|---|---|
| `Booter → Quirks → DevirtualiseMmio` + `MmioWhitelist` | `True` + 2 条（均未启用） → **`False` + 空** | 同源 TIMI/红米 TGL-H35 机型（williamalexanda RedmiBook Pro 15 2021，Insyde 固件）在 Tahoe 上开启 DevirtualiseMmio 会在启动约 1 秒时 `Fault CR2: 0xff654c0f` panic：固件运行时仍访问 SPI Flash MMIO `0xFF000000`，被 OpenCore 取消映射后崩溃。我们与其同 BIOS 家族，提前关掉避免第一屏就崩。（证据级别：社区报告，同一 OEM 固件家族） |
| `NVRAM boot-args` 的 `revpatch=` | `sbvmm` → **`sbvmm,cpuname`** | RestrictEvents 的 boot-arg 优先于 NVRAM 里的 `revpatch`；旧 boot-arg 只有 `sbvmm`，导致 NVRAM 的 `sbvmm,cpuname` 被顶掉、`revcpuname` 不生效（CPU 名称显示不出 “11th Gen Intel(R) Core(TM) i7-11390H”）。 |
| `NVRAM prev-lang:kbd` | 空 → **`zh-Hans:252`**；并在 `NVRAM→Delete`（7C436110-…）加入 `prev-lang:kbd` | OpenCore 只有变量不存在或列在 Delete 时才写入 Add；旧 EFI 写过空值或 NVRAM 已有旧值时必须靠 Delete 才能覆盖。且 SimpleHDA 优先级为 `shda-lang` → NVRAM `prev-lang:kbd` → 默认 `zh_CN`，空值对它是确定性回退 `zh_CN`。 |
| `UEFI → Audio → AudioDevice` | `PciRoot(0x0)/Pci(0x1b,0x0)` → **`PciRoot(0x0)/Pci(0x1F,0x3)`** | 原路径是错的（0x1b,0x0 不是本机 HDEF）；`AudioSupport` 仍为 `False`，改对只是为将来要用 OpenCore 开机提示音铺路。 |
| `ACPI → Add` 的 `SSDT-USB-Reset.aml` 注释 | 误写成 `SSDT-RHUB: …` → `SSDT-USB-Reset: RHUB _STA=0 on Darwin…` | 仅注释纠正（该表内容本来就是 RHUB `_STA=0`，文件名与逻辑不变）。 |
| `Kernel → Add` 注释 | 多条与事实不符 | VoodooGPIO 注释不再暗示支持 INT34C5；VoodooI2C 注明第三方构建 + 计时尝试改为 TGL-LP 且可能被 ACPI SSCN/FMCN 覆盖；XHCI-unsupported 改为“plist-only（无二进制）；匹配 0x43ed8086/0xa0ed8086（8086:43ED + A0ED；9A13/9A1B 未覆盖）”；IntelBTPatcher/AppleALC/SimpleHDA/BTLEAdvFixup 注释按实际状态重写（IntelBTPatcher 写明“先加载会安全让路、后加载才 panic”，不再写“共存必 panic”）。 |
| SMBIOS | 维持 `MacBookPro16,2` | 它是 Tahoe 支持列表内、仅核显的 13" 机型（更正 `EFI-NullMoth-使用说明.md` 旧版把“带独显机型”作为理由的表述：选择理由是不带独显、与只用核显/屏蔽独显的配置一致；NullMoth 路线也沿用它） |

**关于“一加平板刷 macOS”的参考（yzddmr6/onepluspad-2pro-macos）**：该项目是把 macOS 移植到 arm64 平板的完整私有引导链（自建 XNU、自写 NativeGopDisplay / Sm8750Dpu / TrackpadMT / ADSP 等驱动、自研 Metal 驱动层），其二进制与驱动**不能**移植到本机 x86_64 的 OpenCore/Tiger Lake 环境。可借鉴的是**方法与结论**：只读基线 → 一次只改一个变量 → 记录 → 可回滚；用 VBL 计数校准刷新率（他们实测 ~119.876 Hz 接近 120 Hz）；用 override 做 5 档 2× HiDPI（1280×800 等）并检查几何/掌托拒绝；TrackpadMT 采用源自 VoodooInput/Linux hid-magicmouse 的 MT2 报告格式，其 `ErhaiKeyboard.cpp` 在 trackpad 模式上报 Apple VID `0x05AC` + PID `0x0265`（613，注释说要命中 Apple 自带 TopCase 613 规则），**不是** VoodooInput 1.1.7 在 macOS 12+ 返回的 `0x281`（641）——这反而提示 Apple 内建绑定可能按 VID/PID/usage 组合匹配，所以 §5.6 的 `[628]` 过滤器与 0x281 是否命中值得真机核对，但该项目并没有给出绕过匹配的方案；其面板/EDID 参数与二进制不能套到本机 BOE 8 bpc 屏（其 `boards/erhai/board.toml` 的 DSC 为 `bpc=8, bpp=8`，资料里没有 10 bpc 宣称）。本套件的 `oc-postinstall-diag.sh` 与 `hidpi-override.sh` 即按这种“只读采集 → 单一变更 → 可恢复”的思路编写。

### 5.9 基础功能状态速查、回退卡与反馈模板

**状态矩阵（截至 2026-12-25；真机结果尚未回传）**

| 项目 | 本轮改动 / 现状 | 证据级别 | 自检（详见） |
|---|---|---|---|
| 触控板 | 轮询链路 + VoodooI2C 计时尝试改 LP + 诊断脚本补全链与 BusConfig | ACPI/源码已核实；真机未测 | §5.6、diag 第 3–4 节 |
| 内屏分辨率 / 刷新率 | 不加假 EDID/非官方开关；`-wex-tgl-edp-keep` 保持 8 bpc/固件时序 | 面板 EDID 已核实；驱动结果未测 | §5.5、diag 第 5 节 |
| HiDPI | `hidpi-override.sh`（默认 0x1/0x00200000；`--tahoe-flags` 0x9/0x00A00000；`--legacy12`） | 社区先例；macOS 26 Intel 未验证 | §5.5、`hidpi-override.sh show` |
| 亮度 Fn 键 | BrightnessKeys 1.0.4 + SSDT-PNLF（既有） | 常规方案；未测 | `log show` / 实际按键 |
| 音频 | SimpleHDA 1.0.3（协作模式）+ AppleALC 1.9.8 + layout 13 | 上游/社区报告；真机未测 | §5.7、diag 第 6 节 |
| 内置麦克风 | 路线一新增 IntelSSTDMIC 1.0.8 + `-sstdmiclayout=1`（Tiger Lake 2 麦 layout 1） | 上游在 Tahoe + SimpleHDA + layout 13 验证；本机未测 | §5.12、diag 第 6 节 |
| 蓝牙 | 禁用 IntelBTPatcher + BTLEAdvFixup 0.9.15 + `-btleadv` | README/源码已核实；真机未测 | §5.7、diag 第 7 节 |
| Wi-Fi | ForbiddenItlwm 0.8.0-alpha.2 Tahoe 构建（既有） | 社区构建；未测 | `kmutil showloaded \| grep ForbiddenItlwm` |
| 电池 | VirtualSMC + SMCBatteryManager + ECEnabler（既有） | 未测 | `pmset -g batt` |
| 睡眠 / 唤醒 | 实验性；建议关闭自动睡眠 | 未测 | `pmset -g assertions` |
| USB | USBToolBox + UTBDefault（空映射）+ SSDT-USB-Reset + XHCI-unsupported | 既有；外设异常时建议做专用映射 | §6、diag 第 8 节 |
| 摄像头 | XiaoMi USB 2.0 Webcam（UVC 免驱） | 需 USB 映射正常 | `system_profiler SPCameraDataType` |
| 外接显示 | 核显 HDMI/USB-C→DP；已知重连黑屏问题 | 未验证 | §5.5 / README 已知问题 |
| 指纹（Goodix 27C6:581A） | 不可用：macOS 无驱动、无 Touch ID 硬件前提；仅做设备识别记录 | 已核实（见 §5.10） | diag 第 9 节 |

**出问题该回传什么（反馈模板）**：
1. `bash oc-postinstall-diag.sh` 生成的整份报告（含 TPD0/GPI0、完整触控板链、BusConfig、显示、音频、蓝牙、USB、指纹段）。
2. 触控板：TPD0 `_STA`/`_HID`/`_CID`/`_CRS`、GPI0 `_STA`、`VoodooI2CDeviceNub` 的 `Interrupt Mode`、`BusConfig` 五个值、链上 12 个节点哪些出现/哪些缺失、`VoodooInputSimulatorDevice` 的 VID/PID、`AppleMultitouchTrackpadHIDEventDriver` 的 provider 与所属 kext、`log show` 里 VoodooI2C/VoodooGPIO 相关行。
3. 显示：`system_profiler SPDisplaysDataType` 的分辨率/刷新率列表、`TGLStolenMemoryApplied`/`TGLTopology`/`TGLBootDepth`/`TGLRetainedDepth`/`TGLPanelDepth`/`CDCLK`；HiDPI 用了哪个 flags、`hidpi-override.sh show` 输出、注销/重启后是否出现目标分辨率。
4. 蓝牙：`kmutil showloaded` 相关行、`BTLEAdvHookRouted` 日志、能否开关/搜索/配对。
5. 指纹：`system_profiler SPUSBDataType` 是否列出 27C6:581A / FingerPrint。

**回退卡（`D:\Desktop\黑苹果\回退备份-20261224\`）**：
- 目录内是本轮改动前（2026-12-24 13:06）的两套 config 与两份 VoodooI2C Info.plist，以及 `SHA256SUMS.txt`：`EFI-config.plist`（74cf0563…）、`EFI-NullMoth-config.plist`（3f4af459…）、`EFI-VoodooI2C-Contents-Info.plist`、`EFI-NullMoth-VoodooI2C-Contents-Info.plist`（两份原文件相同，均 c58de4ac…）。
- **只撤触控板计时**：把 `EFI-VoodooI2C-Contents-Info.plist` 复制覆盖 `EFI\OC\Kexts\VoodooI2C.kext\Contents\Info.plist`（NullMoth 同理）。等价手动改回：`I2CClkRate=133000000`、`I2CSdaHoldTimeNs=42`，加回 `I2CSclFallingTimeNs=208`、`I2CSdaFallingTimeNs=171`，删掉 `120000000`/`230`。
- **整轮全撤**：用对应 `*-config.plist` 覆盖 `EFI\OC\config.plist`（或 `EFI-NullMoth\OC\config.plist`），再按上条恢复 Info.plist；`SimpleHDA.kext` 目录可留着（旧 config 不引用它），也可删。旧 config 是本轮之前的状态（boot-args 无 `-btleadv`/`alcid=13`、`prev-lang:kbd` 为空且不在 Delete、`DevirtualiseMmio=True`、`AudioDevice` 为旧路径、IntelBTPatcher 启用等），只用于回退本轮改动。
- 覆盖后在 Windows 用 `Get-FileHash -Algorithm SHA256 <文件>` 或 `certutil -hashfile <文件> SHA256` 对照 `SHA256SUMS.txt`，再用 `ocvalidate.exe` 校验 config。

### 5.10 指纹识别（Goodix 27C6:581A）——macOS 不可用及原因

**结论：本机指纹没有可直接使用的 macOS 支持——不能用于登录/解锁/sudo，也做不成 Touch ID**（只有自行移植用户态驱动 + PAM/锁屏辅助程序，才可能做到 sudo 与锁屏便利，见下文“如果还想自己折腾”）。这不是 EFI 配置或缺一个 kext 的问题：macOS 没有该传感器的驱动，也没有任何第三方可用的系统级生物识别接口（Touch ID/钥匙串/FileVault 只认 Apple Secure Enclave，本机没有 T2 或 Apple 芯片）。本轮**没有**向 EFI 添加任何指纹相关 kext/SSDT/配置/boot-arg——没有可用的官方或社区组件可加，也不应安装来源不明的“指纹驱动/Touch ID 补丁”。

**“我只想用指纹做系统登录”也不行吗？（2026-12-25 补查）** 不行——只做系统登录并没有更容易，反而卡在最难的位置。要分清三个地方：

- **开机 / 注销后的登录窗口**（选用户、输密码进桌面的 `loginwindow`）：**没有可用方案**。此时用户图形会话还没建立，没有 LaunchAgent，也没有辅助功能授权；指纹匹配后“自动输密码”的用户级代理在这里根本不会运行。唯一真正试过给登录窗口加指纹插件的项目 **hack-touchid**（`Fpbootd-AuthPlugin-Spike`，VFS5011 读卡器）在真机两个机制位置实测后确认：`loginwindow:login` 已把密码框画出并阻塞，第三方 AuthorizationPlugin 不能抢先替代 Apple 的登录界面——最多在匹配后语音提示，仍必须输入密码，作者因此把 pre-login 标为“不支持，架构上走不通”。**HackintoshFP** 也明确规定：重启后必须先用一次密码（在登录窗口登录算数，自动登录不算）、注销后也要重新用密码；它的自动填充代码显式把 `loginwindow`、`SecurityAgent` 列为“绝不输入”，管理员弹窗插件不碰 `system.login.console`。**RidgeKey** 文档同样写明：重启后的登录窗口（FileVault / 首次登录）不覆盖，必须手输一次密码。
- **锁屏解锁**（已经登录进桌面后的锁屏）：HackintoshFP / RidgeKey / hack-touchid 的方案是：用户会话里的 LaunchAgent 等锁屏后，root 守护进程在指纹真正匹配成功后把保存在系统钥匙串里的登录密码交给 agent，agent 用 `CGEvent` 把密码“打”进 Apple 锁屏框。它是“指纹校验 + 密码自动填充”，不是 Touch ID/SEP，也不能用于开机登录窗口；而且三者的现成支持里都没有 27C6:581A（HackintoshFP 只认 27C6:5125/5135；RidgeKey 只做 match-on-chip 且 goodixmoc 未测试；hack-touchid 不含任何 Goodix）。
- **FileVault 预启动解锁**：预启动阶段由固件/系统组件处理，第三方 PAM/插件不参与，更不可能。
- 用系统设置的“自动登录”跳过登录窗口不等于指纹：密码以可逆混淆形式存在 `/etc/kcpassword`，安全性更差，且与 FileVault 互斥；本指南不建议。

所以，即使把 581A 的驱动与匹配器移植到 macOS（见下），现有架构最多也只是“登录后：锁屏、sudo、管理员弹窗可用指纹”，**开机/注销后的登录窗口仍需密码**。这也是本轮不把它当作可交付功能的直接原因。

**设备事实（已核实：Windows PnP/INF、本机驱动文件）**

| 项 | 值 |
|---|---|
| 设备 | `Goodix fingerprint`（`BusReportedDeviceDesc=FingerPrint`），USB `27C6:581A`（REV 0100），Biometric 类 |
| 位置 | `USB\VID_27C6&PID_581A\5&56E8C53&0&9`，挂在 A0ED xHCI 根集线器（`USB\ROOT_HUB30\4&2CD4A047&0&0`）端口 9；是 USB 设备，不走 I2C/SPI |
| 传感器 | Goodix GM168 / GM168SEC（“Milan HV”，GoodixTLS 52xd 家族）电容式指纹图像传感器；64×80 像素、12-bit、约 500 dpi（约 3.25×4.06 mm）；**match-on-host**：传感器不存模板也不做匹配，只把图像经 TLS 发送给主机，由主机端算法（Windows 在 SGX enclave 内）比对 |
| USB 协议 | vendor-specific 接口（class 0xff），bulk OUT `0x01` / bulk IN `0x83`，64 字节包；Goodix 消息封装 + TLS 1.2 PSK（传感器为 TLS client、主机为 server），主机端 SIFT/SIGFM 比对 |
| Windows 驱动 | 闭源 OEM WBDI 驱动：本机 `C:\Windows\INF\oem31.inf`（原始 `WbdiUsb.inf`），版本 3.0.81.320（2021-10-12），同时匹配 581A/5812；UMDF + WinUSB + `GoodixEngineAdapter.dll` + Intel SGX enclave（`WbdiEnclave.signed.dll`、`AdapterEnclave.signed.dll`），非开源 |

**为什么 macOS 用不了**

1. **没有驱动。** macOS 不包含任何 Goodix 指纹驱动，也没有匹配 27C6:581A 的 kext。用户态程序（libusb/IOKit）理论上可访问该 USB 接口，但需要从零实现整套 Goodix 52xd 协议、TLS-PSK 握手、图像解码与主机端指纹匹配。
2. **没有“第三方 Touch ID”可用。** macOS 的 Touch ID 由 Secure Enclave（T2 或 Apple 芯片）保存模板并完成匹配；`LocalAuthentication`、登录窗口、FileVault 解锁、钥匙串自动填充、Apple Pay 的生物识别提示都依赖这套硬件。本机没有 T2、没有 Secure Enclave；OpenCore 把 SMBIOS 设为带 Touch ID 的 `MacBookPro16,2` 只影响系统对机型的识别，**不能模拟 T2/SEP 硬件**。因此重启后的登录窗口、FileVault 预启动解锁、系统钥匙串与 Apple Pay 都没有可用的指纹路径。
3. **社区现状（截至 2026-12-24 检索）**：
   - 上游 libfprint/fprintd **不支持** 27C6:581A：`goodixmoc` 的 PID 设备表里没有 `0x581a`（且 goodixmoc 是 match-on-chip 协议，与 581a 的 TLS 图像流架构不同）；GoodixTLS 相关合并请求长期处于 open、未见合入，社区 goodixtls 基座分支自 2023 年起停更。
   - Linux 社区在 2026-10 至 12 月出现实验性 581a 驱动：`Space-Dev0/goodix-fingerprint-drivers`（libfprint PR #48，未合并；open issues：Windows 配对后的随机 PSK 导致握手失败 #1、手指预置污染基线 #2）、`Bezzerker/libfprint-goodix581a`（独立实现，基于 libfprint 1.94.100；打开设备时会把 PSK 重写为全零，从而破坏 Windows Hello；作者自测单次触摸接受率约 50–60%、估计 FAR 约 1–2%，为单人小样本）、`shohagranasuvo/linux-fingerprint-sensor-solution`（声称支持 581a/589a）等。均为单人/少数样机维护、未进入上游、无独立评测，不能直接当作成熟方案。
   - macOS 上**没有任何** 581a 的驱动、kext 或可下载发布包。最接近的先例是 **HackintoshFP**（`brkbrlz16/HackintoshFP`，Goodix `27c6:5125` USB，macOS Tahoe Intel）：纯用户态、无需 kext——root 守护进程 `hfpd`（libusb + 静态 OpenSSL 3 + OpenCV/SIGFM 主机端匹配）+ `hfpctl` + PAM sudo 模块 + 锁屏/管理授权 agent + 独立 GUI 安装器，功能已相当完整；但它只支持 5125（CDC-ACM、固件/协议/配置均与 581a 不同），其锁屏也是把登录密码存入系统钥匙串后由 agent 输入 Apple 锁屏，**不是 Touch ID**，重启后的登录窗口仍需密码。另有 MateBookFP（GXFP51A0 SPI）、GXFP5130-macOS（EC eSPI mailbox）分别只支持各自传感器，也都明确“不是 Touch ID”；国内还有一个同代 Tiger Lake 笔记本先例 `Akariayumu/xstation-v2-hackintosh`（电源键一体的敦泰 FocalTech FTE3600 SPI 指纹）：自写 `FocalTechSPI.kext` + 用户态 `XFinger`（识别后自动填充锁屏密码框，不侵入 PAM/AuthorizationDB），同样只支持该型号传感器，也不是 Touch ID。

**本套件做了什么、没做什么**

- **没有为指纹改 EFI**：不加指纹 kext/SSDT/ACPI 补丁、不改 config、不加 boot-arg（本轮 EFI 的其他改动见 §5.5–§5.9，与指纹无关）；指纹是独立 USB 设备，不需要也不存在“EFI 放行”步骤。按 DSDT，A0ED 根集线器下它是端口 9（`HS09`），在 macOS 的 15 端口窗口内；`USBToolBox + UTBDefault`（空映射）+ `SSDT-USB-Reset` 会让 macOS 枚举硬件端口，因此**预计它会作为一个未绑定驱动的 `IOUSBHostDevice` 出现在 `system_profiler SPUSBDataType` / 系统信息→USB 中**（静态分析，待真机确认；若看不到，属于 USB 端口映射问题，按 §6「USB 端口映射」处理，不是指纹驱动问题）。
- **诊断脚本新增第 9 节**（`软件\macOS\tools\oc-postinstall-diag.sh`，只读，无需 sudo）：抓取 `system_profiler SPUSBDataType` 中含 `27c6|581a|goodix|fingerprint` 的段落、`ioreg` 的 `IOUSBHostDevice` 列表、`kmutil showloaded` 中 `finger|biometric|goodix|touchid` 的行（预期为空）。**预期结果：设备被列为一个普通 USB 设备、没有驱动绑定、系统无任何生物识别功能**；若 macOS 下完全不出现该设备，请把报告回传以查 USB 映射。
- **没有下载/打包任何第三方指纹程序**：没有适用于 581a 的现成 macOS 包；上述 Linux 驱动与 macOS 先例均为其他型号/其他系统的实验项目，不能直接安装，也不应把未经验证的二进制塞进 EFI。相关说明与来源只记录在本文档。

**自查命令（macOS 上）**

```bash
bash ~/Downloads/oc-postinstall-diag.sh        # 看报告第 9 节与末尾 Quick reading guide
system_profiler SPUSBDataType | grep -i -B4 -A14 -E '27c6|581a|goodix|fingerprint'
ioreg -lw0 -p IOService -r -c IOUSBHostDevice | grep -E 'USB Product Name|"idVendor"|"idProduct"|IOClass'
kmutil showloaded | grep -iE 'finger|biometric|goodix|touchid'   # 预期无输出
```

`system_profiler` 能看到 `Goodix`/`27c6:581a`（或 `FingerPrint`）只说明 USB 枚举正常、系统识别到设备，**不代表能用**。

**如果还想自己折腾（高风险实验，且不是 Touch ID）**

- 唯一现实路线是**自建 macOS root 用户态 daemon**：以 HackintoshFP 的架构（`hfpd` 守护进程 + PAM sudo + 锁屏/管理弹窗 agent + GUI；GitHub Actions `macos-26-intel` 静态链接 libusb/OpenSSL 3/OpenCV）为模板，对照 Space-Dev0 PR #48 / Bezzerker 的 581a 协议实现（Goodix 52xd 帧、TLS-PSK-AES128-CBC-SHA256 主机作 server、上传 256 字节配置、FDT 0x36、抓图 0x20、主机端 SIGFM/SIFT 匹配）。需要 macOS 机器、Xcode 命令行工具与反复真机调试。
- 主要难点与风险：① **Windows Hello 配对问题**：Windows 配对的 581a 使用 SGX/DPAPI 密封的随机 per-device PSK，直接照搬 Linux 驱动的默认/全零 PSK 会 TLS 握手失败；用 `0xE0` 重写 PSK 会破坏 Windows Hello，从 Windows 解封 PSK 或从传感器白盒副本恢复密钥的办法在 581a 上尚未被验证。② **安全模型弱**：传感器只发原始图像、无 liveness/attestation，daemon 需要 root 并保存模板/图像；社区单人测得单次接受率约 50–60%、估计 FAR 约 1–2%，只能当便利功能，不能作为安全边界。③ **功能范围有限**：最多做到已登录后的 sudo、锁屏解锁与管理授权弹窗（开机/注销后的登录窗口也不行，见上）；锁屏 agent 必须把登录密码存进系统钥匙串（SIP 关闭时 root 可读）；FileVault、钥匙串与 Apple Pay 仍无法用指纹。
- 因此本套件**不包含**半成品/未验证的移植代码；如果你决定投入，可把上述项目当作起点，但需要自行编译、测试并承担风险。

**替代做法（不依赖本机指纹硬件）**

- 登录/解锁使用强密码 + 密码管理器（如 1Password/Bitwarden 等，配合手机端生物识别）；不要在 macOS 上安装来路不明的“指纹登录/Touch ID”工具（它们最多输入已保存的密码，或本身就是恶意软件）。
- 外接 USB 指纹读取器同样不能解决系统登录/FileVault：macOS 没有通用第三方指纹登录接口，只有少数厂商自带的 App 级支持，购买前需按具体型号核实；Apple 自家的 Magic Keyboard with Touch ID 的 Touch ID 也只支持 Apple 芯片 Mac（Intel 机型只能当普通键盘用）。
- 若你有 Apple Watch：Apple 文档中的基础“自动解锁 Mac”不要求 T2（2013 年中及以后 Mac、macOS Sierra 及以上、Apple Watch、同一 Apple ID 且开启双因素认证、Wi‑Fi 与蓝牙开启），但本机黑苹果的蓝牙/Continuity 稳定性未验证，能否使用需自行实测；而“用 Apple Watch 解锁 App 和 Mac”（批准密码提示等）要求 T2 或 Apple 芯片，本机不可用。

**来源（2026-12-24 检索）**：本机 `C:\Windows\INF\oem31.inf`、`C:\Windows\System32\WinBioPlugins\`（`WbdiEnclave.signed.dll`、`AdapterEnclave.signed.dll`、`GoodixEngineAdapter.dll`）；`本机配置详细数据.md` 第 1113/1159/1204 行。Goodix 传感器/协议与 Linux 社区现状：`https://github.com/Space-Dev0/goodix-fingerprint-drivers`（含 docs/01、02、06、PR #48 与 issues #1/#2）、`https://github.com/Bezzerker/libfprint-goodix581a`、`https://github.com/goodix-fp-linux-dev/goodix-fp-dump`（issue #64、`driver_52xd.py`）、`https://gitlab.freedesktop.org/libfprint/libfprint/-/merge_requests/720`、`https://fprint.freedesktop.org/supported-devices.html`。macOS 先例：`https://github.com/brkbrlz16/HackintoshFP`（27c6:5125）、`https://github.com/OctoDevStudios/MateBookFP`、`https://github.com/alessandroamodei90-code/GXFP5130-macOS`、`https://github.com/Akariayumu/xstation-v2-hackintosh` 与 `https://github.com/Akariayumu/XFinger`（FocalTech FTE3600 SPI）。登录窗口相关（2026-12-25 补查）：`https://github.com/hackintosh-user/hack-touchid`（README/`docs/guide.html` 的“Cold boot sign-in is not supported”、`Fpbootd-AuthPlugin-Spike/fpbootd_spike.c` 的“WHAT THIS DOES NOT DO: skip the password field”、CHANGELOG 的“closed pre-login (login-window) fingerprint auth — architecturally blocked”）、`https://github.com/labrouss/RidgeKey`（`docs/ridgekeyd.md` 的“The login window after a reboot (FileVault / first login) isn't covered”）、`https://github.com/brkbrlz16/HackintoshFP`（`src/agent/hfp-agent.c` 的 `never[] = { "SecurityAgent", "loginwindow" }`、`docs/DAEMON.md` 的“After a restart… logging in at the login window counts”、`src/authplugin/hfp-authplugin.c` 不碰 `system.login.console`）。以上第三方结论来自其 README/issue/源码，未经本机或独立验证。

### 5.11 温控：SSDT-PL1 / SSDT-PL2 功耗墙（2026-12-25 第 2 版）、OS 级选项、风扇与 OEM 全表结论

**结论**：两套 EFI 各带两张自制 SSDT —— `SSDT-PL1.aml`（把 CPU 长期功耗上限 **PL1 限制到 25 W**）与 `SSDT-PL2.aml`（把短时功耗上限 **PL2 限制到 35 W**）。二者都只在 macOS（`_OSI("Darwin")`）下生效，按硬件寄存器 `\PWRU` 给出的功率单位动态换算，只降不抬，不碰 EC/风扇/SMM/电压。备选瓦数：PL1 15/20/25/30/35 W、PL2 25/30/35/40/45/50 W，复制覆盖即可切换（不用改 config）。**风扇仍是 EC 固件自主控制**：本机 16 张 OEM ACPI 表已全部拿到并核对（`温控\ACPI-全表\`），没有可用的 ACPI 风扇调速接口（TFN1 `_FSL` 为空方法、PTID 只是遥测桩、EC RAM 的 ACPI 字段无风扇寄存器）。没有 EC/SMM 写入、没有降压、没有改 boot-args、没有加 kext；`SSDT-PLUG` + XCPM Quirks + 只读 `SMCProcessor` 保持不变。

#### ① 已做：SSDT-PL1（PL1 25 W）与 SSDT-PL2（PL2 35 W）

| 项目 | 内容 |
|---|---|
| 文件 | 两套 EFI 的 `OC\ACPI\`：`SSDT-PL1.aml`（= `SSDT-PL1-25W.aml`，303 B，**启用**）+ 备选 `SSDT-PL1-15W/20W/25W/30W/35W.aml`（303 B）；`SSDT-PL2.aml`（= `SSDT-PL2-35W.aml`，340 B，**启用**）+ 备选 `SSDT-PL2-25W/30W/35W/40W/45W/50W.aml`（340 B）。`config.plist → ACPI → Add` 启用 `SSDT-PL1.aml` 与 `SSDT-PL2.aml` 两条（位于 `SSDT-MCHC.aml` 与 `SSDT-PLUG.aml` 之间），备选不引用；`ACPI→Add` 共 13 条 |
| 寄存器位置 | 本机 OEM DSDT：`OperationRegion (CPWR, SystemMemory, \_SB.PC00.GMHB () + 0x5000, 0x1000)`，`Field` 中 `Offset (0x938), PWRU, 4`、`Offset (0x9A0), PPL1, 15, PL1E, 1, CLP1, 1`。即 **MCHBAR+0x59A0 = PL1**（低 32 位）、**MCHBAR+0x59A4 = PL2**（同一 64 位 RAPL 限额寄存器的高 32 位，对应 MSR 0x610 的高半字）、**MCHBAR+0x5938 低 4 位 = PWRU**（功率单位指数 n，单位 1/2^n W，与 MSR 0x606[3:0] 对应）。PL1/PL2 位布局同 MSR 0x610：bits 14:0 = 限额、bit15 = enable、bit16 = clamp、bits 23:17 = 时间窗（高半字另有 bit31 = lock 位，即整 64 位寄存器的 bit63）。PL2 半字在 OEM 表里没有声明，位定义来自 Linux `intel_rapl_msr.c`（`POWER_LIMIT2_MASK GENMASK(46,32)`、`POWER_LIMIT2_ENABLE BIT(47)`、`POWER_LIMIT2_CLAMP BIT(48)`、`TIME_WINDOW2_MASK GENMASK(55,49)`、`POWER_HIGH_LOCK BIT(63)`）、setPL 与 XE-PM |
| 表内容（PL1） | 向 `\_SB` 添加设备 `ZTHM`（`_HID` = `ZPSS0001`，OEM ID `ZPSS`、Table ID `ThermL1`、rev 0x1000）。`_STA` 仅 `_OSI("Darwin")` 为真时返回 `0x0F`。`_INI`：仅当 Darwin、`\_SB.PC00.MHEN == 1`、`\_SB.PC00.MHBR != 0`、`\PWRU` 在 1..6 时，读 `Local3 = \PPL1`，令目标 `Local1 = W << n`、上限 `Local2 = 375 W << n`（`0x177 << n`）；当 `Local3 == 0`（未配置）或 `Local1 ≤ Local3 ≤ Local2` 时写 `\PPL1 = Local1`、`\PL1E = 1`、`\CLP1 = 1` |
| 表内容（PL2） | 向 `\_SB` 添加设备 `ZTH2`（`_HID` = `ZPSS0002`，Table ID `ThermL2`、rev 0x1000），自带 `OperationRegion (ZPLR, SystemMemory, (\_SB.PC00.MHBR << 0x0F) + 0x59A4, 0x04)` 与 32 位 `DWordAcc` 字段 `ZPLD`。`_INI`：同样的 Darwin / MHEN / MHBR / `\PWRU` 守卫，另要求 dword 的 lock 位（bit31）为 0；读回 `Local3 = ZPLD`、`Local4 = Local3 & 0x7FFF`；当 limit 为 0（未配置）或 `Local1 ≤ Local4 ≤ Local2` 时整字回写 `ZPLD = (Local3 & 0xFFFF0000) | 0x00018000 | Local1` —— 保留 bits 31:17（时间窗与 lock 原样），置 enable(bit15) + clamp(bit16) + 限额 |
| 不做什么 | 不写 MSR 0x610、不碰 EC/风扇/SMM/电压/睿频开关；Windows/Linux 下 `_STA=0` 且 `_INI` 有 Darwin 守卫，不改任何寄存器；只降不抬（当前值低于目标、`0x7FFF` 或超过 375 W 当量时原样不动；PL2 带 lock 位时不动），失败时最多是“没有功耗墙” |
| 为什么 25 W / 35 W | i7-11390H 基础 TDP 35 W：PL1 25 W 比它低约 29%；PL2 35 W 与基础 TDP 持平，作为短时加速上限。参考同代 macOS 实验项目 XE-PM（XPS 13 Plus / i7-1360P）：45 秒全核负载下 22 W 约 85 °C、25–28 W 到 93–94 °C 且更慢——高温机身上再高瓦数收益很小。PL1 可换 30/35 W 或 20/15 W；PL2 可换 25–50 W 各档 |
| 与 XCPM 的关系 | 若 macOS 的 XCPM 也往 MSR 0x610 写 PL1/PL2（按 `MacBookPro16,2` 档案），MCHBAR 侧与 MSR 侧同时生效、各取较低者（XE-PM 源码注释、Linux RAPL 与 setPL 文档）。注意部分厂商微码会按温度动态改写 MMIO PL1/PL2，若本机如此写入可能在运行中被覆盖——用 A/B 判断，必要时改用 ② 的 VoltageShift MSR 路线 |
| 已验证 | ACPICA `acpiexec` 20260408 + 本机 OEM DSDT + 交付的 `SSDT-PL1.aml`/`SSDT-PL2.aml`（未改动的原文件）：Darwin 下 42 组场景（PL1 20 组：降低 / 等于 / 低于目标 / 0 补写 / 0x7FFF / 375 W 边界上下 / n=1..6 换算 / MHEN=0 / MHBR=0 / n 越界；PL2 21 组：降低 / 等于 / limit 0 补写 / 低于目标 / 0x7FFF / 边界 / 锁位 / 时间窗 bits 23:17 全保留 / MHEN=0 / MHBR=0 / n 越界 / n 换算；`_STA`）、非 Darwin 3 组，全部符合预期；11 个瓦数变体各 1 组冒烟全部符合预期；16 张 OEM 表 + 2 张自制表 + harness 同载 `acpiexec` 无 `AE_ALREADY_EXISTS` 命名冲突；`iasl -e DSDT.aml` 外部符号解析 0 错误 0 警告（PL1 6 个、PL2 3 个外部对象）；`ocvalidate` 两套 config 均 `No issues found.`。**未在真机 macOS 上跑过**，上机后按下面“真机检查”确认 |

| `OC\ACPI\` 文件（两套 EFI 相同） | 目标 | n=3 时写入值 | 大小 | SHA-256 |
|---|---|---|---|---|
| `SSDT-PL1.aml`（= `SSDT-PL1-25W.aml`，**启用**） | 25 W | `0xC8` | 303 B | `f9fee4f4fca422846c9ec6951767262f6cba877c757c6b0725289361eaac430b` |
| `SSDT-PL1-15W.aml` | 15 W | `0x78` | 303 B | `c95b44c8bced68e910542e3dce8b11cec7cbc3168a64edacd65e1008a21e7b89` |
| `SSDT-PL1-20W.aml` | 20 W | `0xA0` | 303 B | `90ae19c7e98d7a32a8a34cd2956fbf8fab88a4cbd62b17026fd9d566aaf90831` |
| `SSDT-PL1-30W.aml` | 30 W | `0xF0` | 303 B | `8712e0b55d415fbefb93949da74bf940a5ccb16f0a1105d50ec118a4d9d29910` |
| `SSDT-PL1-35W.aml` | 35 W | `0x118` | 303 B | `d3e9d16e01e203ee75f5c999f9bca67758a1edb74a05389e64c176c780523860` |
| `SSDT-PL2.aml`（= `SSDT-PL2-35W.aml`，**启用**） | 35 W | `0x118`（置 bit15/16，保留 bits 31:17） | 340 B | `623e04264611eae6a6d88677a7bec355572414b903b46e4f2a618d474a30604a` |
| `SSDT-PL2-25W.aml` | 25 W | `0xC8` | 340 B | `641b070252560b3de220e764753d25a621b7a5534cd27a3402afa027af118ca9` |
| `SSDT-PL2-30W.aml` | 30 W | `0xF0` | 340 B | `34a6f6521176b8fea37658bdf968cfb49d34dff52d86d752fd80810a81e8b12b` |
| `SSDT-PL2-40W.aml` | 40 W | `0x140` | 340 B | `37f38a1733662589128ca30c97542b652de36aae5b7d466abfa2fb53b56aab4e` |
| `SSDT-PL2-45W.aml` | 45 W | `0x168` | 340 B | `ede66541e0077cdf390490a3dfb248d87a1eb997ea4ca981ea10e8b422abf9fa` |
| `SSDT-PL2-50W.aml` | 50 W | `0x190` | 340 B | `92fdfb8f91333bdb9bb96095730652bdc1db8efbef1c25a42cc8c0520ac73e0c` |

（「n=3 时写入值」只是按 Tiger Lake 常见单位 1/8 W 举例；实际写入 = `W << n`，`n` 为运行时读到的 `\PWRU`。）

切换（不需要改 config，重启即生效；`SSDT-PL1-25W.aml` / `SSDT-PL2-35W.aml` 留着可随时换回）：

```bash
# macOS（EFI 分区已挂载到 /Volumes/EFI）
sudo cp /Volumes/EFI/OC/ACPI/SSDT-PL1-20W.aml /Volumes/EFI/OC/ACPI/SSDT-PL1.aml
sudo cp /Volumes/EFI/OC/ACPI/SSDT-PL2-40W.aml /Volumes/EFI/OC/ACPI/SSDT-PL2.aml
# Windows（管理员 cmd）
mountvol S: /S && copy /Y S:\OC\ACPI\SSDT-PL1-20W.aml S:\OC\ACPI\SSDT-PL1.aml && mountvol S: /D
mountvol S: /S && copy /Y S:\OC\ACPI\SSDT-PL2-40W.aml S:\OC\ACPI\SSDT-PL2.aml && mountvol S: /D
```

（`EFI-NullMoth` 同理，把路径里的 `EFI` 换成 `EFI-NullMoth`。）

**只撤 PL1/PL2（最省事）**：两套 `config.plist → ACPI → Add` 里找到 `Path` 为 `SSDT-PL1.aml` / `SSDT-PL2.aml` 的条目，`Enabled` 改 `False`（或删掉整条），`ocvalidate` 后重启。**回到第 1 版（只有静态 25 W 的 PL1）**：用 `回退备份-20261225-温控-PL2\` 的 `EFI-config.plist` / `EFI-NullMoth-config.plist` 覆盖两套 config，删除 `OC\ACPI\SSDT-PL2*.aml`，把该目录 `ACPI-old\` 里的 6 个旧 PL1 `*.aml` 拷回 `OC\ACPI\`，再按该目录 `说明.md` 恢复诊断脚本与清单。**整轮回退（没有任何温控表）**：再按 `回退备份-20261225-温控\` 的 `说明.md` 操作。

**真机检查（只读）**

```bash
# 预期：出现 ZTHM（_HID=ZPSS0001）与 ZTH2（_HID=ZPSS0002），_STA=0x0F；内核日志没有 ThermL1/ThermL2/ZTHM/ZTH2/PPL1/PWRU 的 ACPI Error
ioreg -p IOACPIPlane -r -n ZTHM -lw0
ioreg -p IOACPIPlane -r -n ZTH2 -lw0
log show --last boot --style compact --predicate 'process == "kernel"' | grep -iE 'ThermL1|ThermL2|ZPSS0001|ZPSS0002|ZTHM|ZTH2|PPL1|PWRU|ACPI Error' | tail -30
pmset -g therm; pmset -g thermlog | head -20
sudo powermetrics --samplers smc,cpu_power -n 1 -i 1000      # 看 CPU Power / 温度
```

判定：`ZTHM`/`ZTH2` 可见即两张表都已加载（`_STA` 返回 0x0F 说明 Darwin 分支已走；`_INI` 在 `_STA` 之后执行）；功耗墙是否生效做 A/B：同一满载负载（如 `yes > /dev/null &` ×4 或 Geekbench 多核）分别在 PL1 15 W 与 35 W（或 PL2 25 W 与 50 W）下跑 3–5 分钟，比较分数、温度、`powermetrics` 的 `CPU Power`。`pmset -g therm` 的 `CPU_Speed_Limit`/`Thermal_Level` 只反映 macOS 自身热压，Tiger Lake 未适配时可能恒为 100/0，不能单独作为判据。`SMCProcessor` 能否给出 `TC0P/TC0C/PCPT/PCPR/PC0R` 也仍未真机验证（`ioreg -lw0 | grep -iE 'TC0P|TC0C|PCPT|PCPR|PC0R'`；`SMCSuperIO` 仍禁用，没有风扇键）。

#### ② 可选（不进 EFI，随用随撤）

| 手段 | 用法 | 说明 |
|---|---|---|
| macOS 低功耗模式 | `sudo pmset -a lowpowermode 1`；恢复 `sudo pmset -a lowpowermode 0` | macOS 12+ 自带的 Low Power Mode：降低 CPU 功耗上限与调度。社区实测（i7-1250U）：全核封装 19.93→10.27 W、空闲 10.15→7.63 W（AC），XCPM 比率 24→2.4 GHz 上限；**Tiger Lake 上未验证**。与 PL1/PL2 墙叠加、谁更低谁起作用 |
| 路线一屏蔽 MX450 | 已默认（`disable-gpu=01000000`） | 减少独显耗电/发热（只阻止驱动绑定，不是 ACPI 断电） |
| NullMoth GPU 侧 | 环境变量 `NVRM_610_BOOST=0`（文档称“never boosts”）、`NVRM_610_MAXPOWER_MW`、`NVRM_610_RATEDTDP`（默认关，MX450 未测） | 只在该 EFI 驱动 MX450 时有意义；`nvmtl-smi` 只读遥测；`nvrtd3` 在无 mux 机器上据报无效；开着 MX450 本身更热，长时间满载请用路线一 |
| 只读温度 | `SMCProcessor` 的 SMC 键可由第三方 app（Stats、Hot、smctemp、HWMonitorSMC2、iStat Menus 等）读取 | 只是监测，不构成控制；本套件不包含这些 app |
| 运行时 MSR 调 PL1/PL2（进阶，自行评估） | `VoltageShiftSecure 1.27`（`xCuri0/VoltageShiftSecure`，预编译 kext + CLI）：`Kernel→Add` 注入 `VoltageShift.kext` 后 `sudo voltageshift info` / `read 0x610`（先看 bit63 lock）/ `power <PL1> <PL2>`（写 MSR 0x610，硬件按 `min(MSR, MMIO)` 生效，与 `SSDT-PL1`/`SSDT-PL2` 不冲突） | **未验证、不随套件提供**。同代 Tiger Lake-U（i7-1165G7，同 SMBIOS）在 Sequoia 15.8.1 / Tahoe 26.7.2 有加载并改 PL1 的记录；i7-11390H 无任何报告，本机用 AMFIAnchor 而非 AMFIPass。风险中等：只允许 `info`/`read 0x610`/`power`，**严禁 `read`/`write` 其它 MSR**（同代已有一例 RDMSR 0x776 导致 kernel panic）、不要 `turbo 0`（源码只写单核）、不要 `offset` 降压、不要与其它 MSR 驱动同载；冷启动复位、删条目即回退。完整步骤/哈希/回退见 `温控\README.md` §4.1 |

未采用：`-wex-pm`/XE-PM（WhateverXe 0.9.0 无此功能，issue #227 关闭为 not_planned，不要照抄）、`CPUFriend`（无 Tiger Lake 档案；EPP 只影响偏好不是功耗上限）、`IntelSpeedShiftEPP`（通用 HWP EPP/EPB kext，仅验证过 i5-12450HX，无 license，默认 AC EPP=0 反而偏性能，不写 PL1，暂不引入）、Turbo Boost Switcher（真实 Mac 上用全核 rendezvous 写 MSR 0x1A0 bit38 关睿频；TGL 未验证、需批准 kext、TGL-H 的 bit38 可写性未知，不引入）、`-wex-tgl-hold-render-wake`/`-wex-noaccel`/`-wex-tgl-off`/`-wex-tgl-prog-off`（渲染/性能相关且可能伤功能）、降压（VoltageShift `offset`：OC_Locked/死机风险，且同代已有任意 MSR 访问 panic 的报告，不碰）。

#### ③ 风扇与 OEM 全表结论（16 张表已全部取得并核对，2026-12-25）

- **全表已拿到**：从 Windows 注册表 `HKLM\HARDWARE\ACPI\<TOP>\<OEMID>\<OEMTABLEID>\<OEMREV>`（值名 `00000000`）导出 16 张静态表：`DSDT`（345,398 B）、`FADT`、`RSDT`、12 张厂商 SSDT（`SSD1`–`SSDC`）与 `SSDT`（即旧称 SSDT-08，14,746 B）；原始 `.aml` 与 iasl 反编译 `.dsl` 全部存于 `温控\ACPI-全表\`（另有 `README.txt` 清单与 `SHA256SUMS.txt`）。另有 8 张 PmRef CPU 表（Cpu0Ist/Cpu0Psd/Cpu0Cst/Cpu0Hwp/ApIst/ApHwp/ApPsd/ApCst）是固件按核数在启动时动态生成的 `_PSS/_PPC` 表，不在注册表里，与温控/风扇无关。
- **Intel DTT（SSD2）**：`\_SB.IETM`（INTC1040）、`\_SB.PC00.TCPU`（`_TMP` 读 PCTP、`_PPC`）、`\_SB.PC00.LPCB.EC0.TFN1`（INTC1044 风扇设备：`_FIF`、12 级 `_FPS` 能力表，**`_FSL`（Fan Set Level）是空方法**，`_FST` 读 TFST 包——ACPI 没有设定风扇档位的路径）、`CHRG`（INTC1043）、`\_SB.TPWR`（INTC1047）、`BAT1`（INTC1050）、`\_SB.PC00.LPCB.EC0.SEN1`–`SEN5`（INTC1043，`_TMP` 等读 EC 温度）、`TPCH`。功耗策略全在表里：`TCPU.PPCC` 按 `ODV0`（Fn+K 模式，EC 0x6A）返回静态功率包（如 ODV0=1 → PL1 25 W / PL2 35 W；ODV0=2 → 35 W；ODV0=3 / 0x0D → 15 W；0x0B/0x0C → 10.5 W / 35 W；单位 mW、时间窗 500），`CPL0–CPL2` / `NPCC` 由 GNVS `PL10–12 / PL20–22 / PLW0–2` 生成动态包，`STDP(0/1/2)` 选档并 `Notify(TCPU, 0x83)`；`TCPU.CPWR` 只有 RAPL 信息镜像寄存器（0x5930–0x593A 的 PTDP/PMIN/PMAX/TMAX/PWRU/EGYU/TIMU 与 0xF40 起的 PTD1/PTD2/…；后一组在全部 ACPI 方法里没有读写，语义未文档化，不使用）。**这些都是给 Windows 的 Intel DTT 服务读的“建议值”，由 DTT 软件写 MSR/MMIO；macOS 不跑 DTT，也不调用这些方法**（`TPCH`、`PCCC`、`SPPC` 等只被 `_DSM`/通知路径引用）。
- **PTID（SSD7）**：`INT340E` / `PNP0C02`，温度与功率遥测描述（`TSD1/TSD2/OSD1/OSD2/PADA/PADD`），`RPMD` 返回 0x1A 全零缓冲、`WPMD/ISPC/ENPC/RPCS/RPEC` 全是桩 → 遥测接口，不能控风扇。
- **EC RAM（SSDT-08）**：`Field (RAM, EmbeddedControl, 0, 0xFF)` 里没有风扇/转速字段（只有 `SCPM`/0x90、`TUBO`/0x6A、`WHKE`/0x58、`MS0T..MS5T`/`ECMB` 等）；`ECMB`（SystemMemory 0xFE802000）里也只有只读状态字段。DSDT 引用为 External 的 `H_EC.CFAN/LSTE/RPWR/VPWR/ONTM` 在全部 16 张表里都没有定义（本机命名空间里没有 `H_EC`）。
- **结论**：本机**没有可从 macOS 安全调用的 ACPI 风扇接口**，风扇由 EC 固件自主控制（曲线在 EC 里）。能压的只有 CPU 功耗上限：`SSDT-PL1`（25 W）+ `SSDT-PL2`（35 W），以及可选的 `lowpowermode` / VoltageShift MSR 路线。另：`DSDT.SPL1/RPL1/GUAM` 的 OEM 路径同样不会被 macOS 调用（`PLVL/PLCS/PSCP` 在 16 张表里没有写入者），且 `SPL1` 每次会写回 `PWRU−1`（`PWRU--`）——本身就可疑，自制表完全不依赖它。
- **没做也不建议现在做的**：不写 EC（TUBO/0x6A、WHKE/0x58、SCPM/0x90、0x93–0x95、0xE4 等）、不调 AMW0 SMI（`AMW0` 是通用 Acer AMW0 GUID，`acer-wmi` 拒绝非 Acer，SMM 命令空间私有）、不照抄旧机型 NBFC 寄存器（`RedmiBook 14 (TM1814)`/`Xiaomi Mi Book (TM1613/TM1703)` 的 149/148/147 不适用 TM2129）；不调用 `TCPU`/`PPCC` 等 DTT 方法（只给 Windows DTT 服务）。写错 EC 可能停扇或 EC 异常（Mechrevo 案例里 EC 写错可触发 fail-safe watchdog：风扇永久 5000+ RPM 或 0 °C BD PROCHOT 0.8 GHz 冻结），且未验证。
- **macOS 侧已核对（26.7.5 Recovery 的 AppleACPIPlatform/AppleACPIEC 二进制 + ACPICA 源码 + 开源生态源码）**：① 设备 `_INI` 在 EC 驱动启动之前执行（此时只装了 SystemMemory/SystemIO/PCI_Config/DataTable 默认 handler、没有 EmbeddedControl）→ `SSDT-PL1`/`SSDT-PL2` 只用 SystemMemory，时序上成立；反过来任何在 `_INI` 里访问 EC 的 SSDT 都会得到 `No handler for Region ... [EmbeddedControl]`。`AppleACPIEC::start` 安装 EC handler 时会触发 SSDT-08 的 `EC0._REG`（`TRPS` → SMI）。② macOS 不消费 ACPI 热区：只把热区注册成 `thermal-zone` nub，不求值 `_TMP/_CRT/_SCP`；`_SCP(1)` 按 ACPI 规范是 Passive cooling policy（不是满转风扇），OEM `PEPD._DSM` 也无调用者 → 别指望热区/`_SCP` 控风扇。③ `VirtualSMC 1.3.9` 的 SMCSuperIO 对笔记本 EC 只能只读转速（`FNum/F0Ac`，PMIO 0x62/0x66 / LGMR MMIO），可写键只对 ITE SuperIO 实现、无 XMCC/TIMI 驱动 → `smcFanControl`/`Macs Fan Control` 控不了本机；DEBUG 版 `ssioec=debug` 可只读探测 EC 寄存器（需自编 DEBUG 版，未随套件）。ECEnabler 不是只读工具；`ioreg` 不能写 EC；用户态写 EC 只有 root 私有的 `AppleACPIPlatformUserClient`（ABI 未文档化）。④ 可先做无害测试：macOS 下按 Fn+K 看风扇/噪音是否变化（同代 TIMI 机型由 EC 自己处理 Fn+K，无需 OS 写入）。⑤ 硬门槛（全表已完成，还差后半）：任何 EC 写入/SMI 调用前还必须先完成「只读 EC RAM dump」——Mechrevo 案例里 EC 写错可触发 fail-safe watchdog（风扇永久 5000+ RPM）或 0 °C BD PROCHOT 0.8 GHz 冻结。详见 `温控\README.md` §5.1–5.2。
- **还缺什么（下一步，可选）**：① **只读 EC RAM dump**（0x00–0xFF，空闲 / 满载 / Fn+K 前后各一份）——这一步仍未做，需要一次 Linux Live U 盘（Ubuntu/Mint，无需安装）：`sudo modprobe ec_sys write_support=0` 后 `sudo cat /sys/kernel/debug/ec/ec0/io > /mnt/usb/ec0-idle.bin`（满载后 `ec0-load.bin`、按 Fn+K 前后各取一份；**不要写**，不要带 `write_support=1`）。只有它能确认 EC 侧风扇/模式寄存器（候选 0x6A `TUBO`、0x58 `WHKE`、0x93–0x95、0x98、0x9B、0x9D、0xE4）。② 真机 macOS 上做 §3 的 A/B，确认 PL1/PL2 生效与温度/噪音变化。在拿到 EC dump 并有安全回退方案前，不做任何 EC 写入/SMI 调用。
- 详细寄存器/测试矩阵/来源：`温控\README.md`（总览与全表分析）、`温控\SSDT-PL1-源码\README.md`、`温控\SSDT-PL2-源码\README.md`、`温控\test\`（harness + 测试矩阵 `matrix.out`）、`温控\ACPI-全表\README.txt`。

**来源（2026-12-25 检索）**：本机 OEM DSDT（`CPWR` 21409–21418、`SPL1/RPL1/GUAM` 21424–21550、`HBUS` 3885、`GMHB` 4030、`PEPD._DSM` 50171–50220）与 SSDT-08（`TZ00/TZ01`、`_SCP`、`TUBO`）；Linux `drivers/powercap/intel_rapl_msr.c`、`intel_rapl_common.c`；`https://github.com/JulioNectar/Hackintosh-XPS13Plus-IrisXe-Tahoe`（`src/NootedGreen/kern_xepm.cpp`）；`https://github.com/b00t0x/WhateverXe`（0.9.0、issues #227/#375）；NullMoth `nullmoth-nvidia-3.4.1` 文档（`NVRM_610_*`）；`https://github.com/acidanthera/VirtualSMC`（`Sensors/SMCProcessor`、`SMCSuperIO`）；ACPICA `iasl`/`acpiexec` 20260408；同型号 linux-hardware 探针 `f5385d6b10`（12 张 XMCC SSDT + 8 张 PmRef 表）；低功耗模式实测（i7-1250U，社区 `lamjiidii1` 帖）；旧机型 EC 资料 `nbfc-linux`、`0x57C0DE/RedmiBook-Fan-Mode`；`https://github.com/horshack-dpreview/setPL`（MSR/MMIO 取较低者与微码改写 MMIO 的说法）、`https://github.com/Chinglishwgy/matebook-pwm-builder`（i7-1165G7 TGL-U：MMIO 10 W、0x5938=3、VoltageShiftSecure 1.27 在 Sequoia 15.8.1/Tahoe 26.7.2）、`https://github.com/xCuri0/VoltageShiftSecure`、`https://github.com/sicreative/VoltageShift/issues/78`、`https://github.com/rugarciap/Turbo-Boost-Switcher`、`https://github.com/xnpty/IntelSpeedShiftEPP`、`https://github.com/b00t0x/WhateverXe/issues/375`（i7-1185G7 的 400 MHz 报告）；26.7.5 Recovery 内核扩展 `AppleACPIPlatform`/`AppleACPIEC`/`BootKernelExtensions.kc` 的只读反汇编与 ACPICA `nsinit.c`/`evregion.c`/`evhandler.c`、ACPI 6.4 §11.4.13 `_SCP`；`VirtualSMC` 的 `Docs/EmbeddedControllers.md`、`Docs/SuperIOs.md`；`averycblack/ECEnabler`；`Baichun-Song/mechrevo-toolbox`（MechrevoEC）；`zhen-zen/YogaSMC`；`pandariayu/thinkbook-toolbox`；OEM 全表（2026-12-25 新增）：本机 16 张 OEM ACPI 表（`温控\ACPI-全表\`，Windows 注册表导出）的 `DSDT`（`CPWR`/`\PWRU`/`\PPL1`/`SPL1/RPL1/GUAM`）、`SSDT-08`（EC RAM、`AMW0`）、`SSD1`（`PNVS`/`ACM`）、`SSD2`（DTT：`IETM`/`TCPU`/`TFN1`/`SEN1–5`/`PPCC`/`CPL0–2`/`CPNU`/`STDP`）、`SSD7`（PTID）、`SSDB`（PEGP/NXHC）、`SSDC`（GPCD）；PL1/PL2 位定义与单位另核对 `https://github.com/torvalds/linux` `drivers/powercap/intel_rapl_msr.c`、`tools/power/x86/turbostat/turbostat.c` 与 `https://github.com/horshack-dpreview/setPL`（`setPL.sh`）。以上第三方结论未经本机验证。

### 5.12 内置麦克风（Intel SST DMIC 阵列）——IntelSSTDMIC 1.0.8 尝试（2026-12-25 晚新增，未真机验证）

**硬件事实（已核实）**：本机内置麦克风**不是** CX11970 codec 上的模拟输入，而是挂在 Intel cAVS 2.5 音频 DSP（PCI **8086:A0C8**，Windows 设备 `INTELAUDIO\CTLR_DEV_A0C8&LINKTYPE_02&DEVTYPE_00&VEN_8086&DEV_AE20&SUBSYS_21291D72&REV_0001`，驱动 10.29.0.9467）上的 **2 麦 PDM 阵列**。Windows 侧 `GetSystemFirmwareTable('ACPI','NHLT')` 导出的 NHLT 表（3,904 字节，SHA-256 `b25c770b…da7298c`）含 3 个端点：端点 0 = link type 2（PDM）、DID `0xAE20`、capture、类型 1（mic array）、vendor type `0x0F`、nb_mics=2、2 声道 / 48 kHz / 16 bit；端点 1、2 = link type 3（蓝牙）。

**为什么之前说“不支持”**：macOS 没有 Intel SST/cAVS 的 DMIC 驱动；AppleALC / SimpleHDA / VoodooHDA 只能驱动 HDA codec（CX11970）上的模拟输入（耳机麦/LineIn），拿不到挂在 DSP 上的 PDM 麦（AppleALC 里 layout 的 Mic 只对耳机孔模拟输入有效）。所以单纯换 `alcid=` 解决不了内麦。

**本轮尝试的组件**：`IntelSSTDMIC.kext` **1.0.8**（`qqaoshi888/IntelSSTDMIC`，2026-12-21 发布，BSD-3-Clause；发布资产 `IntelSSTDMIC.kext.zip` 734,629 B，SHA-256 `dfd76204ff42e0d498dc8543c20b7c240f98a79bd2a57e9d21974b1c3d49432f`，与 GitHub API digest 一致；已归档 `软件\macOS\IntelSSTDMIC-1.0.8-RELEASE.zip`）。

- **原理**（来自 README / 上游 PR）：用 Lilu 钩住 AppleHDA 的 `AppleHDAEngine::convertInputSamples`（取样本）与 5 个生命周期函数（`AppleHDAEngineInput::initHardware`、`AppleHDAEngine::performAudioEngineStart`、`AppleHDAEngineInput::performAudioEngineStop`、`AppleHDAEngineInput::stopHardware`、`AppleHDAEngineInput::performFormatChange`）；把 Intel 生产签名的 SOF 固件（`sof-tgl.ri`，README 称已编进二进制）载入 cAVS DSP，沿 DMA 环读 DMIC 样本，替换“内置麦克风”输入引擎的采样来源；设备名/音量控制/权限/Core Audio 路径仍是 Apple 原样，耳机麦、LineIn、HDMI 与所有输出走原生。失败时工厂回落到 native 引擎（`CreateError` 记录原因），**不影响现有 AppleHDA 音频**。
- **匹配与依赖**：`IOPCIPrimaryMatch` 含 `0xa0c88086`（本机 8086:A0C8）与 0x9DC8/0xA348/0x02C8/0x06C8/0x43C8/0x34C8/0x51C8 等同族 HDA 控制器；`OSBundleLibraries` 仅要求 Lilu ≥ 1.2.0（本机 1.7.2）+ IOPCIFamily/IOACPIFamily/kpi；Mach-O 为 `MH_KEXT_BUNDLE`（x86_64）且带代码签名段。Bundle ID 是 `com.labrouss.IntelSSTDMIC`（源码谱系接自 `labrouss/TGLDmic` / `qqaoshi888/TGLDmicEx`）。
- **内置 layout（Info.plist `IntelSSTDMLayouts`，7 个）**：1 = Tiger Lake 2 麦立体声（`sof-tgl.ri`、streamIndex 6、pcmTag 7、pipelineId 57、源 48 kHz / 4ch / S32_LE → HDA 2ch，含 44.1/48 kHz）；2 = Comet Lake 4 麦；**3 = Tiger Lake 2 麦单声道混音**（HDA 1ch）；4 = Alder Lake 2 麦；5 = 小新 Pro 13 2020（CML）；6 = HP EliteBook 840 G6（CML）；7 = 小新 Pro 16 IRH8（ADL）。`codecs` 字段（1/3 写的是 ALC257）按 README 只是元数据，**不参与运行时匹配**（运行时从 AppleHDA 认领输入引擎）。`-sstdmiclayout` 是主开关：`1` 选 layout 1、`3` 选单声道混音、`auto` 读 NHLT 按 PDM 麦数选、`0` 或 `-sstdmicoff` 关闭、缺省且 PCI 子系统不在 `subsystems` 列表时不建 DSP 引擎（保持原生）。
- **上游验证到什么程度**：
  - PR #11（2026-12-07 合并；标题 “Fix DMIC hook on kernel-collection boots and codecs without IMic engines”）修了三件事：① 内核集合启动 / SimpleHDA 内存加载 AppleHDA 时 `onKextLoad` 给的回调地址不对 → 改为从 kmod 列表取真实 `__TEXT` 走 Mach-O 符号表路由；② codec 没有 `InternalMic` 名字的引擎时，认领“唯一的非 SPDIF 输入引擎”；③ 补 `Start` 事件（限速）确保 DSP 会话启动。作者在 **ThinkPad X1 Carbon Gen 10（Alder Lake i7-1260P，ALC287，macOS Tahoe，SimpleHDA + AppleALC layout 13）实测内麦录音成功**：`HookSolveError=0`、`HookRouteEngine=31`、`HookEngineOurs=808`、`ImicTag=1`、`DspAlive=Yes`、`LastError=OK FW_READY`、`HookFills/HookFillOk=735/735`。PR 特别注明：**AppleALC layout 必须真的建出输入引擎**（ALC287 的 layout 7 没有输入 pin、完全没有输入引擎；13/21 可以）。
  - issue #3（ThinkPad X13 Gen1，Comet Lake，ALC257）在 1.0.7 解决（2026-12-23 留言）；issue #8（X1C Gen9，**Tiger Lake 8086:A0C8**，macOS 15.8.3，ALC287，layout 11 无输入引擎）仍未闭环（PR #11 作者说未在该机复测）；issue #12 报“hook/认领都成功但默认内麦引擎 tag 3 对不上、切 tag 2 就成功”。**已实测成功的都是 Realtek（ALC287/ALC257/ALC215），没有 Conexant CX11970 + TGL-H35 先例。**
- **本机适配判断（推断，未验证）**：AppleALC 1.9.8 的 `Info.plist` 里 CX11970（`CodecID 351346896` = `0x14F120D0`）有 3 个 layout（12/13/14，名 “CX8400” 同族）。**layout 13**（“Conexant CX11970 (CX8400) for Acer Swift 3 SF313 (Ice Lake) by b0ltun”，`ConfigData` 80 B）配置了：0x77 内置扬声器（0x90170110，`0c 02` EAPD）、0x67 耳机输出（0x04214010，`0c 02`）、0x97 Line In 插孔（0x04819020）、**0xA7 内置 Mic**（0x90A00120：fixed、internal、device=Mic In），并给 0x97 与 0xA7 都发了 `07 24`（Pin Control：IN_EN + VREF 80%）——也就是说 layout 13 应能让 AppleHDA 建出一个带内置麦源的输入引擎（或至少一个非 SPDIF 输入引擎），满足 IntelSSTDMIC 的认领前提（PR #11 的“无 IMic 引擎”→认领唯一非 SPDIF 输入引擎）。layout 12 / 14 没有给 0xA7 发输入使能。本机能否出声仍取决于：DSP 固件能否在 A0C8 上起来、streamIndex/pcmTag/pipelineId（6/7/57）是否适配 CX11970 平台、2 麦几何与 layout 1 是否一致——这些只能真机验证。

**本轮已做的改动（只动路线一 `EFI\`，NullMoth EFI 未动）**：

1. `EFI\OC\Kexts\IntelSSTDMIC.kext\`：3 个文件，与发布 zip 内容一致——`Contents/Info.plist` 12,594 B（SHA-256 `cf1c7b363ae79a64d0f0ce7b191e659ed027dc40031c07ae5c6549b7f7e88ef6`）、`Contents/MacOS/IntelSSTDMIC` 1,801,056 B（`36c258041c844e1122d6e5fb0d62e461950a0e908388857e8ec759e6f3d64789`）、`Contents/_CodeSignature/CodeResources` 2,200 B（`6686de10a28a2fe11b36cbb86dcbacc827cfc4ea116b4dabf1845e5aee629e9b`）。
2. `Kernel→Add` 新增第 **12** 条（在 SimpleHDA 之后、IntelBluetoothFirmware 之前）：`Arch=Any`、`Enabled=True`、`BundlePath=IntelSSTDMIC.kext`、`ExecutablePath=Contents/MacOS/IntelSSTDMIC`、`MinKernel/MaxKernel` 空；总条目 32 → **33 条 / 29 启用**。
3. `NVRAM boot-args` 末尾追加 **`-sstdmiclayout=1`**。
4. 归档 zip 进 `软件\macOS\IntelSSTDMIC-1.0.8-RELEASE.zip`（`软件\SHA256SUMS.txt` 已加该行）。
5. `软件\macOS\tools\oc-postinstall-diag.sh`（16,378 → 18,437 B）：第 6 节音频新增 IntelSSTDMIC 的 ioreg/kmutil/HDEF layout 检查与阅读指南。
6. 未安装任何其他 DMIC kext（`TGLDmicJK`、`DMICadapt`、`TGLDmic` 等都与 IntelSSTDMIC 钩同一组 AppleHDA 函数，**同一时间只能用一个**；Lilu 规定两个插件钩同一函数会 panic）。

**真机验证步骤**：

1. 保持 boot-args 里有 `alcid=13` 与 `-sstdmiclayout=1`；重启后先跑 `bash oc-postinstall-diag.sh`（或看桌面报告）。
2. 快速手动核对：

   ```bash
   kmutil showloaded | grep -i IntelSSTDMIC
   ioreg -lw0 -r -c IntelSSTDMIC | grep -E 'LayoutId|LayoutName|EngineClass|CreateError|LayoutDisabled|DspActive|DspAlive|Streaming|SetupDone|LastError|ImicTag|ImicStreams|HookRouteOk|HookRouteEngine|HookFills|HookFrames|HookSoleClaim|InputEngineCount|UnclaimedEngineDesc|Log'
   system_profiler SPAudioDataType
   ```
3. 录一段：**QuickTime Player → 文件 → 新建音频录制**（或 语音备忘录），麦克风选“内置麦克风 / Internal Microphone”（或 AppleHDA 由 layout 13 建出的那个输入），说话看电平、录 3–5 秒回放；插耳机再试耳机麦是否仍工作。
4. **期望（照上游）**：`EngineClass=TglDspAudioEngine`、`DspActive/DspAlive=Yes`、`LastError=OK FW_READY`、`HookRouteOk` 非 0（生命周期钩子路由成功）、录音时 `SetupDone/Streaming=Yes` 且 `HookFills/HookFrames` 递增；系统设置 → 声音 → 输入 出现输入设备且音量条随说话跳动。
5. **没成功时怎么看**（把 diag 报告发回即可）：
   - `CreateError` 有值 / `EngineClass=native`：DSP 初始化失败，kext 已自动回落原生路径（现有扬声器/耳机音频不变）。看 `Log` 里 `bad firmware manifest`、`DSP not alive`、`layout %u initialize failed` 等提示。
   - 钩子成功但 `HookFills=0`、`ImicTag` 不对：类似上游 issue #12 / #8 的 tag/描述符匹配缺口，需要上游改代码；可带 diag 报告去提 issue。
   - 有声音但小/失真：`-sstdmicgain=<pct>`（0–400）；声道不对试 `-sstdmiclayout=3`（boot-args 里把 1 改 3，一次只改一个变量）。
   - `SPAudioDataType` 里**完全没有输入设备**：说明 AppleALC layout 13 没建出输入引擎（或没被采用）。先看 diag 里 HDEF 的 `layout-id` 是否为 `0x0D`；再考虑换 `alcid=12`/`14` 对照（但 12/14 没给 0xA7 发输入使能，可能仍无内置麦引擎）。
   - 需要更详细日志时在 boot-args 加 `-sstdmicdbg`（Lilu 调试日志，非必需）。
6. **不想用/回退**：
   - 只关 DSP：删掉 boot-args 末尾 `-sstdmiclayout=1`（或加 `-sstdmicoff`）；kext 保持加载但也走原生路径。
   - 完整回退：把 `Kernel→Add` 的 IntelSSTDMIC 条目 `Enabled` 改 `False`（或删掉整段 `<dict>`）并删掉 `-sstdmiclayout=1`，`ocvalidate` 后重启；`IntelSSTDMIC.kext` 目录留着无妨。
   - 整份 config 退回本轮之前：用 `回退备份-20261225-未适配尝试\EFI-config.plist` 覆盖 `EFI\OC\config.plist`（原 SHA-256 `67a4f250…7e1b2bfc`）；诊断脚本/清单同目录有备份。

**风险与边界**：这是**未验证的第三方内核扩展**（通过 Lilu 钩 AppleHDA 6 个符号）；上游对小 BAR/异平台只在 Realtek 机型上实测过，本机属首次尝试。失败按设计回落原生 HDA 引擎，逻辑上不影响扬声器/耳机输出与耳机麦；但若遇到启动卡顿、音频异常或 panic，立即按上面完整回退。上游声明“只在没有 IMic 引擎时才认领唯一输入引擎”，所以有专有内麦引擎的机型不受影响；对本机（无 IMic 引擎）它会把唯一的非 SPDIF 输入引擎认作内麦——如果 layout 13 同时建出 Line In 与 Internal Mic 两个输入引擎，只会动“内麦”那个；若只有一个，则那个输入（可能是耳机孔 Line In）会被替换成 DMIC 数据，耳机麦可能因此失效（上游 issue #3 也提到耳机麦克风切换问题）。

**备选组件（本轮未下载/未采用，仅记录）**：`Jeffrey-tech14/TGLDmicJK` 0.6.6（2026-12-12；面向 SimpleHDA 1.0.3 + AppleALC 1.9.8 on Tahoe；boot-args `-tgldmiclilu` / `-tgldmicgain` / `-tgldmicoff` / `-tgldmicdbg`；作者只验证 8086:9DC8）；`artem3333kot/DMICadapt` v1.0.0（独立 LatSOFAudio-kext，须装 `/Library/Extensions`，拓扑来自 ADL 1235U）；`labrouss/TGLDmic` v0.5.0、`adjirade/IntelSST-DMIC` v0.9.4、`new-green/VoodooHDA-SOF` v3.6.9-sof6。它们的验证机型也都是 Realtek codec。若 IntelSSTDMIC 在本机失败，下一步可换 TGLDmicJK 做单一变量对照（先移除 IntelSSTDMIC 条目与 `-sstdmiclayout=1`）。

**来源（2026-12-25 检索）**：`https://github.com/qqaoshi888/IntelSSTDMIC`（release `1.0.8`、README、PR #11、issues #3/#4/#8/#12）；本机 Windows PnP 枚举与 NHLT 导出（3,904 B）；本机 `EFI\OC\Kexts\AppleALC.kext\Contents\Info.plist` 的 CX11970 条目（`CodecID 351346896`，layout 13 ConfigData 解码）；本机 `EFI\OC\Kexts\IntelSSTDMIC.kext\Contents\Info.plist`。第三方结论未经本机验证。

---

## 6. 常见问题与调参

| 现象 | 处理 |
|---|---|
| 进入 macOS 时内屏黑屏/闪烁后才亮 | 已带 `-wex-tgl-edp-keep`（README 推荐的 Tiger Lake 笔记本方案，代价是保持固件训练的 8 bpc）。若颜色发灰/色深偏低，可去掉该参数，让 macOS 自行选择色深（可能重新黑屏，二者取其一） |
| 开机约 1 秒就 panic（日志 `Fault CR2: 0xff654c0f` 或停在 SPI 相关处） | 确认 `Booter → Quirks → DevirtualiseMmio=False`、`Booter → MmioWhitelist` 为空（本 EFI 已设置，见 §5.8） |
| 内核崩溃/花屏，怀疑 DVMT | 确认 BIOS 是否可设 96MB：能设就设 96MB，并**同时删掉** `-igfxdvmt` 及 `framebuffer-patch-enable`/`framebuffer-stolenmem` 两项属性；不能设（60MB 固定）则保持现状 |
| 只有 60 Hz / 没有 120 Hz、分辨率列表不对 | 先做 §5.5 的自检（`system_profiler SPDisplaysDataType`、`AppleIntelTGLFrameBuffer` 的 `TGLTopology/Refresh/CDCLK`），确认驱动报告的时序；保持 `-wex-tgl-edp-keep`。**不要**加 `-wex-edp-*`、`-igfxmpc` 之类非官方参数或伪造 EDID |
| 没有 HiDPI 分辨率 / 想要 1280×800 HiDPI | 用 `软件\macOS\tools\hidpi-override.sh`（§5.5）：`sudo bash hidpi-override.sh apply --looks 1280x800`，注销/重启；不生效先 `restore`，再试 `--tahoe-flags` 或 `--legacy12` |
| 外接显示器不亮/重连后黑屏 | README 已知问题（USB-C 重连后可能黑屏、DP 重连可能黑屏/冻结、MST/Thunderbolt 输出未支持）；尽量插好再开机 |
| 无声音 / 耳机无声 | 本 EFI 已加 **SimpleHDA 1.0.3**（`Lilu → AppleALC 1.9.8 → SimpleHDA`，layout 13 / `alcid=13`）。先按 §5.7 查 `kmutil showloaded \| grep -iE 'SimpleHDA\|AppleALC\|AppleHDA'` 与 `SimpleHDA*` ioreg 状态。若仍无声：换 `alcid=12`/`alcid=14` 试；或禁用 AppleALC 条目让 SimpleHDA 单飞；或加 `-shdaoff` 后用 NMXAudio（`nullmoth-nvidia-3.4.1.tar.gz` 解压后 `sudo ./install.sh --audio-only`，与 SimpleHDA 二选一，见 `EFI-NullMoth-使用说明.md` §8.2）；或装回 Sequoia 15.8.x。内置麦克风为 Intel SST 数字阵列（不在 CX11970 codec 上），2026-12-25 晚已加 IntelSSTDMIC 1.0.8 + `-sstdmiclayout=1` 尝试，见 §5.12 |
| 内置麦克风没有输入 / 录音无声 | 路线一已加 **IntelSSTDMIC 1.0.8** + `-sstdmiclayout=1`（§5.12，未真机验证）。先跑诊断脚本看第 6 节：`kmutil showloaded \| grep -i IntelSSTDMIC` 是否加载、`ioreg -lw0 -r -c IntelSSTDMIC` 的 `EngineClass`（期望 `TglDspAudioEngine`）/`CreateError`/`DspActive`/`LastError`/`HookRouteOk`/`HookFills`、HDEF `layout-id` 是否 `0x0D`、`system_profiler SPAudioDataType` 有没有输入设备；录音用 QuickTime Player → 新建音频录制。若 `EngineClass=native` 或 `CreateError` 有值 → DSP 未起，kext 已回落原生（把报告发回）；可试 `-sstdmiclayout=3`（单声道混音）；完全关掉：删 boot-args 的 `-sstdmiclayout=1` 或加 `-sstdmicoff`。仍不行就按 §5.12 回退，并先用耳机麦/USB 声卡/蓝牙耳机麦替代 |
| 触控板不动 | 保持 `-vi2c-force-polling`（**不要去掉**，VoodooGPIO 1.1 没有 Tiger Lake GPIO 类）。依次查：① `ioreg -p IOACPIPlane -r -n TPD0 -lw0` 的 `_STA=0x0F`（不是则按 §5.6 查 OSYS/TPMD/TPTP，不要盲目加 SSDT-TPD0）；② 按 §5.6 的 12 节点链逐个 `ioreg -c` 看停在哪一环；③ `BusConfig` 五值（判断 Info.plist 计时是否被 ACPI SSCN/FMCN 覆盖）；④ 内核日志是否有 `Got bus configuration values` / `Forced polling mode` / `using polling instead` / `Putting device into Precision Touchpad Mode`，有无 `Could not find GPIO controller` 或 I2C NAK/timeout；⑤ 若日志正常但完全无反应，用 `回退备份-20261224\` 的原 Info.plist 做 A/B 并回传报告 |
| 触控板能动但系统设置没有“触控板”/手势不生效 | 查 `VoodooInputSimulatorDevice`（应 VID 0x5AC / PID 0x281）与 `AppleMultitouchTrackpadHIDEventDriver`（含 provider/所属 kext）是否绑定（§5.6）；未绑定时做单一变量实验：`VoodooI2C.kext` 的 `ProductIDArray` 改为 `628, 641`（628 只是过滤器；Apple 内建规则可能还看 VID/PID/usage，不一定有效） |
| 睡眠唤醒后触控板失灵 | VoodooI2C 2.9.1 已知唤醒竞态（issue #582）；按下面“睡眠后睡死”一行建议避免睡眠；重启后触控板消失时做一次完全关机再开机 |
| 键盘无反应 | 检查 `VoodooPS2Controller` 与 `VoodooPS2Keyboard` 在 Kernel→Add 中均启用 |
| Wi-Fi 不出现 | 确认系统为 macOS Tahoe 26.7.x（ForbiddenItlwm 0.8.0-alpha.2 Tahoe 构建限定 25.0.0–25.99.99，Sequoia 下不会加载）；检查 `csr-active-config=03080000`、`built-in` 属性；确认 `Kernel → Add` 里 ForbiddenItlwm 的 Min/Max Kernel 为 `25.0.0–25.99.99` 且启用 |
| 蓝牙打不开/不稳定 | 确认 `IntelBTPatcher.kext` 是**禁用**状态（这是 BTLEAdvFixup README 的要求；两者同钩一组函数，本条目在 BTLEAdvFixup 之前会安全让路，只有后加载才 panic）、boot-args 有 `-btleadv`、`BTLEAdvFixup 0.9.15` + `IntelBluetoothFirmware 2.5.0` + `BlueToolFixup 2.7.3` 已加载（§5.7）；`-ibtcompatbeta` 已无效可忽略。仍异常时可试加 `-btlfxboardid`（BlueToolFixup 的板号检查放宽开关，未默认启用）；在“系统设置→蓝牙”关开一次；删除配对后重新配对（0.9.15 已修正“搜索时配对需点多次”）；仍不行按 §5.7 的三步退回 IntelBTPatcher |
| 部分 USB 口/摄像头/蓝牙/外置盘不识别 | 见 §6「USB 端口映射」 |
| 睡眠后睡死/无法唤醒 | Tiger Lake 笔记本无 S3，本项目睡眠/唤醒仍属实验性质。建议禁用睡眠：系统设置 → 锁定屏幕 → “显示器关闭时进入睡眠”设为“从不”；或 `sudo pmset -a sleep 0 disksleep 0`；合盖前先关机/保持外接电源。可选 S0ix 实验 SSDT（`SSDT-DEEPIDLE`/`SSDT-PEPFWD`/`SSDT-LID-PRW0` + S0ixStandby）本 EFI 未包含 |
| CPU 名称不显示/OTA 相关 | 确认 boot-args 里是 `revpatch=sbvmm,cpuname`（boot-arg 优先于 NVRAM，见 §5.8），以及 `revcpu=1`、`revcpuname` 仍在 NVRAM |
| 设备名/界面不是中文 | 本 EFI 已设 `prev-lang:kbd=zh-Hans:252` 且列入 `NVRAM→Delete`（覆盖旧值需 Delete）；SimpleHDA 另可用 `shda-lang=zh_CN` 强制中文设备名 |
| 系统自动更新后失效 | WhateverXe 0.9.0 / Graphics 0.4.6 支持 Tahoe 26.7+ 与 Sequoia 15.8.x；**macOS 27 不支持**。**升级 26.x 前先临时去掉 `-btleadv` 启动一次**（BTLEAdvFixup 要求），装完再按新版本确认 Tahoe 构建是否匹配（26.7.5 已匹配）、加回 `-btleadv` 并重启。更新后若图形异常，重装 `WhateverXe-Graphics-0.4.6.pkg`；SimpleHDA 若失效看上游是否更新；ForbiddenItlwm/BTLEAdvFixup 若失效需等上游更新 |
| 指纹识别 / 想用 Touch ID / 只想用指纹登录 | 本机指纹（Goodix USB 27C6:581A）**不可用，连只用于开机/注销后的登录窗口也不行**：macOS 没有该传感器驱动，系统登录/Touch ID 只认 Apple Secure Enclave（T2 或 Apple 芯片），本机没有，改 SMBIOS 不能模拟。macOS 上的第三方先例（HackintoshFP、hack-touchid、RidgeKey）只覆盖**已登录后**的锁屏/sudo/管理弹窗，锁屏也只是“指纹匹配后自动输入保存的密码”，且都不支持 581A；重启/注销后的登录窗口、FileVault 仍需密码（hack-touchid 实测过登录窗口插件，结论是第三方插件无法替代 Apple 登录密码框）。**不要**安装来源不明的“指纹驱动/Touch ID 补丁”。原因、证据与自查命令见 **§5.10** |
| 温控 / 风扇 / 温度 | **已加 CPU 功耗墙**：两套 EFI 的 `SSDT-PL1.aml` 在 macOS 下把 PL1 限到 25 W、`SSDT-PL2.aml` 把 PL2 限到 35 W（按 `\PWRU` 动态换算、只降不抬；备选 PL1 15/20/25/30/35 W、PL2 25/30/35/40/45/50 W 复制覆盖即可切换，或把 `ACPI→Add` 对应条目 Enabled 改 False 撤回）；**风扇无控制**（16 张 OEM 全表已核对：TFN1 `_FSL` 为空方法、PTID 仅遥测、EC RAM 的 ACPI 字段无风扇寄存器；EC 固件自主）；可另用 `sudo pmset -a lowpowermode 1`（恢复 `0`）叠加省电。仍只有 `SSDT-PLUG`/XCPM Quirks/只读 `SMCProcessor`，`SMCSuperIO` 禁用，未加 kext/boot-arg。详见 **§5.11** |
| 想回到 Windows | F12 选 `Windows Boot Manager`；或 OpenCore 菜单应能直接列出 Windows（`ScanPolicy=0`）。从 Windows 启动后再进 macOS 若进不去，多半是 Windows 更新改了启动顺序，用 F12 选内置盘 OpenCore 即可 |
| 引导项里出现多个重复项 | OpenCore 菜单按空格显示辅助项属正常；`Reset NVRAM` 请谨慎（会清掉固件里的启动顺序，需再到 F12 选一次） |

### USB 端口映射（建议做一次）

- 本机 A0ED 控制器的 RHUB 超过 macOS 的 15 端口上限（按 DSDT 的 PCHS 分支：PCHL 约 18 个端口地址 = HS01–HS12 + SS01–SS06，PCHH 为 26 个；本机 Windows 报 GPIO `INT34C5`，按 DSDT 逻辑 PCHS≠PCHH，且 USB2 摄像头/指纹/蓝牙在端口 6/9/10，排除 PCHN，应为 PCHL——旧资料写的“26 端口”是 PCHH 情形），EFI 现用 `USBToolBox.kext + UTBDefault.kext`（空映射）+ `SSDT-USB-Reset` + `XHCI-unsupported` 保持默认拓扑，多数情况下内置 USB 设备可用；若外设/摄像头异常或睡眠唤醒后 USB 掉线，建议生成专用映射。
- 步骤：在 Windows 上运行 **USBToolBox tool**（`https://github.com/USBToolBox/tool/releases`，Windows 版）→ 按工具提示用 U 盘/外设逐个插拔所有物理口完成发现（若工具里能看到 Windows 下的端口）→ 生成 `UTBMap.kext`（与 `USBToolBox.kext` 配套）。把生成的 `UTBMap.kext` 放入 `EFI/OC/Kexts`，在 `Kernel → Add` 中**用 UTBMap.kext 替换 UTBDefault.kext**（保持 USBToolBox 在前）。

---

## 7. 已知限制与未验证项（请务必知情）

**硬件层面不可用或大概率不可用**

- 独显 NVIDIA MX450：macOS 无 Turing 驱动，已屏蔽；指望它接外屏不现实。
- 指纹（Goodix USB 27C6:581A）：**不可用**（连只做开机登录窗口也不行，现有第三方先例只覆盖已登录后的锁屏/sudo）。macOS 无该传感器（Goodix GM168SEC，match-on-host）驱动，也没有第三方系统级生物识别接口；Touch ID/钥匙串/FileVault 依赖 Apple Secure Enclave（T2 或 Apple 芯片），本机没有，改 SMBIOS 不能模拟。详见 §5.10。
- 温控/风扇：**CPU 侧已加 PL1 25 W + PL2 35 W 功耗墙**（`SSDT-PL1.aml`/`SSDT-PL2.aml`，仅 Darwin、按 `\PWRU` 动态换算、只降不抬，未真机验证；备选 PL1 15–35 W、PL2 25–50 W 可换），macOS 自带 `pmset -a lowpowermode 1` 可叠加。**风扇仍无控制**：16 张 OEM ACPI 表已全部取得并核对——TFN1 的 `_FSL` 是空方法（无 ACPI 设定路径）、PTID 只是遥测桩、EC RAM 的 ACPI 字段没有风扇/转速寄存器，`H_EC.CFAN` 等在 16 张表里没有定义——风扇由 EC 固件自主控制。没有 EC/SMM 写入、降压或睿频关断；只读 EC RAM dump 尚未做。详见 §5.11。
- 内置数字麦克风（Intel SST 麦克风阵列，挂 cAVS 8086:A0C8，不在 CX11970 上）：macOS 没有原生 DSP/DMIC 驱动。2026-12-25 晚已尝试第三方 `IntelSSTDMIC 1.0.8` + `-sstdmiclayout=1`（§5.12；上游只在 Tahoe + SimpleHDA + AppleALC layout 13 的 Realtek 机型上成功，本机 CX11970/A0C8 未验证；失败时自动回落原生路径）。在真机确认前按“无输入”对待。
- 传感器（Intel ISH，A0FC）：未驱动；`SSDT-ALS0` 仅为满足 `SMCLightSensor` 的占位。

**实验性/未验证项**

- **Tiger Lake-H35（i7-11390H，96 EU）不在 WhateverXe README 的实测机型表中**（表内笔记本实测为 Tiger Lake 48 EU；80 EU 为 Tiger Lake 迷你主机）。同代 96 EU 理论兼容，但属于“首批吃螃蟹”范围，能否点亮/稳定需实测。
- 本机 2560×1600 **120 Hz** 面板在高刷新率/色深下的表现未验证；EDID 为 8 bpc、`-wex-tgl-edp-keep` 保持固件训练模式，**不要期待 10 bpc**。HiDPI 只有 1280×800（2× = 原生 2560×1600，不经缩放器）理论上不影响刷新率（是否被 macOS 接受仍需实测）；其余档位需缩放器，可能被限制到 60/90 Hz 或不被接受，1920×1200 档还受 60 MiB stolen 预算限制（§5.5）。README 已知问题包括：部分图形转换操作可能令应用崩溃、部分计算/视频并发负载可能挂起 GPU、Safari 视频偶发掉帧、FairPlay 播放不支持、DP 重连异常。
- 音频：`layout-id 13`（AppleALC/SimpleHDA 对 CX8400/CX11970 的资源）对“小米笔记本 Senary CX11970”的扬声器/耳机脚位是**推断匹配**，未实测；可能需换 12/14。SimpleHDA 1.0.3 的“外置 AppleALC 协作模式”上游只做过构建与模拟验证、**未做真机共同注入验证**（`Verification.json` 的 `hardware_audio_verified:false`），本机属于首批真机尝试；失败时可按 §5.7 退到 SimpleHDA 单飞 / NMXAudio / Sequoia。
- 触控板（ELAN230D）：VoodooI2C 2.9.1 + 轮询链路在 ACPI 层已核实（`TPD0` 的 `_STA` 依赖 `OSYS≥0x7DD` 与 Intel PTT），但 VoodooI2C 的 TGL-LP 计时调整（120 MHz / 230 ns）**未在本机做真机 A/B**，而且固件 DSDT 的 ACPI SSCN/FMCN（`USTP=1` 时）会优先覆盖 Info.plist 计时，实际以 `BusConfig` 五值为准（§5.6）；VoodooInput 1.1.7 的 PID 0x281(641) 与 VoodooI2C `Custom MT2 Personality` 的 `ProductIDArray [628]` 是否匹配也需真机确认（§5.6 给出单一变量实验）。整体未实测。
- 蓝牙：BTLEAdvFixup 0.9.15（Tahoe 构建）为第三方实验 fork（alpha 版系 ForbiddenItlwm 0.8.0-alpha.2 发布配套），稳定性不保证；本轮按 README 禁用 IntelBTPatcher 并加 `-btleadv`，是否在本机 AX201 上完整恢复 AirDrop/LE 配对需实测。Wi-Fi（ForbiddenItlwm 0.8.0-alpha.2 Tahoe 构建）同上。
- `DevirtualiseMmio=False` 是依据同 OEM 固件家族的社区报告（§5.8）做的预防性调整，未在本机逐一验证“开 vs 关”；如以后要重新开启，需自行在真机上对比。
- 电池（SMCBatteryManager + ECEnabler）读数可能需要进一步 EC 调试。
- 外接显示（HDMI/USB-C DP）、Thunderbolt 均未验证；不支持 SD 读卡器（本机也没有）。
- 睡眠/唤醒：实验性。
- 温控：`SSDT-PL1.aml`/`SSDT-PL2.aml` 的自制功耗墙只在 ACPICA 解释器里离线验证过（45 组场景（Darwin 42 + 非 Darwin 3）+ 11 个变体冒烟 + 16 张 OEM 表同载命名空间检查），未在真机 macOS 上确认 `ZTHM._INI`/`ZTH2._INI` 的执行与实测效果；`SMCProcessor` 温度键同样未真机验证；EC 侧风扇寄存器仍需只读 EC RAM dump 才能确认。详见 §5.11。
- **系统版本锁定**：本套 EFI 已按 WhateverXe 0.9.0 / WhateverXe Graphics 0.4.6 的官方支持表调整为 **macOS Tahoe 26.7.5（26.7+）**；**macOS 27 不受支持**，请勿升级到 27。Tahoe 是 Apple 最后一个支持 Intel 的 macOS 版本，之后不会再有官方 Intel 支持。Tahoe 移除了 AppleHDA，需 SimpleHDA 才能出声（见 §5.7）；整体仍属第三方实验方案，稳定性不保证。

**数据安全**

- 单盘双系统务必先确认 BitLocker 状态并备份恢复密钥与 ESP；分区操作有数据丢失风险，建议先备份 D: 重要数据。
- 实验性引导 + 未签名内核负载（WhateverXe Graphics 走 AuxKC 机制重建缓存）意味着系统完整性有所放宽（SIP=0x803），请自行评估信任风险。

---

## 8. 文件来源与校验

| 类别 | 来源 / 版本 |
|---|---|
| OpenCore 1.0.8（BOOTx64.efi、OpenCore.efi、OpenRuntime.efi、ResetNvramEntry.efi、ocvalidate.exe） | acidanthera/OpenCorePkg 1.0.8 RELEASE 官方 zip |
| WhateverXe.kext 0.9.0 | b00t0x/WhateverXe RELEASE zip（`WhateverXe-0.9.0-RELEASE.zip`，SHA256 `CD360DF8065B0A4A2EE360885F3B4EFF20736E8A9A4DCCC229E9BAFC14C33E28`，与官方 `SHA256SUMS` 一致） |
| AMFIAnchor 0.1.2、AMFIAnchorInjector 1.0.0 | b00t0x/AMFIAnchor（Injectors 目录，无二进制） |
| Lilu 1.7.2、AppleALC 1.9.8、VirtualSMC 1.3.9 及插件、RestrictEvents 1.1.7、NVMeFix 1.1.4、BrightnessKeys 1.0.4、VoodooPS2 2.3.8、VoodooI2C 2.9.1、VoodooI2CHID、IntelBluetoothFirmware/IntelBTPatcher 2.5.0、BlueToolFixup 2.7.3、XHCI-unsupported 0.9.2、HfsPlus.efi、11 个 SSDT（不含 2026-12-25 自制的 SSDT-PL1/SSDT-PL2，见下）与 3 条 ACPI 补丁 | 取自参考 EFI 仓库 amirrhamzh/Dell-Latitude-7420-EFI（Tiger Lake + Sequoia 15.8.3 实机，经 jsDelivr 镜像逐个下载）；与 4 份 Tiger Lake Sequoia 参考配置交叉核对（Wi-Fi/蓝牙 kext 已换 Tahoe 构建，见下一行）。其中 VoodooI2C 栈的 Info/二进制与 amirr EFI 一致：VoodooI2C 二进制 165,944 字节 SHA-256 `dbb7865eec4eeb0ea4e303789407c8cbbbfa3a944780191bd9943279c64ebe9f`，与官方 v2.9.1、Dortania build-repo 2134ba8、lz-300 的哈希都不同，内嵌 Dortania CI runner 路径，故判断为第三方/Dortania CI 构建（具体 commit 未核实）；其 Info.plist 只有一个 `TigerLake` personality（LP 匹配 + H 时序写在一起），上游 master 已拆成 LP/H 两个 personality。VoodooGPIO 二进制 `c29472606eb6c86f24bf927cada8f1a78107b2659bad813671bd73eb01163643`、VoodooInput 二进制 `b20f06a6f344ef303dde4b7026a41fc6c1d220ebb5b7da3c3d9ac1d2bdadda9e`（均取自 amirr EFI） |
| ForbiddenItlwm 0.8.0-alpha.2（Tahoe 构建）与 BTLEAdvFixup 0.9.15（Tahoe 构建） | retropineaple/ForbiddenItlwm release `v0.8.0-alpha.2`（`ForbiddenItlwm-0.8.0-alpha.2-Tahoe.zip` SHA-256 `7c50b2612448f011b51ac1bdccc149c731b49a45c36af2d30d20c57783e7757a`；`BTLEAdvFixup-0.9.15-Tahoe.zip` SHA-256 `bc47004756fb289946c460a5d3ee9dfbc0f8b10a484fc10c3b041ed849e6268c`；与官方 `SHA256SUMS.txt` 一致）；两套 EFI 的 Min–Max Kernel 均为 25.0.0–25.99.99 |
| ECEnabler 1.0.6 | averycblack/ECEnabler 官方 release zip |
| USBToolBox 1.2.0 + UTBDefault | USBToolBox/kext 官方 release zip |
| **SimpleHDA 1.0.3**（本轮新增） | laobamac/SimpleHDA release `v1.0.3`：`SimpleHDA-Tahoe-v1.0.3-RELEASE.zip`（3,982,876 字节，SHA-256 `b7876d9dc18da056d9dd9467fc4a2efc6bc8b64daeccf6a023770096c0a8dc3e`，https://github.com/laobamac/SimpleHDA/releases/download/v1.0.3/SimpleHDA-Tahoe-v1.0.3-RELEASE.zip ），已解包出 `SimpleHDA.kext`（Info.plist SHA-256 `3fcae1f0…5d8bb4`、二进制 `0e1a5fe9…ac4030c`）放入 `EFI/OC/Kexts/`，zip 留在 `软件\macOS\` |
| **IntelSSTDMIC 1.0.8**（2026-12-25 晚新增，未真机验证） | qqaoshi888/IntelSSTDMIC release `1.0.8`（2026-12-21）：`IntelSSTDMIC.kext.zip`（734,629 字节，SHA-256 `dfd76204ff42e0d498dc8543c20b7c240f98a79bd2a57e9d21974b1c3d49432f`，与 GitHub API digest 一致；https://github.com/qqaoshi888/IntelSSTDMIC/releases/download/1.0.8/IntelSSTDMIC.kext.zip ），已解包出 `IntelSSTDMIC.kext`（Info.plist `cf1c7b363ae79a64d0f0ce7b191e659ed027dc40031c07ae5c6549b7f7e88ef6`、二进制 `36c258041c844e1122d6e5fb0d62e461950a0e908388857e8ec759e6f3d64789`、CodeResources `6686de10a28a2fe11b36cbb86dcbacc827cfc4ea116b4dabf1845e5aee629e9b`）放入 `EFI/OC/Kexts/`，zip 留在 `软件\macOS\IntelSSTDMIC-1.0.8-RELEASE.zip`；见 §5.12 |
| **VoodooI2C 2.9.1 TGL-LP 计时调整**（本轮修改；尝试性） | 依据 VoodooI2C PR #586（`Add Tiger Lake and Alder/Raptor Lake I2C support`，其中 `VoodooI2CPCITigerLakeLPController`：120 MHz / 230 ns hold，`TigerLakeHController`：133 MHz/42/208/171）与 Linux `spt_i2c_info`；把本地 `VoodooI2C.kext/Contents/Info.plist` 的 `VoodooI2CPCITigerLakeController` 从 TGL-H 值改为 TGL-LP 值（删去两个 falling-time 键，用驱动默认 300 ns）。原 Info.plist SHA-256 `c58de4ac73b6c009704bdf2b93917ebb93d1a1d01c5ee15aba99b2edfe024f1b`（已随包放入 `回退备份-20261224\`），新 Info.plist 两套 EFI 均为 `ee5efcae5bde79e9edbb8a0dd83a3b7f4deadf0400bc81d8343c5dbeeec587b4`。注意：`VoodooI2CControllerDriver::getBusConfig()` 后续会用 ACPI `SSCN`/`FMCN`（本机 DSDT `_SB.PC00.I2C1` 的 `If (USTP)` 内有定义）**覆盖** Info.plist 时序，故该改动是否实际生效要看 `BusConfig`（§5.6） |
| **基础项修正依据**（本轮） | williamalexanda/RedmiBook-Pro-15-2021-Hackintosh README：`DevirtualiseMmio=False`（Tahoe 启动 panic）、SimpleHDA + AppleALC 协作、`AppleXcpmExtraMsrs`、触控板消失需完全关机、Thunderbolt 开机挂 BIOS 等；Mou7s RedmiBook 16 2024 Hackintosh README：同款 BOE 0x09E5 2560×1600 120 Hz 屏的 5 档 2× HiDPI override 格式、AppleALC 1.9.8 layout-id=13 + SimpleHDA 1.0.2、VoodooGPIO PR #23；BTLEAdvFixup 0.9.15 README/源码（禁用 IntelBTPatcher、升级前去掉 `-btleadv`、加载顺序与 #131）；RestrictEvents 文档（boot-arg `revpatch` 优先于 NVRAM）；VoodooInput Changelog / `VoodooInput.cpp`（macOS 12+ PID 0x281）；VoodooI2C 源码 `VoodooI2CControllerDriver.cpp` / `VoodooI2CControllerNub.cpp`（`getBusConfig`/`getACPIParams` 与 BusConfig 属性）；OpenCore `Configuration.tex`（NVRAM Add 需配合 Delete）；XHCI-unsupported `Info.plist`（`0x43ed8086 0xa0ed8086`）；一加平板源码 `ErhaiKeyboard.cpp`/`board.toml`（VID 0x05AC/PID 0x0265=613；DSC bpc=8） |
| **方法参考**（本轮） | yzddmr6/onepluspad-2pro-macos（arm64 平板原生移植）：借鉴其“只读基线 → 单变量 → 回滚”验证流程、VBL 刷新率校准、5 档 2× HiDPI 与触控板测试项；未移植任何二进制/驱动/EDID |
| **套件自带工具**（本轮新增，MIT） | `软件\macOS\tools\oc-postinstall-diag.sh`（只读诊断）与 `软件\macOS\tools\hidpi-override.sh`（HiDPI override 生成/安装/恢复），由本套件编写，SHA-256 见 `软件\README-软件清单.md` 与 `软件\SHA256SUMS.txt` |
| **回退备份**（本轮随包） | `回退备份-20261224\`：`EFI-config.plist`（`74cf0563663d727b02674073179d6294d6b7ba3e66edfd197dc0efdac773d55d`）、`EFI-NullMoth-config.plist`（`3f4af4595172b96f6d51a5521282a91b80e3c9e9414af83837994ab43eecabc9`）、`EFI-VoodooI2C-Contents-Info.plist` 与 `EFI-NullMoth-VoodooI2C-Contents-Info.plist`（均 `c58de4ac73b6c009704bdf2b93917ebb93d1a1d01c5ee15aba99b2edfe024f1b`）、`SHA256SUMS.txt`（恢复方法见 §5.9） |
| **指纹识别（Goodix 27C6:581A）——不可用，未添加任何组件**（2026-12-24 核实；2026-12-25 补查“只做系统登录”） | 本机设备与 Windows 驱动来自 `C:\Windows\INF\oem31.inf`、`WinBioPlugins`（3.0.81.320，闭源 OEM WBDI + SGX enclave）与 `本机配置详细数据.md`；传感器为 Goodix GM168SEC（match-on-host）。上游 libfprint/fprintd 无 581A 支持；Linux 社区 2026-10 起出现未合并的实验驱动（`Space-Dev0/goodix-fingerprint-drivers` PR #48、`Bezzerker/libfprint-goodix581a` 等）；macOS 无 581A 驱动，最接近的先例是 `brkbrlz16/HackintoshFP`（仅 27c6:5125 USB：用户态 `hfpd` + PAM sudo + 登录后锁屏 agent + GUI，非 Touch ID）；`hackintosh-user/hack-touchid` 的 Fpbootd 实验真机测试后确认第三方插件不能替代 Apple 登录密码框、项目已关闭 pre-login；`labrouss/RidgeKey` 同样只覆盖锁屏/sudo/管理弹窗，明确不覆盖重启后的登录窗口。详见 §5.10 的来源列表 |
| **SSDT-PL1 / SSDT-PL2 功耗墙（2026-12-25 新增/第 2 版升级，自制）** | 源码/生成器在 `温控\SSDT-PL1-源码\`（`make_pl1.py` + 5 个 `.dsl`）与 `温控\SSDT-PL2-源码\`（`make_pl2.py` + 6 个 `.dsl`），ACPICA `iasl` 20260408 官方发布编译（0 错误 0 警告；用 OEM DSDT + SSDT-08 作外部表再编译 0 错误 0 警告，AML 哈希不变）。交付 AML（两套 EFI 相同；PL1 均 303 B、PL2 均 340 B）：PL1 —— `SSDT-PL1.aml`=`SSDT-PL1-25W.aml` `f9fee4f4fca422846c9ec6951767262f6cba877c757c6b0725289361eaac430b`、`SSDT-PL1-15W.aml` `c95b44c8bced68e910542e3dce8b11cec7cbc3168a64edacd65e1008a21e7b89`、`SSDT-PL1-20W.aml` `90ae19c7e98d7a32a8a34cd2956fbf8fab88a4cbd62b17026fd9d566aaf90831`、`SSDT-PL1-30W.aml` `8712e0b55d415fbefb93949da74bf940a5ccb16f0a1105d50ec118a4d9d29910`、`SSDT-PL1-35W.aml` `d3e9d16e01e203ee75f5c999f9bca67758a1edb74a05389e64c176c780523860`；PL2 —— `SSDT-PL2.aml`=`SSDT-PL2-35W.aml` `623e04264611eae6a6d88677a7bec355572414b903b46e4f2a618d474a30604a`、`SSDT-PL2-25W.aml` `641b070252560b3de220e764753d25a621b7a5534cd27a3402afa027af118ca9`、`SSDT-PL2-30W.aml` `34a6f6521176b8fea37658bdf968cfb49d34dff52d86d752fd80810a81e8b12b`、`SSDT-PL2-40W.aml` `37f38a1733662589128ca30c97542b652de36aae5b7d466abfa2fb53b56aab4e`、`SSDT-PL2-45W.aml` `ede66541e0077cdf390490a3dfb248d87a1eb997ea4ca981ea10e8b422abf9fa`、`SSDT-PL2-50W.aml` `92fdfb8f91333bdb9bb96095730652bdc1db8efbef1c25a42cc8c0520ac73e0c`。依据：本机 OEM DSDT `CPWR`/`\PWRU`/`\PPL1`（MCHBAR+0x5938/0x59A0）与 Linux RAPL（PL2 = MCHBAR+0x59A4）；同代 macOS 先例 XE-PM（`JulioNectar/Hackintosh-XPS13Plus-IrisXe-Tahoe` `kern_xepm.cpp`）与 setPL；离线验证用 ACPICA `acpiexec` 20260408（`温控\test\`：Darwin 42 + 非 Darwin 3 + 11 变体冒烟 + 16 张 OEM 表同载命名空间检查），详见 `温控\README.md` |
| **OEM ACPI 全表（2026-12-25 补齐）** | `温控\ACPI-全表\`：从 Windows 注册表 `HKLM\HARDWARE\ACPI\...` 导出的 16 张原始表（DSDT + 12 张厂商 SSDT + SSDT-08 + FADT + RSDT；`*.aml` 16 个）与 iasl 20260408 反编译文本（`*.dsl` 14 个，含 DSDT 2,441,954 B）、`README.txt` 与 `SHA256SUMS.txt`；只读存档，不进任何 EFI |
| **回退备份（2026-12-25 温控）** | `回退备份-20261225-温控\`（无温控表状态）：`EFI-config.plist`（`cce642459faa8f47c948cc9bd78fa7834e81fc16bd59274134ac33196c0396b1`）、`EFI-NullMoth-config.plist`（`88adb1b2debddb4069e967f4ad3f220c9d1cb0ac2bedb5591445fa8d8d132f94`）、`oc-postinstall-diag.sh`（旧版 12,754 B，`726472d0ffcf016444be095dd0c913d20aa2da95d0c2a0e0a12555a22d3f6c65`）、`EFI-NullMoth-SHA256.txt`、`软件-SHA256SUMS.txt` 与 `说明.md`（只撤 PL1 / 整轮回退步骤与校验） |
| **回退备份（2026-12-25 温控第 2 版前）** | `回退备份-20261225-温控-PL2\`（第 1 版状态：静态 25 W PL1、无 PL2）：`EFI-config.plist`（`07b2a2698cda4f614f218128c2a1eaf2a1fe522ddc0c056576d605976644c3e8`）、`EFI-NullMoth-config.plist`（`d89c5044d8ff04e8a5342f577c30b0ca5f8616ccb5ba83c1a94e581d94ba1ab1`）、`oc-postinstall-diag.sh`（旧版 15,176 B，`16d517301b0a5baac0dbd9be83ddff7a0c7584acfa2ab22a88cdc50120c20070`）、`ACPI-old/`（6 个旧 PL1 AML）、`EFI-NullMoth-SHA256.txt`、`软件-SHA256SUMS.txt`、`温控-old/`（旧 README/源码/harness）、`说明.md` 与 `SHA256SUMS.txt`（回到第 1 版 / 整轮回退步骤） |
| **回退备份（2026-12-25 未适配尝试前）** | `回退备份-20261225-未适配尝试\`（加 IntelSSTDMIC 之前）：`EFI-config.plist`（`67a4f2506720bcf9638677d19f2c3dd3891bce129c5c273ce9cf84347e1b2bfc`，39,137 B）、`oc-postinstall-diag.sh`（旧版 16,378 B，`e8c90e650547b04147fa3d7be64ebd2ae77ed227b576ab0247b5a5f3a23e6ee1`）、`软件-SHA256SUMS.txt`、`make-macos-usb.ps1`（旧版 12,508 B，`9d9368dd1863b9840031347126ff97196d769843db6655efc008293064d68ea0`，内嵌的旧期望哈希 `cce64245…` 会被修正为当前 config 哈希）、`说明.md` 与 `SHA256SUMS.txt`（只撤内麦 / 整轮回退步骤） |
| config.plist 生成 | OpenCore 1.0.8 `Docs/Sample.plist` 为底本，按本机硬件定制（详见 `make_config.py` 生成逻辑：ACPI/驱动/Kext 条目/DeviceProperties/NVRAM/PlatformInfo/UEFI 全部写入） |

**校验记录**：`ocvalidate.exe EFI\OC\config.plist` 与 `EFI-NullMoth\OC\config.plist` → 均 `No issues found.`；`config.plist` 与磁盘逐项核对 → 0 错误 0 警告（98 个文件，48,806,113 字节）；`config.plist` SHA-256 `036752238a72fb3934bd37e1d89996dc3ce8627c10de295baed8c6798ac6d562`（2026-12-25 晚加入 IntelSSTDMIC 后；当日温控第 2 版为 `67a4f2506720bcf9638677d19f2c3dd3891bce129c5c273ce9cf84347e1b2bfc`，已备份在 `回退备份-20261225-未适配尝试\EFI-config.plist`；第 1 版为 `07b2a2698cda4f614f218128c2a1eaf2a1fe522ddc0c056576d605976644c3e8`，已备份在 `回退备份-20261225-温控-PL2\EFI-config.plist`；无温控表版为 `cce642459faa8f47c948cc9bd78fa7834e81fc16bd59274134ac33196c0396b1`，在 `回退备份-20261225-温控\EFI-config.plist`）。

> 提示：以上 kext 多数来自第三方仓库镜像，建议自行对照各项目官方 release 核查版本与完整性后再长期使用；OpenCore 本体与 ocvalidate 来自 acidanthera 官方发布。
