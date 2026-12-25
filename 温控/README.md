# 温控（2026-12-25，第 2 版）——SSDT-PL1 / SSDT-PL2 功耗墙、可选手段与 OEM 全表结论

本目录是 2026-12-25 温控改动的**源码、原理、测试与资料**。实际生效的文件已经在两套 EFI 里
（两套内容相同）：

- `OC\ACPI\SSDT-PL1.aml`（25 W，**启用**）+ 备选 `SSDT-PL1-15W/20W/25W/30W/35W.aml`（config 不引用）；
  `OC\ACPI\SSDT-PL2.aml`（35 W，**启用**）+ 备选 `SSDT-PL2-25W/30W/35W/40W/45W/50W.aml`
- `OC\ACPI\` 共 24 个 `.aml`：11 张基础 SSDT + 13 张 PL1/PL2 文件（其中 `SSDT-PL1.aml`、`SSDT-PL2.aml` 两个被 config 引用）
- 两套 `OC\config.plist` 的 `ACPI→Add` 各 13 条：11 条基础 + `SSDT-PL1.aml` + `SSDT-PL2.aml`
  （13 条中的两条新条目位于 `SSDT-MCHC.aml` 与 `SSDT-PLUG.aml` 之间）
- `软件\macOS\tools\oc-postinstall-diag.sh` 的温控段检查 `ZTHM` 与 `ZTH2`
- 面向使用者的说明见 `..\EFI-使用说明.md` §5.11；改动回退见 §2 末尾

**第 2 版相对第 1 版（2026-12-25 上午）的变化**：

1. `SSDT-PL1` 从“静态写 `0xC8`（假定 1/8 W 单位）”升级为**动态**：先读 `\PWRU` 得到单位指数 n，
   写 `25 << n`，上界 `0x177 << n`（375 W << n）；`\PWRU` 不在 1..6 就不写。另把“当前值为 0”从
   “不写”改为“视为未配置、写入目标”（n=3 时行为与第 1 版在 25 W 及以上/12 W 以下一致，只是 0 的
   处理不同）。
2. **新增 `SSDT-PL2`**：在运行时同样按 `\PWRU` 换算，把 PL2（`MCHBAR+0x59A4` 的 dword，64 位
   RAPL 限制寄存器镜像的高 32 位）压到 35 W；整 dword 读改写，保留 bits 31:17（时间窗 + lock），
   置 enable + clamp；lock 位为 1 时不写。
3. **OEM ACPI 全表已补齐**（16 张，从 Windows 注册表直接导出，见 `ACPI-全表\`），据此确认：
   本机没有可从 macOS 安全调用的 ACPI 风扇接口（DTT 风扇设备 `TFN1` 的 `_FSL` 是空方法，PTID
   是遥测桩，EC RAM 的 ACPI 字段里没有风扇寄存器，`H_EC` 在 16 张表里未定义）。
4. 离线测试矩阵扩充到 **45 组场景**（Darwin 42 + 非 Darwin 3）+ 11 个变体冒烟 + OEM 命名空间
   检查，全部通过（`test\matrix.out`）。

```
温控/
├─ README.md                 本文件（总览、原理、切换、验证、全表结论）
├─ SSDT-PL1-源码/            PL1 的 .dsl 源码（15/20/25/30/35 W）、生成器 make_pl1.py、编译说明
├─ SSDT-PL2-源码/            PL2 的 .dsl 源码（25/30/35/40/45/50 W）、生成器 make_pl2.py、编译说明
├─ test/                     离线测试包：harness.dsl/aml、run_matrix.py、matrix.out、README.md
├─ EC-dump/                  只读 EC RAM dump 的 UEFI 小工具 ecdump.efi（不依赖 Linux；见 §5.5）
└─ ACPI-全表/                16 张 OEM ACPI 表（.aml）+ 14 份 iasl 反编译（.dsl）+ README.txt + SHA256SUMS.txt
```

---

## 1. 功耗墙一览（SSDT-PL1 与 SSDT-PL2）

### 1.1 文件与校验值（两套 EFI 的 `OC\ACPI\` 相同）

| 文件 | 目标 | n=3（1/8 W）时的原始值 | 大小 | SHA-256 |
|---|---|---|---|---|
| `SSDT-PL1.aml`（= `SSDT-PL1-25W.aml`，**启用**） | PL1 25 W | `0xC8` = 200 | 303 B | `f9fee4f4fca422846c9ec6951767262f6cba877c757c6b0725289361eaac430b` |
| `SSDT-PL1-15W.aml` | PL1 15 W | `0x78` = 120 | 303 B | `c95b44c8bced68e910542e3dce8b11cec7cbc3168a64edacd65e1008a21e7b89` |
| `SSDT-PL1-20W.aml` | PL1 20 W | `0xA0` = 160 | 303 B | `90ae19c7e98d7a32a8a34cd2956fbf8fab88a4cbd62b17026fd9d566aaf90831` |
| `SSDT-PL1-30W.aml` | PL1 30 W | `0xF0` = 240 | 303 B | `8712e0b55d415fbefb93949da74bf940a5ccb16f0a1105d50ec118a4d9d29910` |
| `SSDT-PL1-35W.aml` | PL1 35 W | `0x118` = 280 | 303 B | `d3e9d16e01e203ee75f5c999f9bca67758a1edb74a05389e64c176c780523860` |
| `SSDT-PL2.aml`（= `SSDT-PL2-35W.aml`，**启用**） | PL2 35 W | `0x118`（置 bit15/16，保留 bits 31:17） | 340 B | `623e04264611eae6a6d88677a7bec355572414b903b46e4f2a618d474a30604a` |
| `SSDT-PL2-25W.aml` | PL2 25 W | `0xC8` | 340 B | `641b070252560b3de220e764753d25a621b7a5534cd27a3402afa027af118ca9` |
| `SSDT-PL2-30W.aml` | PL2 30 W | `0xF0` | 340 B | `34a6f6521176b8fea37658bdf968cfb49d34dff52d86d752fd80810a81e8b12b` |
| `SSDT-PL2-40W.aml` | PL2 40 W | `0x140` | 340 B | `37f38a1733662589128ca30c97542b652de36aae5b7d466abfa2fb53b56aab4e` |
| `SSDT-PL2-45W.aml` | PL2 45 W | `0x168` | 340 B | `ede66541e0077cdf390490a3dfb248d87a1eb997ea4ca981ea10e8b422abf9fa` |
| `SSDT-PL2-50W.aml` | PL2 50 W | `0x190` | 340 B | `92fdfb8f91333bdb9bb96095730652bdc1db8efbef1c25a42cc8c0520ac73e0c` |

「n=3 时原始值」只是按 Tiger Lake 常见的 1/8 W 单位举例；实际写入 = `瓦数 << n`（n 为运行时读到的
`\PWRU`）。两套表的表头：`SSDT`、Revision 2、OEM ID `ZPSS`、OEM Table ID `ThermL1` / `ThermL2`、
OEM Revision `0x00001000`，ACPICA `iasl` 20260408 编译，0 错误 0 警告 0 备注 0 优化；用本机 OEM
DSDT 作为 `-e` 外部表再编译一次仍 0 错误，输出 AML 与上表逐字节一致。

源码与复现：`SSDT-PL1-源码\README.md`、`SSDT-PL2-源码\README.md`。

### 1.2 SSDT-PL1 行为（设备 `\_SB.ZTHM`，`_HID` = `ZPSS0001`）

- `_STA`：`_OSI("Darwin")` 为真返回 `0x0F`，否则 `0`。
- `_INI`（一次性，仅 Darwin）：
  1. `\_SB.PC00.MHEN == 1` 且 `\_SB.PC00.MHBR != 0`（MCHBAR 已启用，`CPWR`/`GMHB()` 路径有效）；
  2. `Local0 = \PWRU`（OEM DSDT 的 4 位字段，MCHBAR+0x5938 低 4 位）；要求 `1 ≤ Local0 ≤ 6`；
  3. `Local1 = 25 << Local0`（目标原始值）；`Local2 = 0x177 << Local0`（375 W 当量上界）；
  4. `Local3 = \PPL1`；仅当 `Local3 == 0`（未配置）或 `Local1 ≤ Local3 ≤ Local2` 时：
     `\PPL1 = Local1`、`\PL1E = 1`（bit15 enable）、`\CLP1 = 1`（bit16 clamp）。

### 1.3 SSDT-PL2 行为（设备 `\_SB.ZTH2`，`_HID` = `ZPSS0002`）

- 自带 `OperationRegion (ZPLR, SystemMemory, ((\_SB.PC00.MHBR << 0x0F) + 0x59A4), 0x04)` +
  `Field (ZPLR, DWordAcc, NoLock, Preserve) { ZPLD, 32 }`（区域基址在访问时按当前 MHBR 求值）。
- `_STA`：`_OSI("Darwin")` 为真返回 `0x0F`，否则 `0`。
- `_INI`（一次性，仅 Darwin）：
  1. `\_SB.PC00.MHEN == 1` 且 `\_SB.PC00.MHBR != 0`；
  2. `\PWRU` 在 1..6；
  3. `Local3 = ZPLD`（整个 32 位 dword）；要求 lock 位 `bit31 == 0`；
  4. `Local4 = Local3 & 0x7FFF`（当前限额）；要求 `Local4 == 0` 或
     `35 << n ≤ Local4 ≤ 0x177 << n`（只降不抬）；
  5. `ZPLD = (Local3 & 0xFFFF0000) | 0x00018000 | (35 << n)`：保留 bits 31:17（时间窗 + lock），
     置 enable（bit15）+ clamp（bit16）+ 新限额。

### 1.4 寄存器依据

| 证据 | 内容 |
|---|---|
| OEM DSDT（`ACPI-全表\DSDT_XMCC_XMCC2129_00000002.dsl` 21409–21418 行） | `OperationRegion (CPWR, SystemMemory, (\_SB.PC00.GMHB () + 0x5000), 0x1000)`；`Field (CPWR, ByteAcc, NoLock, Preserve) { Offset (0x938), PWRU, 4, Offset (0x9A0), PPL1, 15, PL1E, 1, CLP1, 1 }`。字段在根作用域，全名 `\PWRU`、`\PPL1`、`\PL1E`、`\CLP1`（**不是** `\CPWR.PPL1`）。`CPWR` 基址 = `GMHB()` = `MHBR << 0x0F` = MCHBAR，所以 `\PPL1` 在 **MCHBAR+0x59A0**、`\PWRU` 在 **MCHBAR+0x5938** |
| OEM DSDT `GMHB()`（4030–4038 行）与 `HBUS`（3885 行） | `GMHB()` 返回 `MHBR << 0x0F`；`MHEN`（bit0）/`MHBR`（17 位）是 `\_SB.PC00` 的 PCI_Config `HBUS` 区域偏移 0x48 的字段（主机桥 00:00.0） |
| Linux `drivers/powercap/intel_rapl_msr.c` / `intel_rapl_common.c` | PL1：`POWER_LIMIT1_MASK GENMASK(14,0)`、`POWER_LIMIT1_ENABLE BIT(15)`、`POWER_LIMIT1_CLAMP BIT(16)`；PL2：`POWER_LIMIT2_MASK GENMASK(46,32)`、`POWER_LIMIT2_ENABLE BIT(47)`、`POWER_LIMIT2_CLAMP BIT(48)`、`TIME_WINDOW2_MASK GENMASK(55,49)`、`POWER_HIGH_LOCK BIT(63)`。64 位寄存器（MSR 0x610 或 MMIO 镜像）低 dword = PL1（bit0–16 = 限额/enable/clamp）、高 dword = PL2（bit0–14 限额、15 enable、16 clamp、23:17 时间窗、31 lock）；单位 `1/2^n W`，n 取自 MSR `0x606` bits 3:0（MMIO 侧镜像在 0x5938[3:0]）。Tiger Lake 典型 n=3 → **1/8 W**，25 W=`0xC8`、35 W=`0x118` |
| `horshack-dpreview/setPL`（Linux 工具，README） | 读写 MCHBAR+0x59A0 起 8 字节；把高 dword 的 bit31 当 lock；文档称硬件按 `min(MSR 0x610, MMIO)` 取较低者，部分厂商微码会按温度动态改写 MMIO 值 |
| XE-PM（`JulioNectar/Hackintosh-XPS13Plus-IrisXe-Tahoe`，`kern_xepm.cpp`） | 从 00:00.0 的 0x48/0x4C 取 MCHBAR，映射 `mch+0x5000`，在 `base+0x9A0`（lo）/`0x9A4`（hi）写 `want = 瓦数 << (MSR 0x606 & 0xF)` 并置 `0x8000`（enable），检查 hi 的 bit31 lock；注释称这些机器上 MSR 0x610 的 PL1 更高，“两者取较低者生效”。该功能未并入 WhateverXe 上游（issue #227 关闭为 not_planned） |
| 同代 TGL-U 实证：`Chinglishwgy/matebook-pwm-builder`（i7-1165G7） | 记录 MCHBAR+0x59A0/0x59A4 写入、0x5938 单位 = 3（1/8 W）；MMIO 10 W 曾截住 MSR 提高；在该机上用 VoltageShiftSecure 1.27 改 PL1 成功 |
| OEM 表里没有 PL2 | 16 张 OEM 表（`ACPI-全表\`）里只有 DSDT 的 `CPWR` 声明 `PPL1/PL1E/CLP1`（0x9A0）；SSD2 的 `\_SB.PC00.TCPU.CPWR` 只镜像 0x5930–0x593A（PTDP/PMIN/PMAX/TMAX/PWRU/EGYU/TIMU）与 0xF3C–0xF53（TRAT、PTD1/TRA1/PMX1/PMN1/PTD2/TRA2/PMX2/PMN2、CTCL/CLCK/MNTR，ACPI 里无人使用、无公开文档）；**0x9A4 没有任何 OEM 声明**——PL2 的位定义来自上一条的 MSR 0x610 镜像布局 |
| OEM `SPL1()/RPL1()/GUAM()`（DSDT 21424–21550 行）与 `PEPD._DSM`（50171–50220 行） | OEM 的 Windows 路径：`PEPD._DSM` Arg2=5/6 → `GUAM(1/0)` → `SPL1()`：`PPUU = (PWRU-- << 2)`；`Local0 = PLVL * PPUU; Local1 = Local0 / 0x03E8; PPL1 = Local1; PL1E = One; CLP1 = One`。`--` 在 ASL 里返回**自减后的值并写回字段**（acpiexec 实测），所以 `PPUU = (n-1)<<2`（n=2/3 时恰为 2^n）、同时把 `\PWRU` 改小 1（写回 MCHBAR+0x5938 低 4 位）。`PLVL/PLCS/PSCP` 在 16 张表里**没有任何写入者**（写者在 Windows DTT 服务里），OEM 路径在 macOS 上不会自己生效。本套件的两张表都不走这条链：PL1 只读 `\PWRU` 不写它；PL2 不依赖它 |

### 1.5 特性与边界（两张表通用）

- **只降不抬**：PL1 当前值在 `[目标, 0x177<<n]` 或为 0 时才写；PL2 同样且 lock=1 时不写。低于目标
  的现有限额（如 `0x60` = 12 W）与 `0x7FFF` 这类无效值都原样保留；
- **动态单位**：目标随 `\PWRU`（n=1..6）缩放；n 越界（0、7…15）不写；
- **不写的东西**：不写 MSR 0x610（只写 MCHBAR 镜像 0x59A0/0x59A4）、不写电压、不碰 EC/风扇/SMM/睿频
  开关、不写 PL2 表里的 lock 位；
- **非 Darwin 无动作**：Windows / Linux / UEFI Shell 直接引导时表只加载，`_STA=0`、`_INI` 不改任何
  寄存器（`_OSI("Darwin")` 在 `ACPI→Add` 注入表里是原生调用，不会被 OC 的 `_OSI→XOSI` 补丁改名）；
- **一次性**：只在启动初始化执行一次；S3/S4 唤醒不会重跑 `_INI`（本机没有 S3，休眠为实验性）；
- **与 XCPM 的关系**：若 macOS 的 XCPM 也往 MSR 0x610 写 PL1/PL2（按 `MacBookPro16,2` 档案），
  MCHBAR 侧与 MSR 侧**同时生效、各取较低者**；MCHBAR 里的值不会被重写；
- **可能被固件/微码回写**：部分厂商微码会按温度动态改写 MMIO PL1/PL2（setPL 项目文档的经验）；
  若本机如此，写入值可能在运行期被改。真机 A/B 可判断，MSR 路线（§4.1）可作为备选；
- **失败安全**：表未加载、MCHEN=0、字段读取异常时最多是“没有功耗墙”，所有写都有范围守卫；
  `ZTHM`/`ZTH2`/`ZPLR`/`ZPLD` 与 16 张 OEM 表核对无重名（`test\matrix.out` 的 OEM 命名空间检查）。

### 1.6 离线验证（ACPICA `acpiexec` 20260408，用户态 AML 解释器）

测试包在 `test\`：`harness.dsl/aml`（`TINI`/`TP2I`/`TNOW`/`TP2N`/`TSTA`）、`run_matrix.py`、`matrix.out`。
用**真实 OEM DSDT** + 交付的 `SSDT-PL1.aml`（25 W）+ `SSDT-PL2.aml`（35 W）+ `harness.aml`，在解释器里
`Osi Install Darwin` 后逐条执行、比对读回的字段值。全部结果（`test\matrix.out`）：

- **Darwin 42/42 通过**：PL1 20 组 + PL2 21 组 + `TSTA` 1 组（`{0xF, 0xF}`）；
- **非 Darwin 3/3 通过**：PL1 35 W 不动、PL2 64 W 不动、`TSTA` `{0, 0}`；
- **OEM 命名空间检查**：16 张 OEM 表 + 2 张自制表 + harness 同载，`17 ACPI AML tables successfully
  acquired and loaded`，无 `AE_ALREADY_EXISTS`/`AE_NAME_COLLISION`，无 `ZTHM/ZTH2/ThermL/ZPSS/ZPLR`
  相关解析错误；
- **变体冒烟**：11 个瓦数 AML 各 1 组全部符合预期（PL1 15/20/25/30/35 W → `0x78/0xA0/0xC8/0xF0/0x118`
  + `{1,1}`；PL2 25/30/35/40/45/50 W → `0x5D80C8/0x5D80F0/0x5D8118/0x5D8140/0x5D8168/0x5D8190`）。

代表性场景（PL1 期望 `{PPL1, PL1E, CLP1}`；PL2 期望 `{dword}`，初值的时间窗为 `0x2E` → `0x5C0000`）：

| 表 | 初值 | n | Darwin | 结果 | 说明 |
|---|---|---|---|---|---|
| PL1 | `0x118`（35 W@n3） | 3 | 是 | `{0xC8, 1, 1}` | 降低并置 enable+clamp |
| PL1 | `0xC8`（25 W） | 3 | 是 | `{0xC8, 1, 1}` | 等于目标：仍补写 enable+clamp |
| PL1 | `0x60`（12 W） | 3 | 是 | `{0x60, 0, 0}` | 只降不抬：不动 |
| PL1 | `0`（未配置） | 3 | 是 | `{0xC8, 1, 1}` | 第 2 版：0 视为未配置，写入目标 |
| PL1 | `0x7FFF` | 3 | 是 | `{0x7FFF, 0, 0}` | 无效/锁值：不动 |
| PL1 | `0xBB8` / `0xBB9` | 3 | 是 | `{0xC8,1,1}` / `{0xBB9,0,0}` | 375 W 边界内降低 / 超界不动 |
| PL1 | `0x230`（35 W@n4） / `0x1770` / `0x1771` | 4 | 是 | `{0x190,1,1}` / `{0x190,1,1}` / `{0x1771,0,0}` | n=4：目标 `0x190`、上界 `0x1770` |
| PL1 | `0x118` | 0 / 7 / 15 | 是 | `{0x118, 0, 0}` | n 越界：不动 |
| PL1 | `0x118`，MHEN=0 或 MHBR=0 | 3 | 是 | `{0x118, 0, 0}` | MCHBAR 未启用：不动 |
| PL1 | `0x118` | 3 | 否 | `{0x118, 0, 0}` | 非 Darwin：不动 |
| PL2 | `0x5C8200`（64 W） | 3 | 是 | `0x5D8118` | 降低到 35 W + enable + clamp |
| PL2 | `0x5C8118`（35 W） / `0x5D8118`（已 clamp） | 3 | 是 | `0x5D8118` | 等于/已 clamp：补 clamp 或不变 |
| PL2 | `0x5C0000`（limit 0） | 3 | 是 | `0x5D8118` | 未配置：写入目标 |
| PL2 | `0x5C8060`（12 W） / `0x5CFFFF`（0x7FFF） | 3 | 是 | 原样 | 只降不抬 |
| PL2 | `0x5C8BB8` / `0x5C8BB9` | 3 | 是 | `0x5D8118` / `0x5C8BB9` | 375 W 边界内 / 超界 |
| PL2 | `0x805C8200` / `0x805C0000`（lock=1） | 3 | 是 | 原样 | lock 置位：不写 |
| PL2 | `0xFE8200`（TW=0x7F） / `0x8200`（TW=0） | 3 | 是 | `0xFF8118` / `0x18118` | 时间窗等 bits 31:17 原样保留 |
| PL2 | `0x5C8200` | 4 | 是 | `0x5D8230` | n=4：目标 `0x230` |
| PL2 | `0x5C8200`，MHEN=0 / MHBR=0 / n=0 / n=7 | 3 | 是 | 原样 | 守卫不通过 |
| PL2 | `0x5C8200` | 3 | 否 | `0x5C8200` | 非 Darwin：不动 |

（完整 42 条见 `test\matrix.out`；逐组说明与复现命令见 `test\README.md`。该测试只验证 AML 逻辑与
守卫；真机上 `MHEN`/`MHBR`/`PWRU` 的实际值以及 macOS 是否执行设备级 `_INI` 仍需上机确认——见 §3。）

---

## 2. 切换功耗墙（不用改 config）

两套 EFI 都放了具名变体。当前 `config.plist` 引用的是 `SSDT-PL1.aml` 与 `SSDT-PL2.aml`，所以切换 =
把想要的变体复制覆盖成这两个名字（具名原文件保留，可随时换回），重启即生效：

- macOS（EFI 分区已挂载为 `/Volumes/EFI`，例如用 MountEFI 或 `sudo diskutil mount disk0s1`）：
  ```bash
  sudo cp /Volumes/EFI/OC/ACPI/SSDT-PL1-20W.aml /Volumes/EFI/OC/ACPI/SSDT-PL1.aml
  sudo cp /Volumes/EFI/OC/ACPI/SSDT-PL2-40W.aml /Volumes/EFI/OC/ACPI/SSDT-PL2.aml
  # 换回默认 25 W / 35 W：
  sudo cp /Volumes/EFI/OC/ACPI/SSDT-PL1-25W.aml /Volumes/EFI/OC/ACPI/SSDT-PL1.aml
  sudo cp /Volumes/EFI/OC/ACPI/SSDT-PL2-35W.aml /Volumes/EFI/OC/ACPI/SSDT-PL2.aml
  ```
- Windows（管理员 cmd）：
  ```bat
  mountvol S: /S
  copy /Y S:\OC\ACPI\SSDT-PL1-20W.aml S:\OC\ACPI\SSDT-PL1.aml
  copy /Y S:\OC\ACPI\SSDT-PL2-40W.aml S:\OC\ACPI\SSDT-PL2.aml
  mountvol S: /D
  ```
  或 DiskGenius 图形界面替换 `EFI\OC\ACPI\` 里的同名文件（`EFI-NullMoth` 同理）。
- 改完重启即可；不需要重跑 `ocvalidate`（config 没变）。

选瓦数：PL1 默认 25 W（比 i7-11390H 的 35 W 基础 TDP 低约 29%）；PL2 默认 35 W（与基础 TDP 持平）。
**PL2 应 ≥ PL1**，否则短时上限比长时还低，PL2 会变成更紧的那道墙。参考搭配：

| 取向 | PL1 | PL2 |
|---|---|---|
| 最凉 / 最安静 | 15 W | 25 W |
| 偏静 | 20 W | 30 W |
| **默认（当前）** | **25 W** | **35 W** |
| 偏性能 | 30 W | 40 W |
| 接近原厂基础 TDP | 35 W | 50 W |

`lowpowermode`（§4）可与任何一档叠加，谁更低谁起作用。可做 A/B：同一负载（4 线程编译 / Geekbench 多核 /
`yes > /dev/null` ×4）看频率/温度/得分/续航变化。

**回退（三级）**：

1. **只撤功耗墙**：两套 `config.plist → ACPI → Add` 里把 `Path` 为 `SSDT-PL1.aml`、`SSDT-PL2.aml`
   的条目 `Enabled` 改 `False`（或删掉整条），`ocvalidate` 后重启；`OC\ACPI\` 里的文件可留可删。
2. **回到第 1 版（只有静态 25 W 的 PL1，无 PL2）**：按 `..\回退备份-20261225-温控-PL2\说明.md`
   恢复旧 `config.plist`、旧 PL1 的 6 个 `.aml`、旧诊断脚本等。
3. **回到温控改动之前（无任何温控表）**：按 `..\回退备份-20261225-温控\说明.md` 恢复。

---

## 3. 真机验证命令（macOS，只读）

```bash
# 1) 表与设备是否加载
ioreg -p IOACPIPlane -r -n ZTHM -lw0          # 期望有 ZTHM、_HID=ZPSS0001、_STA=0x0F
ioreg -p IOACPIPlane -r -n ZTH2 -lw0          # 期望有 ZTH2、_HID=ZPSS0002、_STA=0x0F
kmutil showloaded | grep -iE 'SMCProcessor|SMCSuperIO|X86PlatformPlugin'
log show --last boot --style compact --predicate 'process == "kernel"' | grep -iE 'ThermL1|ThermL2|ZPSS0001|ZPSS0002|ZTHM|ZTH2|PPL1|PWRU|ACPI Error' | tail -30

