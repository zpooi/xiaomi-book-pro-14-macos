# SSDT-PL2 源码、生成器（2026-12-25 新增）

本目录是两套 EFI 里 `OC\ACPI\SSDT-PL2*.aml` 的完整可复现来源：仅 Darwin 下把 CPU 封装
**PL2（短时功耗上限）** 限到 35 W（默认档）。面向使用者的说明见 `..\README.md`，回退见
`..\..\回退备份-20261225-温控-PL2\说明.md`。

## 文件

| 文件 | 说明 | 大小 | SHA-256 |
|---|---|---|---|
| `make_pl2.py` | 生成器（模板 + 瓦数列表 25/30/35/40/45/50） | 4,413 B | `ede20ccda4897b4f40a5ef71f866b9e22a7909bdbdc175f2340826a2068c165b` |
| `SSDT-PL2-25W.dsl` | 25 W（`0xC8`） | 3,881 B | `07729861710618f5a5622dee248ed236ceff398533b5427894a83dbe4ca56a9f` |
| `SSDT-PL2-30W.dsl` | 30 W（`0xF0`） | 3,881 B | `982c5330503dad6fd0dd560e40a45728e2103aafa3c567073840ed896e33148d` |
| `SSDT-PL2-35W.dsl` | 35 W（`0x118`，= EFI 里的 `SSDT-PL2.aml`） | 3,882 B | `e9a09956b423228ec64d883a807ccb7b2c7d713c1b66e8e3fe5a7be308cffc9e` |
| `SSDT-PL2-40W.dsl` | 40 W（`0x140`） | 3,882 B | `d76a63cef1e530adde003ece8bc6d5dd4ae972c9f9b355ad8a93ad82bd9872bc` |
| `SSDT-PL2-45W.dsl` | 45 W（`0x168`） | 3,882 B | `cc3387f87afbb98c7af677eb8a19221c5d1e9100765032cf4139f0e10c9d508d` |
| `SSDT-PL2-50W.dsl` | 50 W（`0x190`） | 3,882 B | `8f462216c1414f08ec8b9a6dd7d5f24b3c3112875f061cbe2a1a15fbc25ec344` |

全部为 LF 行尾、ASCII/UTF-8 无 BOM。`.dsl` 里的长注释不参与编译，改注释后重编得到的 AML
与交付的逐字节相同（已验证）。

## 寄存器依据

- **位置**：`MCHBAR + 0x59A4` = 64 位 RAPL 封装功耗限制寄存器（MSR 0x610 的镜像）的**高 32 位**；
  低 32 位 `MCHBAR + 0x59A0` 是 PL1（由 `SSDT-PL1` 负责，本表不碰）。
- **位布局**（PL2 dword）：bits 14:0 限额、bit 15 enable、bit 16 clamp、bits 23:17 时间窗
  （Y 5 位 + F 2 位）、bit 31 lock（即 64 位寄存器的 bit 63）。Linux
  `drivers/powercap/intel_rapl_msr.c` 的定义：`POWER_LIMIT2_MASK GENMASK(46,32)`、
  `POWER_LIMIT2_ENABLE BIT(47)`、`POWER_LIMIT2_CLAMP BIT(48)`、`TIME_WINDOW2_MASK
  GENMASK(55,49)`、`POWER_HIGH_LOCK BIT(63)`——高 dword 恰好是 bit 14:0 / 15 / 16 / 23:17 / 31。
- **同代代码**：`horshack-dpreview/setPL` 读写 0x59A0 起 8 字节并把高 dword 的 bit31 当锁；
  `JulioNectar/.../kern_xepm.cpp`（XE-PM）映射 `mch+0x5000` 并写 `0x9A0`/`0x9A4`；
  `Chinglishwgy/matebook-pwm-builder`（i7-1165G7，TGL-U）记录 0x5938 单位指数 = 3。
