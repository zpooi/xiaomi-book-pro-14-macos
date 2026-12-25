# 温控（2026-12-25）——SSDT-PL1 功耗墙、可选手段与缺失的 OEM SSDT

本目录是 2026-12-25 温控改动的**源码、原理与资料**。实际生效的文件已经在两套 EFI 里：

- `EFI\OC\ACPI\SSDT-PL1.aml`（25 W，启用）+ `SSDT-PL1-15W/20W/25W/30W/35W.aml`（备选，config 不引用）；`EFI-NullMoth\OC\ACPI\` 完全相同
- 两套 `OC\config.plist` 的 `ACPI→Add` 各新增 1 条 `SSDT-PL1.aml`（Enabled=True，位于 `SSDT-MCHC.aml` 与 `SSDT-PLUG.aml` 之间）
- `软件\macOS\tools\oc-postinstall-diag.sh` 新增温控段与 `ZTHM` 检查
- 改动前的回退文件在 `..\回退备份-20261225-温控\`；面向使用者的说明见 `..\EFI-使用说明.md` §5.11

```
温控/
├─ README.md                 本文件
├─ SSDT-PL1-源码/            .dsl 源码、生成器 make_pl1.py、编译说明
└─ ACPI-全表/                放“从 Linux 导出的全部 OEM ACPI 表”（见第 5 节；目前为空）
```

---

## 1. SSDT-PL1 一览

| EFI 里的文件（两套 EFI 相同） | 目标 PL1 | 写入的原始值（1/8 W 单位） | 大小 | SHA-256 |
|---|---|---|---|---|
| `SSDT-PL1.aml`（= `SSDT-PL1-25W.aml`，**启用**） | 25 W | `0xC8` = 200 | 263 B | `abb41eac00e389cf2f6ff701fac15b9dd5d2b99bedc876f7c714f337a849af4c` |
| `SSDT-PL1-15W.aml` | 15 W | `0x78` = 120 | 263 B | `2c3c1378e98ee876f6726c4397295523072ad6ce04c9eebfa9fd998bcc0e8c6b` |
| `SSDT-PL1-20W.aml` | 20 W | `0xA0` = 160 | 263 B | `8244b7bb1bee1050c4f013aef7c803b35f65c46ca49aa315a391f4a949f22c10` |
| `SSDT-PL1-25W.aml` | 25 W | `0xC8` = 200 | 263 B | `abb41eac00e389cf2f6ff701fac15b9dd5d2b99bedc876f7c714f337a849af4c` |
| `SSDT-PL1-30W.aml` | 30 W | `0xF0` = 240 | 263 B | `b3532df3e9624bec0260699375afbf0e7f84749fd4865102dcc59de019577af9` |
| `SSDT-PL1-35W.aml` | 35 W | `0x118` = 280 | 265 B | `12d07db674d5a4dbef311c96dec3e552870f219e949b01feb5378b63e33760c9` |

ACPI 表头：签名 `SSDT`、Revision 2、OEM ID `ZPSS`、OEM Table ID `ThermL1`、OEM Revision `0x00001000`，ACPICA `iasl` 20260408 编译（0 错误 0 警告）。用本机 DSDT/SSDT-08 作为外部表再编译一次也 0 错误（外部对象 `\PPL1`、`\PL1E`、`\CLP1`、`\_SB.PC00.MHEN`、`\_SB.PC00.MHBR` 全部解析成功）。

### 行为

表向 `\_SB` 作用域添加设备 `ZTHM`（`_HID` = `ZPSS0001`；`_STA` 在 `_OSI("Darwin")` 为真时返回 `0x0F`，否则 `0`）。`ZTHM._INI` 的逻辑：

1. `_OSI("Darwin")` 为真（仅 macOS；OC 的 `_OSI→XOSI` 改名补丁只作用于固件 OEM 表，不会改到 `ACPI→Add` 注入的表，所以这里是原生 `_OSI("Darwin")`，与 `SSDT-PLUG`/`SSDT-RTCAWAC` 用法一致）；
2. `\_SB.PC00.MHEN == 1` 且 `\_SB.PC00.MHBR != 0`（MCHBAR 已启用，`GMHB()`/`CPWR` 路径有效）；
3. 读取 `\PPL1`（OEM DSDT 的 15 位字段）到 `Local0`；仅当 `0xC8 ≤ Local0 ≤ 0x0BB8` 时写 `\PPL1 = 0xC8`、`\PL1E = 1`（bit15 enable）、`\CLP1 = 1`（bit16 clamp）。

特性与边界：

- **只降不抬**：当前值低于目标（如 0x60 = 12 W）、为 0、0x7FFF、或 > 0xBB8（375 W @ 1/8 W，视为不可信/被锁）时什么都不写；
- **只碰 PL1 那三个字段与主机桥 MHEN/MHBR**：不写 PL2（MCHBAR+0x59A4）、不写 MSR 0x610、不碰 EC/风扇/SMM/电压/降频开关；
- **非 Darwin 无动作**：Windows / Linux / UEFI Shell 直接引导时表只是加载，`_STA=0`、`_INI` 不改任何寄存器；
- **一次性**：只在启动初始化时执行一次；S3/S4 唤醒不会重跑 `_INI`。之后若 macOS 自己的 XCPM 往 MSR 0x610 写 PL1（常见值按 `MacBookPro16,2` 档案），MCHBAR 的 PL1 与 MSR 0x610 的 PL1 **同时生效、取较低者**（XE-PM 源码注释与 Linux RAPL 均如此描述），但 MCHBAR 里的值本身不会被重新写入；
- **失败安全**：若表未加载、`MHEN=0`、字段读取结果异常，最多是“没有功耗墙”，不会写坏别的寄存器（所有写都有范围守卫）；`ZTHM` 是自编表独有的名字，已检查 DSDT/SSDT-08 中无同名对象；
- **可能被固件/DTT 覆盖**：部分厂商微码会按温度动态改写 MMIO PL1/PL2（setPL 项目文档的经验之谈）；若本机如此，写入值可能在运行中被重写。真机 A/B 可判断；若是，可改用 §4.1 的 MSR 路线（MSR 0x610，硬件按 `min(MSR, MMIO)` 取较低者）或两者配合。

### 寄存器依据（为什么是 MCHBAR+0x59A0、1/8 W 单位）

| 证据 | 内容 |
|---|---|
| OEM DSDT（XMCC XMCC2129）`DSDT.dsl:21409–21418` | `OperationRegion (CPWR, SystemMemory, (\_SB.PC00.GMHB () + 0x5000), 0x1000)`；`Field (CPWR, ByteAcc, NoLock, Preserve) { Offset (0x938), PWRU, 4, Offset (0x9A0), PPL1, 15, PL1E, 1, CLP1, 1 }`。字段在根作用域，全名是 `\PPL1`、`\PL1E`、`\CLP1`、`\PWRU`（**不是** `\CPWR.PPL1`） |
| OEM DSDT `DSDT.dsl:4030–4038`（`GMHB`）与 `3885`（`HBUS` 字段） | `GMHB()` 返回 `MHBR << 0x0F`；`MHEN`（bit0）/`MHBR`（17 位，bits 15–31）是 `\_SB.PC00` 的 PCI_Config `OperationRegion (HBUS, PCI_Config, 0, 0x100)` 在配置偏移 `0x48` 的字段（主机桥 00:00.0）。所以 `CPWR` 基址 = `MCHBAR`，`\PPL1` 位于 `MCHBAR + 0x5000 + 0x9A0 = MCHBAR + 0x59A0` |
| 位布局 = MSR 0x610 bits 16:0 | Linux `drivers/powercap/intel_rapl_msr.c`：`POWER_LIMIT1_MASK GENMASK(14,0)`（0..14 位 = 限额）、`POWER_LIMIT1_ENABLE BIT(15)`、`POWER_LIMIT1_CLAMP BIT(16)`；单位 = `1/2^n W`，`n` 取自 MSR `0x606` bits 3:0（Tiger Lake 典型 `n=3` → **1/8 W**，因此 25 W = 200 = `0xC8`）。MMIO 侧的单位寄存器在 MCHBAR+0x5938[3:0]（布局同 MSR 0x606；同代 Tiger Lake-U 开源项目记录读数为 3 → 1/8 W，见 §6） |
| 同代实机代码（macOS Tahoe） | `JulioNectar/Hackintosh-XPS13Plus-IrisXe-Tahoe` 的 `src/NootedGreen/kern_xepm.cpp`（XE-PM，XPS 13 Plus / i7-1360P）：从 00:00.0 配置 0x48/0x4C 取 MCHBAR，映射 `mch+0x5000`，在 `base+0x9A0`（lo）/`0x9A4`（hi）写入 `want = 瓦数 << (MSR 0x606 & 0xF)` 并置 `0x8000`（enable），检查 hi 的 bit31 lock。注释称这些机器上 MSR 0x610 的 PL1 更高，“两者取较低者生效”。该功能未并入 WhateverXe 上游（issue #227 被关闭为 not_planned） |
| OEM `SPL1()/GUAM()`（`DSDT.dsl:21424–21527`） | OEM 的 Windows 路径：`PEPD._DSM` Arg2=5/6 → `GUAM(1/0)` → `SPL1()` 用 GNVS `PLVL`（16 位）乘 `PPUU = 4×(PWRU−1)` 再 `/1000` 写入 `\PPL1` 并置 `PL1E=1, CLP1=1`。`PLVL/PLCS/PSCP` 在已拿到的表里**没有任何写入者**（写者应在缺失的 SSDT 或 Windows DTT 组件里），所以 OEM 路径在 macOS 上不会自己生效。SSDT-PL1 不依赖这条链（否则 `PWRU` 每调用一次自减、`PLVL` 未初始化都会出问题），直接用固定瓦数 |

> 单位说明：`n=3` 时 1/8 W 对 `25 W → 0xC8`；若某台机器 `n` 不同，`0xC8` 会被解释成别的瓦数。但守卫条件保证只会更保守：`0xC8` 在 n=2（1/4 W）时是 50 W、n=1 是 100 W，不会写出危险的低值；n=4（1/16 W）时是 12.5 W（仍 > 12 W 的常见最低档）。建议真机验证时用 `pmset`/功耗/温度对比确认。

### 离线验证（ACPICA `acpiexec` 20260408，用户态 AML 解释器）

用本机 `DSDT.aml` + 交付的 `SSDT-PL1.aml`（25 W，未改动的原文件）+ 一个测试用 harness 表（`SSDT-PL1-源码/test/harness.dsl`：写入 `\PPL1`、`\_SB.PC00.MHEN`、`\_SB.PC00.MHBR` 初值并清 `PL1E/CLP1`，调用 `\_SB.ZTHM._INI()` 后读回三元组 `{PPL1, PL1E, CLP1}`），在解释器里用 `Osi Install Darwin` 把 Darwin 加入 `_OSI` 支持列表后逐项执行，结果与设计完全一致：

| 初值 `\PPL1` | MHEN | MHBR | Darwin | 结果 `{PPL1, PL1E, CLP1}` | 说明 |
|---|---|---|---|---|---|
| `0x118`（35 W） | 1 | 0x1FDB | 是 | `{0xC8, 1, 1}` | 降低并置 enable+clamp |
| `0xC8`（25 W） | 1 | 0x1FDB | 是 | `{0xC8, 1, 1}` | 等于目标：仍补写 enable+clamp |
| `0x60`（12 W） | 1 | 0x1FDB | 是 | `{0x60, 0, 0}` | 只降不抬：不动 |
| `0x7FFF`（锁/无效） | 1 | 0x1FDB | 是 | `{0x7FFF, 0, 0}` | 不动 |
| `0` | 1 | 0x1FDB | 是 | `{0, 0, 0}` | 不动 |
| `0xBB8`（375 W 边界） | 1 | 0x1FDB | 是 | `{0xC8, 1, 1}` | 边界内：降低 |
| `0xBB9` | 1 | 0x1FDB | 是 | `{0xBB9, 0, 0}` | 超界：不动 |
| `0x118` | 0 | 0x1FDB | 是 | `{0x118, 0, 0}` | MCHBAR 未启用：不动 |
| `0x118` | 1 | 0 | 是 | `{0x118, 0, 0}` | MHBR=0：不动 |
| `0x118` | 1 | 0x1FDB | 否 | `{0x118, 0, 0}` | 非 Darwin（Windows/Linux）：不动 |

`_STA` 在安装 Darwin 时返回 `0x0F`、未安装时返回 `0`。

（该测试只验证 AML 逻辑与守卫；真机上 `MHEN`/`MHBR` 的实际值以及 macOS 是否执行设备级 `_INI` 仍需上机确认——见 §3。）

---

## 2. 切换功耗墙（不用改 config）

两套 EFI 都放了 5 个具名变体。当前 `config.plist` 引用的是 `SSDT-PL1.aml`，所以切换 = 把想要的变体复制覆盖成 `SSDT-PL1.aml`（保留原文件即可随时换回）：

- macOS（EFI 分区已挂载为 `/Volumes/EFI`，例如用 MountEFI 或 `sudo diskutil mount disk0s1`）：
  ```bash
  sudo cp /Volumes/EFI/OC/ACPI/SSDT-PL1-20W.aml /Volumes/EFI/OC/ACPI/SSDT-PL1.aml
  # 换回 25 W：
  sudo cp /Volumes/EFI/OC/ACPI/SSDT-PL1-25W.aml /Volumes/EFI/OC/ACPI/SSDT-PL1.aml
  ```
- Windows（管理员 cmd）：
  ```bat
  mountvol S: /S
  copy /Y S:\OC\ACPI\SSDT-PL1-20W.aml S:\OC\ACPI\SSDT-PL1.aml
  mountvol S: /D
  ```
  或 DiskGenius 图形界面替换 `EFI\OC\ACPI\SSDT-PL1.aml`。
- 改完重启即可；不需要重跑 `ocvalidate`（config 没变）。

选瓦数的建议：25 W 是默认（比 i7-11390H 的 35 W 基础 TDP 低约 29%）；觉得性能不够换 30/35 W；觉得仍热或风扇吵换 20/15 W。可配合 §4 的 `lowpowermode` 做 A/B：同一负载（如 4 线程编译或 Geekbench、`yes > /dev/null` ×4）下看频率/温度/得分/续航变化。

## 3. 真机验证命令（macOS，只读）

```bash
# 1) 表与设备是否加载
ioreg -p IOACPIPlane -r -n ZTHM -lw0          # 期望有 ZTHM、_HID=ZPSS0001、_STA=0x0F
kmutil showloaded | grep -iE 'SMCProcessor|SMCSuperIO|X86PlatformPlugin'
log show --last boot --style compact --predicate 'process == "kernel"' | grep -iE 'ThermL1|ZPSS0001|ZTHM|PPL1|ACPI Error' | tail -30