# 2) 温控/频率状态
pmset -g therm
pmset -g thermlog | head -20
sysctl -a | grep -iE 'xcpm|hwp|thermal'

# 3) 温度/功耗（只读；需要 sudo）
sudo powermetrics --samplers smc,cpu_power -n 1 -i 1000

# 4) 或者一次跑完：bash oc-postinstall-diag.sh（软件\macOS\tools\，已加 ZTHM/ZTH2 与温控段）

# 5) A/B：切换 PL1/PL2 变体后重启，重复同一负载，对比频率/温度/得分/封装功耗
```

判定要点：

- `ZTHM` 与 `ZTH2` 都出现且 `_STA=0x0F`；内核日志没有 `ACPI Error` 提到
  `ThermL1/ThermL2/ZPSS0001/ZPSS0002/ZTHM/ZTH2/PPL1/PWRU`（表未加载或名字冲突会在这里报错）；
- 满载下 `pmset -g thermlog` 的 `CPU_Speed_Limit` / `CPU_Power_Limit` / `Thermal_Level` 会变化
  （macOS 的 thermal pressure 只反映自身传感器，未适配 Tiger Lake 时可能一直不报，不能单独作为
  失败依据）；
- `SMCProcessor` 是否给出 `TC0P/TC0C/PCPT/PCPR/PC0R`（Tiger Lake 上未验证）；`SMCSuperIO` 被禁用是
  刻意的（无 SuperIO、无风扇键）；
- 功耗墙生效的间接证据：同负载同时间下，15 W vs 35 W（PL1）或 25 W vs 50 W（PL2）档的分数/频率/
  温度差明显，`powermetrics` 的 `CPU Power` 下降；PL2 的差别主要体现在负载开始后的短窗口（几十秒内）。

---

## 4. 其他可选（不进 EFI）

| 手段 | 命令/参数 | 说明 |
|---|---|---|
| macOS 自带低功耗模式 | `sudo pmset -a lowpowermode 1`；恢复 `sudo pmset -a lowpowermode 0` | macOS 12+ 的 Low Power Mode 会降低 CPU 功耗上限/调度。社区实测（i7-1250U）：全核封装功耗 19.93→10.27 W、空闲 10.15→7.63 W（AC），XCPM 比率 24→2.4 GHz 上限；**Tiger Lake 上未验证**。与 PL1/PL2 墙叠加生效（谁更低谁起作用）；不需要改 EFI |
| 路线一屏蔽 MX450 | 已默认（`disable-gpu=01000000`） | 减少独显耗电/发热（只是不绑定驱动，不是 ACPI 断电） |
| NullMoth 路线 GPU 侧 | 环境变量 `NVRM_610_BOOST=0`（文档写“never boosts”）、`NVRM_610_MAXPOWER_MW`、`NVRM_610_RATEDTDP`（默认关、MX450 未测） | 只在 EFI-NullMoth 驱动 MX450 时有意义；`nvmtl-smi` 是只读遥测；`nvrtd3` 在无 mux 机器上据报无效。开着 MX450 本身更热，长时间满载请改用路线一 |
| 只读温度 | `SMCProcessor` 的 SMC 键（Stats / HWMonitorSMC2 / iStat Menus 等第三方 app 可读） | 本套件不包含这些 app；温度读数是只读的，不构成控制 |

不建议/未采用：`-wex-pm`/XE-PM（WhateverXe 0.9.0 无此功能，issue #227 关闭为 not_planned）；
`CPUFriend`（无 Tiger Lake 档案）；`-wex-tgl-hold-render-wake`/`-wex-noaccel`/`-wex-tgl-off`/
`-wex-tgl-prog-off`（性能/渲染相关且可能伤功能）；`IntelSpeedShiftEPP`（`xnpty/IntelSpeedShiftEPP`
v2.0.0，通用 HWP EPP/EPB kext，仅验证过 i5-12450HX，7 星无 license，默认 AC EPP=0 反而偏性能，
不写 PL1，暂不引入 EFI）；`IntelHybridCores`（需要混合 P/E 核，不适用）；hybrid ADL/RPL 的
WhateverXe-PM 移植补丁（与本机 0x9A49 无关，失败案例多）。

### 4.1 进阶可选：运行时 MSR 调 PL1/PL2（VoltageShiftSecure 1.27；未验证，不随套件提供）

现在两张表已在启动时把 MMIO 侧 PL1/PL2 都设好（`MCHBAR+0x59A0/0x59A4`），不需要 kext。若还想**在
macOS 里运行时调节**（例如先看满载 package power 再逐档降，或在 PL2 时间窗内进一步压 MSR 侧），
社区现成路线是 **VoltageShiftSecure 1.27**（`xCuri0/VoltageShiftSecure`，`VoltageShift1.27.zip`，
预编译 kext + CLI，无需 Xcode）：

- 原理：kext 暴露 UserClient，CLI `voltageshift power <PL1> <PL2>` 写 **MSR 0x610**（单位 1/8 W，
  全核）；硬件按 `min(MSR 0x610, MCHBAR 0x59A0/0x59A4)` 取较低者，所以它与 `SSDT-PL1`/`SSDT-PL2`
  不冲突——想以 MSR 侧为准，就把 MSR 的值设得比表里的目标更低；想以表为准（默认 25/35 W），
  不装这个 kext 即可。上游 VoltageShift 1.25 不写 MMIO（issue #78），TGL-U 开源项目
  （`Chinglishwgy/matebook-pwm-builder`，i7-1165G7）报告过 MMIO 10 W 截住 MSR 提高的案例，所以
  MMIO 侧仍需 `SSDT-PL1`/`SSDT-PL2` 或厂商默认值配合。
- 同代证据：上述 MateBook（i7-1165G7、TGL-U、SMBIOS 同为 `MacBookPro16,2`）在 Sequoia 15.8.1 与
  Tahoe 26.7.2 上加载 VoltageShiftSecure 1.27 并改 PL1 成功；**i7-11390H（TGL-H）无任何报告**，且
  本机走 AMFIAnchor（csr 0x803）而非 AMFIPass，是否加载成功需自行实测。
- 风险（中）：kext 给 root 的 UserClient 可访问任意 MSR，**只允许用 `info` / `read 0x610` / `power`**；
  严禁 `read`/`write` 其它 MSR（同代 TGL-U 已有一例 RDMSR 0x776 直接 kernel panic），不要用
  `turbo 0`（源码只写单个逻辑核，不能全局关 Turbo），不要用 `offset` 降压（OC_Locked/死机风险），
  不要与其它 MSR/MMIO 驱动同载。写 0x610 前先 `sudo voltageshift read 0x610` 看 **bit63 lock**：
  为 1 说明锁了，`power` 可能被忽略或触发 #GP，应放弃并改用 MMIO 路线（`SSDT-PL1`/`SSDT-PL2`）。
  冷启动会复位 MSR；删除 EFI 条目/kext 重启即可回退（保留 U 盘可启动 EFI）。
- 上手步骤（自行决定是否尝试）：
  1. 从 `https://github.com/xCuri0/VoltageShiftSecure/releases` 下载 `VoltageShift1.27.zip`
     （1,046,535 B，SHA-256 `b4ec424151711bd197cd9600dd1016f204fddccc5d5498dcee5d82189829d9f5`
     ——2026-12-25 实际下载后复核；该 2023 年 release 的 GitHub API 没有 digest，请以你下载后
     `certutil`/`shasum -a 256` 的结果与此对照），解压出 `VoltageShift.kext` 与 `voltageshift` CLI。
  2. `VoltageShift.kext` 放入 `EFI/OC/Kexts/`，`Kernel→Add` 末尾加一条（`BundlePath=VoltageShift.kext`、
     `ExecutablePath=Contents/MacOS/VoltageShift`、`PlistPath=Contents/Info.plist`、`Arch=Any`、
     `Enabled=true`），`ocvalidate` 后重启；`kmutil showloaded | grep -i voltageshift` 应见
     `com.sicreative.VoltageShift`。不要放 `/Library/Extensions`。
  3. `sudo voltageshift info`（看原厂 PL1/PL2、0x610 lock、Turbo_Disabled、Voltage）；
     `sudo voltageshift read 0x610` 确认 lock=0；先试保守档 `sudo voltageshift power 25 35` 并回读
     `info` 确认已变，再逐档（20 28 / 15 20）；每档做 60 s 全核负载 +
     `sudo powermetrics --samplers smc,cpu_power -n 12 -i 2000`（或 `sudo voltageshift mon`）看
     package power/温度/频率。若回读不变或 package power 不降，说明被固件/MMIO 截住，停止。
  4. 持久化：建议自建最小 LaunchDaemon 只调用 `power`（`/Library/LaunchDaemons/com.local.vsplim.plist`），
     不要用 `voltageshift buildlaunchd`（其 `offsetdaemons` 在 i==9 时误触 OC mailbox domain 9 的
     fall-through）。若已用 `SSDT-PL1`/`SSDT-PL2` 且能接受重启生效，可不装 kext、不折腾运行时调节。