- **本机 OEM 表的证据**：DSDT 的 `CPWR` 字段只声明到 `0x9A0`（`PPL1/PL1E/CLP1`），
  0x9A4 在 16 张 OEM 表（`..\ACPI-全表\`）里**没有任何声明**；SSD2 的 `TCPU` 只镜像
  0x5930–0x593A。所以 PL2 的位定义只能来自 MSR 0x610 的公开镜像布局（上一条）。
- **单位**：`\PWRU`（MCHBAR+0x5938 低 4 位，OEM DSDT 字段，CPWR 偏移 0x938）是功率单位指数 n
  （单位 1/2^n W，镜像 MSR 0x606[3:0]）；原始值 = 瓦数 << n。Tiger Lake 上 n=3（1/8 W）：
  35 W = 280 = `0x118`。n=3、时间窗保持 0x2E（`0x5C0000`）时整个 dword 为 `0x5D8118`。

## 行为

表头：`SSDT`、Revision 2、OEM ID `ZPSS`、OEM Table ID `ThermL2`、OEM Revision `0x00001000`。
向 `\_SB` 添加设备 `ZTH2`（`_HID` = `ZPSS0002`）：

- `OperationRegion (ZPLR, SystemMemory, ((\_SB.PC00.MHBR << 0x0F) + 0x59A4), 0x04)` +
  `Field (ZPLR, DWordAcc, NoLock, Preserve) { ZPLD, 32 }`（区域基址在访问时按当前 MHBR 求值）；
- `_STA`：`_OSI("Darwin")` 为真返回 `0x0F`，否则 `0`；
- `_INI`（仅 Darwin，全部守卫通过才写）：
  1. `\_SB.PC00.MHEN == 1` 且 `\_SB.PC00.MHBR != 0`；
  2. `\PWRU` 在 1..6；
  3. 读 `Local3 = ZPLD`；要求 **lock 位（bit31）为 0**；
  4. `Local4 = Local3 & 0x7FFF`（当前限额）为 0（未配置）或 `目标 ≤ Local4 ≤ 0x177 << n`
     （375 W 上界）——**只降不抬**；
  5. 写入 `ZPLD = (Local3 & 0xFFFF0000) | 0x00018000 | 目标`：保留 bits 31:17（时间窗 + lock），
     置 enable（bit15）+ clamp（bit16）+ 新限额。

特性与边界：

- **读改写**：时间窗等高位原样保留（测试里 TW=0x7F → 结果 `0xFF8118`，TW=0 → `0x18118`）；
- **不碰** PL1（0x59A0）、MSR 0x610、电压、风扇/EC；不写 lock 位；
- **非 Darwin 无动作**（Windows/Linux 直接引导只加载表，`_STA=0`、`_INI` 不做任何事）；
- **一次性**：只在启动初始化执行一次；若固件/微码在运行期回写 0x59A4，本表不会重写；
- **失败安全**：表没加载、MCHBAR 未启用、PWRU 非法、lock 已置位、当前值超出范围时什么都不写；
- **为什么默认 35 W**：PL2 是短时上限，应当 ≥ PL1（默认 25 W），否则短时性能反而比长时更低；
  35 W 与 i7-11390H 的 35 W 基础 TDP 对齐，低于 OEM 的 PL2 典型 64 W。想要更紧可换 25/30 W，
  想要更放开可换 40/45/50 W（`..\README.md` §1 有建议）。

## 重新生成 `.dsl`

```bash
python -I -X utf8 make_pl2.py <输出目录>
```

写出 `SSDT-PL2-25W.dsl` … `SSDT-PL2-50W.dsl` 共 6 个文件（覆盖同名文件）。要改瓦数：改
`main()` 里的 `(25, 30, 35, 40, 45, 50)`；模板占位符 `%(w)d`/`%(raw)d`/`%(rawx)s`，改注释时
不要引入单独的 `%`。原始值 = 瓦数 × 8（本机 n=3 的 1/8 W 单位；表中表达式是 `瓦数 << \PWRU`，
其它 n 会自动缩放）。

## 编译（ACPICA `iasl` 20260408）

```bash
iasl -ve SSDT-PL2-35W.dsl      # -> SSDT-PL2-35W.aml (340 B)
cp SSDT-PL2-35W.aml SSDT-PL2.aml
```

6 个文件编译结果（与两套 EFI `OC\ACPI\` 下同名文件逐字节一致；均 0 Errors, 0 Warnings,
0 Remarks, 0 Optimizations；36 opcodes、7 named objects）：

| 输入 | 输出 AML | AML 大小 | AML SHA-256 |
|---|---|---|---|
| `SSDT-PL2-25W.dsl` | `SSDT-PL2-25W.aml` | 340 B | `641b070252560b3de220e764753d25a621b7a5534cd27a3402afa027af118ca9` |
| `SSDT-PL2-30W.dsl` | `SSDT-PL2-30W.aml` | 340 B | `34a6f6521176b8fea37658bdf968cfb49d34dff52d86d752fd80810a81e8b12b` |
| `SSDT-PL2-35W.dsl` | `SSDT-PL2-35W.aml`（= `SSDT-PL2.aml`） | 340 B | `623e04264611eae6a6d88677a7bec355572414b903b46e4f2a618d474a30604a` |
| `SSDT-PL2-40W.dsl` | `SSDT-PL2-40W.aml` | 340 B | `37f38a1733662589128ca30c97542b652de36aae5b7d466abfa2fb53b56aab4e` |
| `SSDT-PL2-45W.dsl` | `SSDT-PL2-45W.aml` | 340 B | `ede66541e0077cdf390490a3dfb248d87a1eb997ea4ca981ea10e8b422abf9fa` |
| `SSDT-PL2-50W.dsl` | `SSDT-PL2-50W.aml` | 340 B | `92fdfb8f91333bdb9bb96095730652bdc1db8efbef1c25a42cc8c0520ac73e0c` |

`iasl` 20260408 来自 `https://github.com/open-acpica/acpica/releases/tag/20260408`（官方发布，
非本套件附带）。`-e`（外部表）检查：用本机 OEM DSDT 解析外部对象 `\PWRU`、`\_SB.PC00.MHEN`、
`\_SB.PC00.MHBR`（`-e` 会把后面所有非选项参数当作外部表，所以输入文件前必须再给一个选项）：