# 2) 温控/频率状态
pmset -g therm
pmset -g thermlog | head -20
sysctl -a | grep -iE 'xcpm|hwp|thermal'

# 3) 温度/功耗（只读；需要 sudo）
sudo powermetrics --samplers smc,cpu_power -n 1 -i 1000

# 4) 对比 A/B：切换 15/20/25/30/35 W 后重启，重复同一负载
```

判定要点：

- `ZTHM` 出现且 `_STA=0x0F`；内核日志无 `ACPI Error` 提到 `ThermL1/ZPSS0001/ZTHM/PPL1`（若表未加载或命名冲突会在这里报错）。
- 满载下 `pmset -g thermlog` 的 `CPU_Speed_Limit` / `CPU_Power_Limit` / `Thermal_Level` 会变化（macOS 的 thermal pressure 只反映自身传感器，且未适配 Tiger Lake 时可能一直不报，不能单独作为失败依据）。
- `SMCProcessor` 是否给出 `TC0P/TC0C/PCPT/PCPR/PC0R`（Tiger Lake 上未验证）；`SMCSuperIO` 被禁用是刻意的（无 SuperIO、无风扇键）。
- 功耗墙生效的间接证据：同负载同时间下，切换 15 W vs 35 W 的分数/频率/温度差明显；`powermetrics` 的 `CPU Power` 下降。

## 4. 其他可选（不进 EFI）

| 手段 | 命令/参数 | 说明 |
|---|---|---|
| macOS 自带低功耗模式 | `sudo pmset -a lowpowermode 1`；恢复 `sudo pmset -a lowpowermode 0` | macOS 12+ 的 Low Power Mode 会降低 CPU 功耗上限/调度。社区实测（i7-1250U）：全核封装功耗 19.93→10.27 W、空闲 10.15→7.63 W（AC），XCPM 比率 24→2.4 GHz 上限；**Tiger Lake 上未验证**。与 PL1 墙叠加生效（谁更低谁起作用）；不需要改 EFI |
| 路线一屏蔽 MX450 | 已默认（`disable-gpu=01000000`） | 减少独显耗电/发热（只是不绑定驱动，不是 ACPI 断电） |
| NullMoth 路线 GPU 侧 | 环境变量 `NVRM_610_BOOST=0`（文档写“never boosts”）、`NVRM_610_MAXPOWER_MW`、`NVRM_610_RATEDTDP`（默认关、MX450 未测） | 只在 EFI-NullMoth 驱动 MX450 时有意义；`nvmtl-smi` 是只读遥测；`nvrtd3` 在无 mux 机器上据报无效。开着 MX450 本身更热，长时间满载请改用路线一 |
| 只读温度 | `SMCProcessor` 的 SMC 键（Stats / HWMonitorSMC2 / iStat Menus 等第三方 app 可读） | 本套件不包含这些 app；温度读数是只读的，不构成控制 |

不建议/未采用：`-wex-pm`/XE-PM（WhateverXe 0.9.0 无此功能，作者拒绝并入）；`CPUFriend`（无 Tiger Lake 档案）；`-wex-tgl-hold-render-wake`/`-wex-noaccel`/`-wex-tgl-off`/`-wex-tgl-prog-off`（性能/渲染相关且可能伤功能）；`IntelSpeedShiftEPP`（`xnpty/IntelSpeedShiftEPP` v2.0.0，通用 HWP EPP/EPB kext，仅验证过 i5-12450HX，7 星无 license，默认 AC EPP=0 反而偏性能，不写 PL1，暂不引入 EFI）；`IntelHybridCores`（需要混合 P/E 核，不适用）；hybrid ADL/RPL 的 WhateverXe-PM 移植补丁（与本机 0x9A49 无关，失败案例多）。

### 4.1 进阶可选：运行时 MSR 调 PL1/PL2（VoltageShiftSecure 1.27；未验证，不随套件提供）

`SSDT-PL1.aml` 是启动时一次性写 MMIO（`MCHBAR+0x59A0`），不需要 kext。若想**在 macOS 里运行时调 PL1/PL2**（例如先看重载下的实际 package power 再逐档降、或同时压 PL2），社区现成路线是 **VoltageShiftSecure 1.27**（`xCuri0/VoltageShiftSecure`，`VoltageShift1.27.zip`，预编译 kext + CLI，无需 Xcode）：

- 原理：kext 暴露 UserClient，CLI `voltageshift power <PL1> <PL2>` 写 **MSR 0x610**（单位 1/8 W，全核）；硬件按 `min(MSR 0x610, MCHBAR 0x59A0)` 取较低者，所以它与 `SSDT-PL1` 不冲突——想让 20 W 生效，把 MSR PL1 设到 25 W 以下（或改用 `SSDT-PL1-20W.aml` 后重启、MSR 保持更高即可）。上游 VoltageShift 1.25 不写 MMIO（issue #78），TGL-U 开源项目（`Chinglishwgy/matebook-pwm-builder`，i7-1165G7）报告过 MMIO 10 W 截住 MSR 提高的案例，所以 MMIO 侧仍需 `SSDT-PL1` 或厂商默认值配合。
- 同代证据：上述 MateBook（i7-1165G7、TGL-U、SMBIOS 同为 `MacBookPro16,2`）在 Sequoia 15.8.1 与 Tahoe 26.7.2 上加载 VoltageShiftSecure 1.27 并改 PL1 成功；**i7-11390H（TGL-H）无任何报告**，且本机走 AMFIAnchor（csr 0x803）而非 AMFIPass，是否加载成功需自行实测。
- 风险（中）：kext 给 root 的 UserClient 可访问任意 MSR，**只允许用 `info` / `read 0x610` / `power`**；严禁 `read`/`write` 其它 MSR（同代 TGL-U 已有一例 RDMSR 0x776 直接 kernel panic），不要用 `turbo 0`（源码只写单个逻辑核，不能全局关 Turbo），不要用 `offset` 降压（OC_Locked/死机风险），不要与其它 MSR/MMIO 驱动同载。写 0x610 前先 `sudo voltageshift read 0x610` 看 **bit63 lock**：为 1 说明锁了，`power` 可能被忽略或触发 #GP，应放弃并改用 MMIO 路线（`SSDT-PL1`）。冷启动会复位 MSR；删除 EFI 条目/kext 重启即可回退（保留 U 盘可启动 EFI）。
- 上手步骤（自行决定是否尝试）：
  1. 从 `https://github.com/xCuri0/VoltageShiftSecure/releases` 下载 `VoltageShift1.27.zip`（1,046,535 B，SHA-256 `b4ec424151711bd197cd9600dd1016f204fddccc5d5498dcee5d82189829d9f5`——2026-12-25 实际下载后复核；该 2023 年 release 的 GitHub API 没有 digest，请以你下载后 `certutil`/`shasum -a 256` 的结果与此对照），解压出 `VoltageShift.kext` 与 `voltageshift` CLI。
  2. `VoltageShift.kext` 放入 `EFI/OC/Kexts/`，`Kernel→Add` 末尾加一条（`BundlePath=VoltageShift.kext`、`ExecutablePath=Contents/MacOS/VoltageShift`、`PlistPath=Contents/Info.plist`、`Arch=Any`、`Enabled=true`），`ocvalidate` 后重启；`kmutil showloaded | grep -i voltageshift` 应见 `com.sicreative.VoltageShift`。不要放 `/Library/Extensions`。
  3. `sudo voltageshift info`（看原厂 PL1/PL2、0x610 lock、Turbo_Disabled、Voltage）；`sudo voltageshift read 0x610` 确认 lock=0；先试保守档 `sudo voltageshift power 25 35` 并回读 `info` 确认已变，再逐档（20 28 / 15 20）；每档做 60 s 全核负载 + `sudo powermetrics --samplers smc,cpu_power -n 12 -i 2000`（或 `sudo voltageshift mon`）看 package power/温度/频率。若回读不变或 package power 不降，说明被固件/MMIO 截住，停止。
  4. 持久化：建议自建最小 LaunchDaemon 只调用 `power`（`/Library/LaunchDaemons/com.local.vsplim.plist`），不要用 `voltageshift buildlaunchd`（其 `offsetdaemons` 在 i==9 时误触 OC mailbox domain 9 的 fall-through）。若已用 `SSDT-PL1` 且能接受重启生效，可不装 kext、不折腾运行时调节。