- 相关但**不推荐**：**Turbo Boost Switcher**（free 2.12.0/2.13.0，`rugarciap.com`）的 kext 用
  `mp_rendezvous_no_intrs` 全核写 MSR 0x1A0 bit38 来全局关睿频（真实 MacBookPro16,2 上有效，TGL
  未验证；免费版 App 需“允许”kext，温度/风扇读数可能 N/A）；`CPUTune`/`HWPEnabler`（旧、单核写）；
  EPP 类（IntelSpeedShiftEPP 默认 AC EPP=0 不利散热；CPUFriend 无 TGL 数据、需随系统更新重生成，
  且 EPP 只影响空闲/轻载偏好，不是满载功耗上限）。整体判断：**降低 PL1/PL2 是唯一能封住持续负载
  package power 的现实杠杆**，`SSDT-PL1`+`SSDT-PL2`（MMIO，本套件默认）、`lowpowermode`、以及可选的
  VoltageShift（MSR）配合即可。

---

## 5. 风扇与 OEM 全表结论（16 张表已全部取得并核对，2026-12-25）

### 5.1 全表清单与取得方式

16 张 OEM 表（DSDT、FADT=FACP、RSDT=XSDT、12 张厂商 SSDT `SSD1`–`SSDC`、`SSDT`=旧的 SSDT-08）
已从 Windows 注册表 `HKLM\HARDWARE\ACPI\<表键>\XMCC\XMCC2129\<OEMRev>` 值 `00000000` 原样导出，
放在 `ACPI-全表\`（16 个 `.aml` + 14 份 `iasl -d` 反编译 `.dsl` + `README.txt` 清单 + `SHA256SUMS.txt`）。
为什么以前只有 1 张：`GetSystemFirmwareTable('ACPI','SSDT')` 只能拿第一张 SSDT；注册表里 16 张都在。
固件另有 8 张动态 PmRef CPU 表（`_PSS/_PPC` 等，运行期生成、不常驻注册表），不包含在本存档里，
与风扇无关。每张表的完整内容见 `ACPI-全表\README.txt`；与热/风扇相关的结论如下。

### 5.2 OEM 表里与热/风扇/功耗有关的全部对象

| 表 | 对象 | 结论 |
|---|---|---|
| DSDT（345,398 B） | `CPWR` 区域（`GMHB()+0x5000`，即 MCHBAR）：`PWRU`@0x938、`PPL1/PL1E/CLP1`@0x9A0；`SPL1/RPL1/GUAM/P_CS`；`PEPD._DSM`；`GMHB()/HBUS` | RAPL 镜像寄存器；`SPL1` 链的 `PLVL/PLCS/PSCP` 在 16 张表里无写入者（Windows DTT 服务填），且 `PWRU--` 会写回 0x5938 低 4 位——`SSDT-PL1`/`SSDT-PL2` 不依赖这条链（见 §1.4） |
| DSDT | `\_SB.PC00.LPCB.H_EC` 的 `CFAN/LSTE/RPWR/VPWR/ONTM`、`\_SB.PC00.WMID`、`\_SB.PC00.NTGP`、`SEN1–5` 等 | **`H_EC` 在 16 张表里没有定义**（只有 External 引用）；风扇寄存器不在 ACPI 命名空间里 |
| SSD1（9,564 B） | Intel DTT 的 processor participant：`PNVS`（SystemMemory 0x69B2C000，0x65 字节，含 `PL10–PL12/PL20–PL22/PLW0–2/CTC0–2/TAR0–2/PPC0…`）、`\_SB.PR00–PR0F` 的 `_PDC/_OSC/GCAP` 与 `APCT/APPT/APPS/HWPT`、`ACM`（INTC1025）、`CPU0IST/APIST/CPU0CST` 包 | 给 Windows DTT 驱动用的处理器参与者接口；没有风扇设定方法 |
| SSD2（15,475 B） | `\_SB.IETM`（INTC1040，`_STA` 要求 `\DPTF==1 && \IN34==1`）；`\_SB.PC00.TCPU`（00:04.0 热子系统，SSD2 在它下面加了 `CPWR` 镜像与 `PPCC/NPCC/CPNU/CPL0–2/STDP/SPPC/PCCC/SPUR`）；`\_SB.PC00.LPCB.EC0.TFN1`（INTC1044，`_UID "TFN1"`，`_STR "Fan 1"`）；`EC0.CHRG`（INTC1043）；`\_SB.TPWR`（INTC1047）；`\_SB.BAT1`（INTC1050）；`EC0.SEN1–SEN5`（INTC1043）；`\_SB.TPCH`（INTC1045） | `TCPU.CPWR` 只镜像 0x5930–0x593A 与 0xF3C–0xF53（PTD1/TRA1/PMX1/PMN1/PTD2/TRA2/PMX2/PMN2 等，无文档、ACPI 无人用）。`PPCC` 按 `\ODV0` 返回 mW 包（如 ODV0=1：{0,25000,35000,48000,48000,500}+{1,64000,64000,0,0,500}；2：{0,35000,35000,48000,48000,500}；3：{0,15000,15000,48000,48000,500}；0x0B/0x0C：{0,10500,35000,48000,48000,500}；0x0D：{0,15000,15000,48000,48000,500}）——只是**建议值**，无写入者。**`TFN1._FSL` 是空方法**（`Serialized` 但方法体为空）；`_FIF` 返回 `{0,1,2,0}`；`_FPS` 返回 1 个 `Zero` + 12 个 `Package(5)`；`_FST` 返回静态 `TFST = {0, 0xFFFFFFFF, 0xFFFFFFFF}`（从不更新）；`_STA` 还要求 GNVS 的 `\FND1==1`（无 AML 写入者） |
| SSD7（2,928 B） | `\_SB.PTID`（INT340E / PNP0C02）：静态 `TSD1/TSD2/PSDL/OSD1/OSD2/PADA/PADD` 包；`RPMD` 返回 0x1A 字节全 0；`WPMD/ISPC/ENPC/RPCS/RPEC` 全是桩 | 遥测描述桩，不能读真实转速/温度，更不能控风扇 |
| SSDT（14,746 B，即 SSDT-08） | `EC0/ADP1/BAT0/KBD0/PS2M/LID0/SLPB/AMW0/RBTN/UBTC/CR01–03/TPD0`；热区 `TZ00/TZ01`（`_TMP/_CRT/_SCP`）、`TMP1–5`、`DTPJ/XWEV/WH15`；`ECMB`（SystemMemory 0xFE802000，0x300 字节，只读状态字段） | EC0 的 `Field (RAM, EmbeddedControl, 0, 0xFF)` 字段里**没有风扇占空比/转速寄存器**（只有 `SCPM`/0x90、`TUBO`/0x6A、`WHKE`/0x58 等）；`ECMB` 里也只有只读状态；热区在 macOS 上不被消费（§5.3） |

**结论**：16 张表里**没有可从 macOS 安全调用的 ACPI 风扇接口**——`TFN1._FSL` 空方法（且无 `_FIF/_FST`
配套真实数据）、`PTID` 遥测桩、EC RAM 的 ACPI 字段里没有风扇寄存器、`H_EC` 未定义。风扇由 EC
固件自主控制（曲线在 EC 里，Windows 下由 Intel DTT 服务经 EC 通道管理）。能压的只有 CPU 功耗上限：
`SSDT-PL1`（25 W）+ `SSDT-PL2`（35 W），以及可选的 `lowpowermode` / VoltageShift（§4）。

### 5.3 macOS 侧已核对的事实（26.7.5 Recovery 的 AppleACPIPlatform / AppleACPIEC 反汇编 + ACPICA 源码，2026-12-25）

- **启动时序**：`AppleACPIPlatformExpert::start` 依次 `scanNameSpace1` → `AcpiEnableSubsystem` →
  `AcpiInitializeObjects(0xFFFFFFFE)`（跳过设备初始化）→（可选 `startECDTDriver`）→
  `AcpiInitializeObjects(0)` → `scanNameSpace2`（发布 PNP0C09 nub，之后 AppleACPIEC 才 probe/start）。
  `AcpiNsInitializeDevices` 的顺序是 root `_INI` → `\_SB._INI` → `AcpiEvInitializeOpRegions`（只装默认
  空间 SystemMemory / SystemIO / PCI_Config / DataTable，**没有 EmbeddedControl**）→ 遍历设备
  `_STA/_INI`。
  - 对 `SSDT-PL1`/`SSDT-PL2` 的意义：`ZTHM._INI`/`ZTH2._INI` 只访问 SystemMemory（MCHBAR 的 `CPWR`
    字段 / `ZPLR` 区域），此时 handler 已就绪、且不依赖 EC，时序上成立；设备级 `_INI` 确实会被执行。
  - 反过来，任何在 `_INI` 里读/写 EC OpRegion 的 SSDT 都会得到 `AE_NOT_EXIST`（`No handler for
    Region ... [EmbeddedControl]`）。
- **EC handler 何时安装**：`AppleACPIEC::start` 调 `AcpiInstallAddressSpaceHandler(handle, 3,
  ecSpaceHandler, ...)`；ACPICA 以 `Run_Reg=TRUE` 安装，于是 SSDT-08 的 `EC0._REG(3,1)` 在此时执行
  （置 `_ECOK=1`、`TRPS(0x82,0x05)` 等，其中 TRPS 写 CNVS 并写 SSMP/0xB2 触发 SMI）。`ecSpaceHandler`
  只接受 addr<0x100、8-bit 的访问；其拒绝位仅在 EC 状态等待超时计数 ≥0xB 时被置 1，正常 EC 下 ASL
  访问放行。
- **macOS 不消费 ACPI 热区**：全量扫描 26.7.5 Recovery 的 `BootKernelExtensions.kc`：`_SCP` 只出现在
  2 处字符串/ACPICA 预定义名表；`AppleACPIPlatformExpert::configureThermalZone` 只 attach +
  registerService，`foundACPIThermalZone` 只把 nub 标成 `"thermal-zone"`，不求值任何方法；没有
  AppleACPIThermal kext。所以 `TZ00/TZ01` 的 `_TMP/_CRT/_SCP` 在 macOS 上是死代码；OEM `PEPD._DSM`
  （Arg2=5/6 → `GUAM`/`SPL1`）也因 macOS 没有 PEP 驱动而不运行。
- **`_SCP` 的语义**：ACPI 6.4 §11.4.13 定义 Mode 0 = Active cooling、1 = Passive cooling policy——
  不是“满转风扇”。SSDT-08 的 `TZ01._SCP` 在 `_ECOK=0` 时会改走 `MBEC(0x90,0xFE,Arg0)`（SMI 写 EC
  0x90），效果未知。
- **纯 SSDT 写 EC 的可行路径（均未采用）**：`_INI` 直写 `SCPM`（0x90）因无 handler 失败；`_INI` 调
  `_SCP(1)` 会走上面那条 SMI；理论上的纯 SSDT 启动期写 EC 路径是在 `EC0` 下新增一个带
  EmbeddedControl region 的子设备，它的 `_REG(3,1)` 在 EC handler 安装后、全部 `_INI` 之后执行
  （`EC0` 自己的 `_REG` 已被 SSDT-08 占用，不能重复定义）——未真机验证、风险中高，**不做**。

### 5.4 风扇遥测/控制的开源生态（核对源码后的结论）

- **SMCSuperIO（VirtualSMC 1.3.9）**：对笔记本 EC 只有**只读**转速（SMC 键 `FNum/F0Ac`，PMIO
  0x62/0x66 或 LGMR MMIO）；`F0Md/F0Mn/F0Mx/F0Tg` 等可写键只对 ITE SuperIO 实现，EC 路径没有；没有
  XMCC/TIMI 驱动。所以 `smcFanControl` / `Macs Fan Control` 依赖的 SMC 写键在 EC generic 下不存在——
  **不可能控本机 EC 风扇，最多读转速**（而本机 EC 的转速寄存器语义也未知）。
- **DEBUG 版 SMCSuperIO 的 `ssioec=debug`**：可只读探测任意 EC 寄存器（先 MMIO、失败回退 PMIO；
  `ssiowndsz=5 ssiownd=0x00` 时把 EC 前 8 KB dump 到启动日志），需自行编译 DEBUG 版，官方 release
  没有；只读、无锁，作为拿到 EC 寄存器语义后的只读侦察手段（未验证 XMCC2129，未随套件）。
- **ECEnabler 1.0.6**：**不是只读工具**——>8 bit 字段的写也会拆成 8-bit 转发给原 `ecSpaceHandler`；
  它不提供用户态 API、也不是绕过工具（写仍受 AppleACPIEC 状态门约束）。
- **用户态写 EC**：`ioreg` 不能写 EC；AppleACPIPlatform 有一个 root 私有的
  `AppleACPIPlatformUserClient`（type 0xacdb0001，`addressSpaceRead/Write`），ABI 未文档化、无现成
  CLI；`AppleSMC` user client 只能读写 SMC 键。
- **可参考的开源架构**：`MechrevoEC.kext`（`Baichun-Song/mechrevo-toolbox`，Uniwill/Mechrevo）——kext
  通过 ACPI 方法（`ECRR/ECRW`）读写 EC + 严格白名单 + 仅管理员 UserClient + 断开时还原 EC 自动控制；
  `YogaSMC` 的 `SSDT-ECRW.dsl` 用动态 EmbeddedControl region 暴露 `RE1B/RECB/WE1B/WECB`；
  `thinkbook-toolbox` 的 `ThinkBookVPC.kext` 是只读 EC 范例。寄存器全是各家私有，只能借架构，不能照抄。
- **EC 写错的后果（MechrevoSafety.h 记录的真实 fail-safe）**：`0x0F5F=0` → 触发 EC fail-safe watchdog，
  风扇永久 5000+ RPM；`0x0786=0` → 0 °C BD PROCHOT 0.8 GHz 冻结；`0x0787=0` → EC ramp 定时器停滞。
  **任何 EC 写入/SMI 调用之前，必须先完成「只读 EC RAM dump + 寄存器语义核对」**。
- **只读线索（未验证）**：SSDT-08 的 EC RAM 有 `SCPM@0x90`，与 Lenovo G480 的 generic EC 先例
  （`fan0-addr=0x95, big=1, inverse=1, mul=0xF0, div=11`）布局相似；转速寄存器候选 0x95 / 0x98 / 0x9B /
  0x9D。SSDT-08 的 `ECMB`（SystemMemory 0xFE802000，0x300 字节）里只有只读状态字段（`MS0T..MS5T`
  等），没有风扇占空比字段；写 ECMB 的效果未定义。
- **无害测试（macOS 下即可做）**：按 Fn+K 看风扇/噪音是否变化。同代 TIMI RedmiBook 2022 的 EC 自己
  处理 Fn+K 切模式（无需 OS 写入）；若 TM2129 也一样，就可不写 EC 切 Performance/Balanced/Silent
  （待验证；模式主要改噪音曲线，不显著改持续功耗）。

**硬门槛**：在「只读 EC RAM dump（0x00–0xFF，空闲/满载/Fn+K 前后各一份）」完成并核对寄存器语义之前，
不做任何 EC 写入 / SMI 调用（理由见 5.4 的 fail-safe 例子）。全表这一半 2026-12-25 已完成（§5.1）。

### 5.5 还缺什么（下一步，可选）

1. **只读 EC RAM dump**（仍需要一次 Linux Live U 盘，约 5 分钟）：
   ```bash
   sudo modprobe ec_sys write_support=0
   sudo cat /sys/kernel/debug/ec/ec0/io > /mnt/usb/ec0-idle.bin       # 空闲
   # 4 线程满载 1 分钟后取 ec0-load.bin；按 Fn+K 切换模式前后再各取一份
   ```
   把 `ec0-*.bin` 放进 `ACPI-全表\`（文件名自取、注明状态；只读、**不要带 write_support=1**）。有了
   它才能判断 0x6A/0x90/0x95/0x9B 等字节是否随负载/模式变化、有没有可信的转速表。
   **不需要 Linux 的替代（2026-12-25 新增）**：`EC-dump\ecdump.efi` 是自写的只读 UEFI 小工具，
   从 U 盘启动时对 EC 发标准 RD_EC（0x80）读 0x00–0xFF 并打印到屏幕（只读写端口 0x62/0x66，
   不写 EC、不发 WR_EC、不写 SMI/MSR）；步骤与边界见 `EC-dump\README.md`。它只在进系统前运行，
   拿到的是每次开机时刻的快照（「满载 / Fn+K 后」要靠热重启前后对比近似）；要严格在负载中
   读数仍用上面的 Linux `ec_sys` 法。结果同样放进 `ACPI-全表\` 并注明状态。
2. **真机 A/B**：按 §3 在 macOS 上确认 `ZTHM`/`ZTH2`、无 ACPI Error，并对 15/20/25/30/35 W（PL1）与
   25/35/50 W（PL2）做同负载对比。
3. **Fn+K 观察**：macOS 下按 Fn+K 看是否切模式、风扇曲线是否变（EC 自主行为，不需要 OS 参与）。

在 EC 语义确认之前，**不做**：写 EC（`TUBO`/0x6A、`WHKE`/0x58、`SCPM`/0x90、0x93–0x95、0xE4 等）、
调 `AMW0` SMI（`AMW0` 是通用 Acer AMW0 GUID，`acer-wmi` 拒绝非 Acer，SMM 命令空间私有）、照抄旧机型
NBFC 寄存器（`RedmiBook 14 (TM1814)`/`Xiaomi Mi Book (TM1613/TM1703)` 的 149/148/147 是旧机型，不适用于
TM2129）、写 `ECMB`。

---

## 6. 来源

- 本机 OEM ACPI 全表（`ACPI-全表\`：16 张注册表导出的 `.aml` 与 14 份 `iasl -d` 反编译 `.dsl`）：
  DSDT `CPWR`（21409–21418）、`SPL1/RPL1/GUAM`（21424–21550）、`HBUS`（3885）、`GMHB`（4030）、
  `PEPD._DSM`（50171–50220）、`TCPU`（4450–4470）；SSD1 `PNVS/PR00–PR0F/ACM`；SSD2 `IETM/TCPU/TFN1
  (_FSL/_FIF/_FPS/_FST)/CHRG/TPWR/BAT1/SEN1–5/TPCH/PPCC`；SSD7 `PTID`；SSDT（SSDT-08）`TZ00/TZ01/
  _SCP/EC0/AMW0/ECMB`。取得方式：Windows 注册表 `HKLM\HARDWARE\ACPI\<表键>\XMCC\XMCC2129\<OEMRev>`
  值 `00000000`（见 `ACPI-全表\README.txt`）。
- Linux `drivers/powercap/intel_rapl_msr.c`（PL1/PL2 位定义）、`drivers/powercap/intel_rapl_common.c`
  （MSR 0x606 单位）。
- `https://github.com/JulioNectar/Hackintosh-XPS13Plus-IrisXe-Tahoe` → `src/NootedGreen/kern_xepm.cpp`
  （XE-PM：MCHBAR+0x59A0/0x59A4 写入与锁检查）；`https://github.com/b00t0x/WhateverXe/issues/227`
  （未并入上游）。