```bash
iasl -e DSDT.aml -ve SSDT-PL2-35W.dsl      # DSDT.aml = ..\ACPI-全表\DSDT_XMCC_XMCC2129_00000002.aml 的副本
```

6 个变体均 0 Errors, 0 Warnings, 0 Remarks, 0 Optimizations，输出 AML 与上表一致（外部表
不进 AML，结果与单独编译相同）。

## 离线行为测试（`acpiexec` 20260408）

统一测试包在 `..\test\`（`harness.dsl/aml`、`run_matrix.py`、`matrix.out`）。与 PL2 有关的部分：

- `PL2_TESTS` 21 条（`TP2I`：写 PL2 dword + MHEN/MHBR/PWRU、调 `ZTH2._INI()`、读回 dword）：
  n=3 的降低/相等补 clamp/已 clamp/limit 0、只降不抬（12 W、`0x7FFF`）、375 W 边界及超界、
  lock=1 两种、MHEN=0、MHBR=0、n=0/7、n=1/2/4/6、n=4 边界、时间窗 0x7F/0 保留；
- 非 Darwin 2 条（PL2 64 W 不动、`TSTA` 返回 0）；
- OEM 命名空间检查（16 张 OEM 表 + PL1 + PL2 + harness 一起加载，无冲突）；
- 变体冒烟：25/30/35/40/45/50 W 分别写入 `0x5D80C8/0x5D80F0/0x5D8118/0x5D8140/0x5D8168/0x5D8190`。

结果见 `..\test\matrix.out`（`RESULT: ALL PASS`）。复现命令见 `..\test\README.md`。

## 命名

与 `SSDT-PL1` 同一套自编命名，避免与 OEM 命名空间冲突：OEM ID/TID `ZPSS`，Table ID
`ThermL2`（区别于 PL1 的 `ThermL1`），设备 `\_SB.ZTH2`，`_HID` `ZPSS0002`；`_OSI("Darwin")`
在 `ACPI→Add` 注入表里不会被 OC 的 `_OSI→XOSI` 补丁改写（与 `SSDT-PL1`、`SSDT-XOSI` 同一
机制）。`ZTH2`/`ZPLR`/`ZPLD` 已与 16 张 OEM 表核对无重名（`..\test\matrix.out` 的 OEM 命名
空间检查）。