- 相关但**不推荐**：**Turbo Boost Switcher**（free 2.12.0/2.13.0，`rugarciap.com`）的 kext 用 `mp_rendezvous_no_intrs` 全核写 MSR 0x1A0 bit38 来全局关睿频（真实 MacBookPro16,2 上有效，TGL 未验证；免费版 App 需“允许”kext，温度/风扇读数可能 N/A）；`CPUTune`/`HWPEnabler`（旧、单核写）；EPP 类（IntelSpeedShiftEPP 默认 AC EPP=0 不利散热；CPUFriend 无 TGL 数据、需随系统更新重生成，且 EPP 只影响空闲/轻载偏好，不是满载功耗上限）。整体判断：**降低 PL1/PL2 是唯一能封住持续负载 package power 的现实杠杆**，`SSDT-PL1`（MMIO，本套件默认）与 VoltageShift（MSR，可选）二选一或配合即可。

## 5. 风扇与缺失的 12 张 OEM SSDT（下一步最重要的事）

**现状（2026-12-25 复核）**：

- 已拿到的表里**没有** ACPI 风扇设备、没有 `_FIF/_FSL/_FST`、没有转速/风扇寄存器；Windows 的 `Win32_Fan` 为 0 实例，Linux-hardware 探针（`f5385d6b10`，同型号 TIMI A34R）也只有 coretemp/acpitz/iwlwifi/nvme，没有风扇 RPM。风扇预期由 EC 固件自主控制。
- 但是：**本机固件实际有 13 个 SSDT 入口，而此前 dump 到的 14 个 SSDT 文件全是同一张 14,746 字节表的副本**（`XMCC/XMCC2129`，即 SSDT-08）。Windows `GetSystemFirmwareTable('ACPI','SSDT')` 只能取到第一张 SSDT，其余 12 张没拿到。Linux-hardware 上同型号实测 dmesg 显示真实机器有 **12 张不同的 XMCC SSDT**（长度 0x399A/0x255C/0x3C73/0x1A3F/0x3300/0xB448/0x077B/0x0B70/0x012A/0x07BC/0x0D03/0x00F8）外加 8 张 PmRef CPU 表（Cpu0Ist/Cpu0Psd/Cpu0Cst/Cpu0Hwp/ApIst/ApHwp/ApPsd/ApCst）。
- DSDT/SSDT-08 里引用了但**不在已拿到表内**的对象：`\_SB.PC00.LPCB.H_EC`（`CFAN`、`LSTE`、`RPWR`、`VPWR`、`ONTM`）、`\_SB.PC00.WMID`（推测是 `_UID "XAPe"` 的 PNP0C14 WMI 设备，第 4 个 PNP0C14）、`\_SB.IETM`（Intel DTT 类热管理设备）、`\_SB.PC00.NTGP`、`SEN1..SEN5`、`\_SB.PC00.TCPU` 通知目标、`PR00._PSS/_PPC/TPSS/LPSS`、`PF00..PF15`、`DTSE/DTSF/TRPD/TRPF/DTSI/DSAE` 等。也就是说：**风扇控制接口、Intel DTT（可能自带 PL1/PL2 策略）、CPU 的 _PSS/_PPC 都可能在缺失的表里**，拿到之前不能下“无法控制风扇”的最终结论。
- 已确认不可用/不安全的现成路径：`AMW0` 的 GUID 是通用 Acer AMW0 块（`acer-wmi` 拒绝非 Acer 机器，SMM 命令空间私有且无公开文档）；FN+K 性能模式由 EC 自己管（AML 只读 `TUBO`/0x6A 并上报，小米官方说每次开机回到均衡）；NBFC 的 `RedmiBook 14 (TM1814)`/`Xiaomi Mi Book (TM1613/TM1703)` 寄存器（149/148/147）是旧机型、不适用于 TM2129；直接写 EC（TUBO/0x6A、WHKE/0x58、0x93–0x95、0xE4）或调用 AMW0 SMI / `_SCP` 的 `SCPM`（EC RAM 0x90 bit0）都未经本机验证，写错可能停扇/EC 异常，**本轮没有做任何 EC/SMM 写入**。