- `https://github.com/horshack-dpreview/setPL`（读写 0x59A0 起 8 字节、高 dword bit31 lock、“MSR 与
  MMIO 取较低者”、厂商微码动态改写的经验）。
- `https://github.com/Chinglishwgy/matebook-pwm-builder`（i7-1165G7 TGL-U：MCHBAR+0x59A0/0x59A4、
  0x5938 单位=3、MMIO 10 W 截住 MSR 提高、VoltageShiftSecure 1.27 在 Sequoia 15.8.1 / Tahoe 26.7.2
  加载）；`https://github.com/sicreative/VoltageShift/issues/78`（上游只写 MSR 不写 MMIO）；
  `https://github.com/xCuri0/VoltageShiftSecure`（1.27 预编译 kext/CLI）。
- `https://github.com/b00t0x/WhateverXe`（0.9.0；issue #227 等）、NullMoth 发行包
  `nullmoth-nvidia-3.4.1` 随附文档（`NVRM_610_BOOST`/`NVRM_610_MAXPOWER_MW`/`NVRM_610_RATEDTDP`
  环境变量；`nvrtd3` 相关 issues #428/#672）。调研记录（`thermal-draft/result-whateverxe-pm.json`
  等）保存在临时工作目录 `C:\Users\zpooi\AppData\Local\Temp\oc-work\`，不随套件分发。
- `https://github.com/acidanthera/VirtualSMC`（`Sensors/SMCProcessor` 的温度键名；`Docs/EmbeddedControllers.md`、
  `Docs/SuperIOs.md`、`Sensors/SMCSuperIO/ECDevice.cpp`/`ITEDevice.cpp`）。