### 5.1 macOS 侧已核对的事实（26.7.5 Recovery 的 AppleACPIPlatform / AppleACPIEC 反汇编 + ACPICA 源码，2026-12-25）

- **启动时序**：`AppleACPIPlatformExpert::start` 依次 `scanNameSpace1` → `AcpiEnableSubsystem` → `AcpiInitializeObjects(0xFFFFFFFE)`（跳过设备初始化）→（可选 `startECDTDriver`）→ `AcpiInitializeObjects(0)` → `scanNameSpace2`（发布 PNP0C09 nub，之后 AppleACPIEC 才 probe/start）。`AcpiNsInitializeDevices` 的顺序是 root `_INI` → `\_SB._INI` → `AcpiEvInitializeOpRegions`（只装默认空间 SystemMemory / SystemIO / PCI_Config / DataTable，**没有 EmbeddedControl**）→ 遍历设备 `_STA/_INI`。
  - 对 `SSDT-PL1` 的意义：`ZTHM._INI` 只访问 SystemMemory（MCHBAR 的 `CPWR` 字段），此时 handler 已就绪、且不依赖 EC，时序上成立；设备级 `_INI` 确实会被执行。
  - 反过来，任何在 `_INI` 里读/写 EC OpRegion 的 SSDT 都会得到 `AE_NOT_EXIST`（`No handler for Region ... [EmbeddedControl]`）。
- **EC handler 何时安装**：`AppleACPIEC::start` 调 `AcpiInstallAddressSpaceHandler(handle, 3, ecSpaceHandler, ...)`；ACPICA 以 `Run_Reg=TRUE` 安装，于是 SSDT-08 的 `EC0._REG(3,1)` 在此时执行（置 `_ECOK=1`、`TRPS(0x82,0x05)` 等，其中 TRPS 写 CNVS 并写 SSMP/0xB2 触发 SMI）。`ecSpaceHandler` 只接受 addr<0x100、8-bit 的访问；其拒绝位（`[this+0x170]` bit0）仅在 EC 状态等待超时计数 ≥0xB 时被置 1，正常 EC 下 ASL 访问放行。
- **macOS 不消费 ACPI 热区**：全量扫描 26.7.5 Recovery 的 `BootKernelExtensions.kc`：`_SCP` 只出现在 2 处字符串/ACPICA 预定义名表；`AppleACPIPlatformExpert::configureThermalZone` 只 attach + registerService，`foundACPIThermalZone` 只把 nub 标成 `"thermal-zone"`，不求值任何方法；没有 AppleACPIThermal kext。所以 `TZ00/TZ01` 的 `_TMP/_CRT/_SCP` 在 macOS 上是死代码；OEM `PEPD._DSM`（Arg2=5/6 → `GUAM`/`SPL1`）也因 macOS 没有 PEP 驱动而不运行（与 §1 的结论一致）。
- **`_SCP` 的语义**：ACPI 6.4 §11.4.13 定义 Mode 0 = Active cooling、1 = Passive cooling policy——不是“满转风扇”。SSDT-08 的 `TZ01._SCP` 在 `_ECOK=0` 时会改走 `MBEC(0x90,0xFE,Arg0)`（SMI 写 EC 0x90），效果未知。
- **纯 SSDT 写 EC 的可行路径（均未采用）**：`_INI` 直写 `SCPM`（0x90）因无 handler 失败；`_INI` 调 `_SCP(1)` 会走上面那条 SMI；理论上的纯 SSDT 启动期写 EC 路径是在 `EC0` 下新增一个带 EmbeddedControl region 的子设备，它的 `_REG(3,1)` 在 EC handler 安装后、全部 `_INI` 之后执行（`EC0` 自己的 `_REG` 已被 SSDT-08 占用，不能重复定义）——未真机验证、风险中高，**不做**。