- ACPICA `iasl`/`acpiexec` 20260408（`https://github.com/open-acpica/acpica/releases/tag/20260408`；
  仅本地编译/离线测试用，未放进套件）。
- 低功耗模式实测（i7-1250U）：社区帖（`lamjiidii1`，见 `EFI-使用说明.md` §5.11 来源）。
- 旧机型 EC 资料：`https://github.com/nbfc-linux/nbfc-linux`、`https://github.com/0x57C0DE/RedmiBook-Fan-Mode`、
  `https://github.com/linux-hardware.org/?probe=f5385d6b10`。
- 其它 CPU 工具评估：`https://github.com/rugarciap/Turbo-Boost-Switcher`（0x1A0 bit38、
  `mp_rendezvous_no_intrs` 全核写）；`https://github.com/xnpty/IntelSpeedShiftEPP`；
  `https://github.com/acidanthera/CPUFriend`。
- Tiger Lake 11 代节流报告：`https://github.com/b00t0x/WhateverXe/issues/375`（i7-1185G7 Tahoe 26.7.5 下
  400 MHz 掉频，未修复）、`issues/179`（i5-11260H Sequoia：无 CPU 节流，属 GPU/WindowServer）。
- 监测：`https://github.com/exelban/stats`、`https://github.com/macmade/Hot`、
  `https://github.com/narugit/smctemp`（只读温度菜单/CLI）。