### 5.2 风扇遥测/控制的开源生态（核对源码后的结论）

- **SMCSuperIO（VirtualSMC 1.3.9）**：对笔记本 EC 只有**只读**转速（SMC 键 `FNum/F0Ac`，PMIO 0x62/0x66 或 LGMR MMIO）；`F0Md/F0Mn/F0Mx/F0Tg` 等可写键只对 ITE SuperIO 实现，EC 路径没有；没有 XMCC/TIMI 驱动。所以 `smcFanControl` / `Macs Fan Control` 依赖的 SMC 写键在 EC generic 下不存在——**不可能控本机 EC 风扇，最多读转速**。
- **DEBUG 版 SMCSuperIO 的 `ssioec=debug`**：可只读探测任意 EC 寄存器（先 MMIO、失败回退 PMIO；`ssiowndsz=5 ssiownd=0x00` 时把 EC 前 8 KB dump 到启动日志），需自行编译 DEBUG 版，官方 release 没有；只读、无锁，作为拿到 EC 寄存器语义后的只读侦察手段（未验证 XMCC2129，未随套件）。
- **ECEnabler 1.0.6**：**不是只读工具**——>8 bit 字段的写也会拆成 8-bit 转发给原 `ecSpaceHandler`；它不提供用户态 API、也不是绕过工具（写仍受 AppleACPIEC 状态门约束）。
- **用户态写 EC**：`ioreg` 不能写 EC；AppleACPIPlatform 有一个 root 私有的 `AppleACPIPlatformUserClient`（type 0xacdb0001，`addressSpaceRead/Write`），ABI 未文档化、无现成 CLI；`AppleSMC` user client 只能读写 SMC 键。
- **可参考的开源架构**：`MechrevoEC.kext`（`Baichun-Song/mechrevo-toolbox`，Uniwill/Mechrevo）——kext 通过 ACPI 方法（`ECRR/ECRW`）读写 EC + 严格白名单 + 仅管理员 UserClient + 断开时还原 EC 自动控制；`YogaSMC` 的 `SSDT-ECRW.dsl` 用动态 EmbeddedControl region 暴露 `RE1B/RECB/WE1B/WECB`；`thinkbook-toolbox` 的 `ThinkBookVPC.kext` 是只读 EC 范例。寄存器全是各家私有，只能借架构，不能照抄。
- **EC 写错的后果（MechrevoSafety.h 记录的真实 fail-safe）**：`0x0F5F=0` → 触发 EC fail-safe watchdog，风扇永久 5000+ RPM；`0x0786=0` → 0 °C BD PROCHOT 0.8 GHz 冻结；`0x0787=0` → EC ramp 定时器停滞。**任何 EC 写入/SMI 调用之前，必须先完成「Linux 全表导出 + 只读 EC RAM dump」**。
- **只读线索（未验证）**：SSDT-08 的 EC RAM 有 `SCPM@0x90`，与 Lenovo G480 的 generic EC 先例（`fan0-addr=0x95, big=1, inverse=1, mul=0xF0, div=11`）布局相似；转速寄存器候选 0x95 / 0x98 / 0x9B / 0x9D。SSDT-08 的 `ECMB`（SystemMemory 0xFE802000，0x300 字节）里只有只读状态字段（`MS0T..MS5T` 等），没有风扇占空比字段；写 ECMB 的效果未定义。
- **无害测试（macOS 下即可做）**：按 Fn+K 看风扇/噪音是否变化。同代 TIMI RedmiBook 2022 的 EC 自己处理 Fn+K 切模式（无需 OS 写入）；若 TM2129 也一样，就可不写 EC 切 Performance/Balanced/Silent（待验证；模式主要改噪音曲线，不显著改持续功耗）。

**硬门槛**：在「全表导出 + 只读 EC RAM dump（0x00–0xFF，空闲/满载/Fn+K 前后）」两样都完成并核对寄存器语义之前，不做任何 EC 写入 / SMI 调用（理由见 5.2 的 fail-safe 例子）。

**如何拿到缺失的表（需要你配合一次，约 5 分钟）**：

1. 用任意 Linux 启动 U 盘（Ubuntu/Mint 都行，无需安装）启动到桌面；或把本机启动到 Linux 环境。
2. 插一个 FAT32/exFAT U 盘（或直接挂载要保存到的分区），在终端执行：
   ```bash
   sudo mkdir -p /mnt/usb/acpi-tables
   sudo mount /dev/sdX1 /mnt/usb          # sdX1 = 你的 U 盘/目标分区；桌面环境会自动挂载的话可省这步
   sudo cp /sys/firmware/acpi/tables/* /mnt/usb/acpi-tables/
   ls -la /mnt/usb/acpi-tables/           # 应看到 DSDT、SSDT1…SSDTn、FACP、APIC…（SSDT 会是多个不同大小）
   sync
   ```
   （`/sys/firmware/acpi/tables/` 里每个 SSDT 是独立文件 `SSDT1`、`SSDT2`…，与 Windows API 不同，能拿到全部；`acpidump -b` 也行，但需要 `acpica-tools` 包。）