- macOS ACPI/EC 行为核对（§5.3/5.4）：26.7.5 Recovery 的 `AppleACPIPlatform`
  （`AppleACPIPlatformExpert::start/configureThermalZone/readAddressSpace/writeAddressSpace`、
  `AppleACPIPlatformUserClient`）、`AppleACPIEC`（`start/ecSpaceHandler/timerEvent/waitForStatusChange`）、
  `BootKernelExtensions.kc`（`_SCP/_TMP/_CRT/_PSV` 字符串扫描）反汇编；ACPICA 源码
  `namespace/nsinit.c`、`events/evregion.c`、`events/evhandler.c`、`utilities/utxfinit.c`；ACPI 6.4
  §11.4.13 `_SCP`（`https://uefi.org/htmlspecs/ACPI_Spec_6_4_html/11_Thermal_Management/thermal-objects.html`）。
- 风扇/EC 生态：`https://github.com/averycblack/ECEnabler`（1.0.6 `ECEnabler.cpp`）；
  `https://github.com/Baichun-Song/mechrevo-toolbox`（`MechrevoEC.cpp`、`MechrevoSafety.h`）；
  `https://github.com/zhen-zen/YogaSMC`（`SSDT-ECRW.dsl`）；`https://github.com/pandariayu/thinkbook-toolbox`
  （`ThinkBookVPC.cpp`）。

> 以上第三方结论来自其 README/源码/issue，未经本机验证；§5.3 的 macOS 行为来自对 26.7.5 Recovery 内核
> 扩展二进制的只读反汇编（未在真机运行验证）；`SSDT-PL1`/`SSDT-PL2` 未在真机 macOS 上跑过（本轮在
> Windows 上完成编译与 ACPICA 解释器离线测试）。上机后请按 §3 反馈结果。