3. 回到 Windows，把导出的文件复制到 `D:\Desktop\黑苹果\温控\ACPI-全表\`（保留原文件名），然后告诉我“ACPI 全表已导出”。我会在本地 `iasl -d` 反编译并检查：`H_EC`/`CFAN`/`LSTE`/`RPWR`/`VPWR`、`WMID`（XAPe）的 `_WDG`/方法、`IETM`/DTT、`SEN1–5`、`NTGP`、`PR00` 的 `_PSS/_PPC/_CPC`、`PF00–PF15` 等，再判断有没有安全的风扇/DTT 接口可接入 macOS（只读优先；写入类实验会先给出风险与回退方案，不会直接塞进 EFI）。

其它取表途径（备选）：RWEverything 的 ACPI 表窗口可逐张保存（自带内核驱动，请自行从官网获取并评估风险；本套件未运行它）；或用 OpenCore **DEBUG** 版打开 `Misc→Debug→SysReport`（当前 EFI 是 1.0.8 RELEASE，SysReport 只在 DEBUG 版可用，需临时替换 `OpenCore.efi`，较麻烦）。

只读 EC 侦察（可选，仍需 Linux）：`sudo modprobe ec_sys write_support=0` 后 `cat /sys/kernel/debug/ec/ec0/io` 可只读 256 字节 EC RAM；在空闲/满载/按 Fn+K 前后各取一次做 diff（看 0x6A 是否变、0x58 热键码、候选风扇/模式字节 0x93/0x94/0x95/0x9B/0x9D/0xE4 是否随负载变化）——**不要写**。拿到全表后再决定下一步。

## 6. 来源

- 本机 OEM DSDT（`DSDT.dsl`：21409–21418 `CPWR`、21424–21550 `SPL1/RPL1/GUAM/P_CS`、3885 `HBUS`、4030 `GMHB`、50171–50220 `PEPD._DSM`）、SSDT-08（`SSDT-08.dsl`：热区 `TZ00/TZ01`、`TMP1–5`、`_SCP`、`DTPJ/XWEV/WH15`、`AMW0`）。
- Linux `drivers/powercap/intel_rapl_msr.c`（PL1/PL2 位定义）、`drivers/powercap/intel_rapl_common.c`（MSR 0x606 单位）。
- `https://github.com/JulioNectar/Hackintosh-XPS13Plus-IrisXe-Tahoe` → `src/NootedGreen/kern_xepm.cpp`（XE-PM：MCHBAR+0x59A0 写入与锁检查）；`https://github.com/b00t0x/WhateverXe/issues/227`（未并入上游）。
- `https://github.com/b00t0x/WhateverXe`（0.9.0；issue #227 等）、NullMoth 发行包 `nullmoth-nvidia-3.4.1` 随附文档（`NVRM_610_BOOST`/`NVRM_610_MAXPOWER_MW`/`NVRM_610_RATEDTDP` 环境变量；`nvrtd3` 相关 issues #428/#672）。调研记录（`thermal-draft/result-whateverxe-pm.json` 等）保存在临时工作目录 `C:\Users\zpooi\AppData\Local\Temp\oc-work\`，不随套件分发。
- `https://github.com/acidanthera/VirtualSMC`（`Sensors/SMCProcessor` 的温度键名）。
- ACPICA `iasl`/`acpiexec` 20260408（`https://github.com/open-acpica/acpica/releases/tag/20260408`；仅本地编译/离线测试用，未放进套件）。
- 低功耗模式实测（i7-1250U）：社区帖（`lamjiidii1`，见 `EFI-使用说明.md` §5.11 来源）。
- 旧机型 EC 资料：`https://github.com/nbfc-linux/nbfc-linux`、`https://github.com/0x57C0DE/RedmiBook-Fan-Mode`、`https://github.com/linux-hardware.org/?probe=f5385d6b10`。
- 缺失 SSDT 的线索：Linux-hardware 探针 `f5385d6b10` dmesg（同型号 A34R：12 张不同 XMCC SSDT + 8 张 PmRef 表）、DSDT 的 External 声明（`H_EC.CFAN` 等）。
- MSR/MMIO 两份 PL1 的“取较低者”与 MMIO 被微码动态改写的说法：`https://github.com/horshack-dpreview/setPL`（Linux，README）；Tiger Lake-U 实证：`https://github.com/Chinglishwgy/matebook-pwm-builder`（i7-1165G7：MCHBAR+0x59A0/0x59A4、0x5938 单位=3、MMIO 10 W 截住 MSR 提高、VoltageShiftSecure 1.27 在 Sequoia 15.8.1 / Tahoe 26.7.2 加载）；`https://github.com/sicreative/VoltageShift/issues/78`（上游只写 MSR 不写 MMIO）；`https://github.com/xCuri0/VoltageShiftSecure`（1.27 预编译 kext/CLI）。
- 其它 CPU 工具评估：`https://github.com/rugarciap/Turbo-Boost-Switcher`（0x1A0 bit38、`mp_rendezvous_no_intrs` 全核写）；`https://github.com/xnpty/IntelSpeedShiftEPP`；`https://github.com/acidanthera/CPUFriend`。
- Tiger Lake 11 代节流报告：`https://github.com/b00t0x/WhateverXe/issues/375`（i7-1185G7 Tahoe 26.7.5 下 400 MHz 掉频，未修复）、`issues/179`（i5-11260H Sequoia：无 CPU 节流，属 GPU/WindowServer）。
- 监测：`https://github.com/acidanthera/VirtualSMC`（SMCProcessor 读 0x606/0x611/0x639/0x641/0x1A2/0x19C/0x1B1 的实现与键名）；`https://github.com/exelban/stats`、`https://github.com/macmade/Hot`、`https://github.com/narugit/smctemp`（只读温度菜单/CLI）。
- macOS ACPI/EC 行为核对（§5.1/5.2）：26.7.5 Recovery 的 `AppleACPIPlatform`（`AppleACPIPlatformExpert::start/configureThermalZone/readAddressSpace/writeAddressSpace`、`AppleACPIPlatformUserClient`）、`AppleACPIEC`（`start/ecSpaceHandler/timerEvent/waitForStatusChange`）、`BootKernelExtensions.kc`（`_SCP/_TMP/_CRT/_PSV` 字符串扫描）反汇编；ACPICA 源码 `namespace/nsinit.c`、`events/evregion.c`、`events/evhandler.c`、`utilities/utxfinit.c`；ACPI 6.4 §11.4.13 `_SCP`（`https://uefi.org/htmlspecs/ACPI_Spec_6_4_html/11_Thermal_Management/thermal-objects.html`）。
- 风扇/EC 生态：`https://github.com/acidanthera/VirtualSMC`（`Docs/EmbeddedControllers.md`、`Docs/SuperIOs.md`、`Sensors/SMCSuperIO/ECDevice.cpp`/`ITEDevice.cpp`）；`https://github.com/averycblack/ECEnabler`（1.0.6 `ECEnabler.cpp`）；`https://github.com/Baichun-Song/mechrevo-toolbox`（`MechrevoEC.cpp`、`MechrevoSafety.h`）；`https://github.com/zhen-zen/YogaSMC`（`SSDT-ECRW.dsl`）；`https://github.com/pandariayu/thinkbook-toolbox`（`ThinkBookVPC.cpp`）。

> 以上第三方结论来自其 README/源码/issue，未经本机验证；§5.1 的 macOS 行为来自对 26.7.5 Recovery 内核扩展二进制的只读反汇编（未在真机运行验证）；SSDT-PL1 未在真机 macOS 上跑过（本轮在 Windows 上完成编译与 ACPICA 解释器离线测试）。上机后请按 §3 反馈结果。
