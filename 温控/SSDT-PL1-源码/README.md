# SSDT-PL1 源码、生成器（2026-12-25 第 2 版：动态 PWRU）

本目录是两套 EFI 里 `OC\ACPI\SSDT-PL1*.aml` 的完整可复现来源：仅 Darwin 下把 CPU 封装
**PL1（长时功耗上限）** 限到 25 W（默认档）。测试包在 `..\test\`（共享），面向使用者的
说明见 `..\README.md`，回退见 `..\..\回退备份-20261225-温控-PL2\说明.md`。

## 与第 1 版（2026-12-25 上午）的区别

第 1 版写死 `\PPL1 = 0xC8`（假定 n=3、1/8 W，并假定 DSDT 的 15 位字段布局与原子值）；
同时按 `… ≤ 当前值 ≤ 0x0BB8`（375 W @ 1/8 W）做上界，若某台机器 `\PWRU` 不是 3，含义就偏了。
第 2 版改成**先读 `\PWRU` 得到单位指数 n**，再写：

- 目标原始值 = `25 << n`（n=3 时仍是 `0xC8`）；
- 上界 = `0x177 << n`（375 W << n，n=4 时 `0x1770`，n=2 时 `0x5DC`）；
- `\PWRU` 必须在 1..6，否则不写。

这样在任何合法的功率单位指数下，写入的都是“25 W”而不是“0xC8 碰巧等于 25 W”。
第 1 版的 6 个 AML（263/265 B）与旧源码保存在 `..\..\回退备份-20261225-温控-PL2\`。

## 文件

| 文件 | 说明 | 大小 | SHA-256 |
|---|---|---|---|
| `make_pl1.py` | 生成器（模板 + 瓦数列表 15/20/25/30/35） | 3,749 B | `45413a87fa7fe1863ab9a0353e2aa3eb33e1ad89b1a1fcfb7e108f778ec5d639` |
| `SSDT-PL1-15W.dsl` | 15 W | 3,221 B | `d7cfd9890aa823f8f5197e29e5f4126bc979aed1d8d412b2b2c2ea0fd3a87559` |
| `SSDT-PL1-20W.dsl` | 20 W | 3,221 B | `108a5502c4bc6bdc504c90c5946f8870320d6db4d7ae66bf43a5db4cdb6b4fa9` |
| `SSDT-PL1-25W.dsl` | 25 W（= EFI 里的 `SSDT-PL1.aml`） | 3,221 B | `d96fed2169767bf54a04d4ef426276a3c21f21431379c44ae8cefd03d0cd60de` |
| `SSDT-PL1-30W.dsl` | 30 W | 3,221 B | `bbe390062a6b18df7ca966945a9dc5eeeda30eb91a0b7010ac31d2a6b176098c` |
| `SSDT-PL1-35W.dsl` | 35 W | 3,222 B | `1a7ae9192a91da6919e2d0ca5ac1be58e2ebccb916af2f59e7bffdf97adfbe53` |

全部为 LF 行尾、ASCII/UTF-8 无 BOM。`.dsl` 里的长注释不参与编译，改注释后重编得到的 AML
与交付的逐字节相同（已验证）。

## 重新生成 `.dsl`

```bash
python -I -X utf8 make_pl1.py <输出目录>
```

写出 `SSDT-PL1-15W.dsl` … `SSDT-PL1-35W.dsl` 共 5 个文件（覆盖同名文件）。要新增/修改瓦数：
改 `main()` 里的 `(15, 20, 25, 30, 35)`；模板占位符 `%(w)d`/`%(raw)d`/`%(rawx)s`（`raw` 只
出现在注释里，ASL 本体用 `(%(w)d << Local0)` 与 `0x0177 << Local0`，随 `\PWRU` 动态缩放）。
改注释时不要引入单独的 `%`。

## 编译（ACPICA `iasl` 20260408）

```bash
iasl -ve SSDT-PL1-25W.dsl      # -> SSDT-PL1-25W.aml (303 B)
cp SSDT-PL1-25W.aml SSDT-PL1.aml
```

5 个文件编译结果（与两套 EFI `OC\ACPI\` 下同名文件逐字节一致；均 0 Errors, 0 Warnings,
0 Remarks, 0 Optimizations；28 opcodes、5 named objects）：

| 输入 | 输出 AML | AML 大小 | AML SHA-256 |
|---|---|---|---|
| `SSDT-PL1-15W.dsl` | `SSDT-PL1-15W.aml` | 303 B | `c95b44c8bced68e910542e3dce8b11cec7cbc3168a64edacd65e1008a21e7b89` |
| `SSDT-PL1-20W.dsl` | `SSDT-PL1-20W.aml` | 303 B | `90ae19c7e98d7a32a8a34cd2956fbf8fab88a4cbd62b17026fd9d566aaf90831` |
| `SSDT-PL1-25W.dsl` | `SSDT-PL1-25W.aml`（= `SSDT-PL1.aml`） | 303 B | `f9fee4f4fca422846c9ec6951767262f6cba877c757c6b0725289361eaac430b` |
| `SSDT-PL1-30W.dsl` | `SSDT-PL1-30W.aml` | 303 B | `8712e0b55d415fbefb93949da74bf940a5ccb16f0a1105d50ec118a4d9d29910` |
| `SSDT-PL1-35W.dsl` | `SSDT-PL1-35W.aml` | 303 B | `d3e9d16e01e203ee75f5c999f9bca67758a1edb74a05389e64c176c780523860` |

`iasl` 20260408 来自 `https://github.com/open-acpica/acpica/releases/tag/20260408`（官方发布，
非本套件附带）。`-e`（外部表）检查（`-e` 会把后面所有非选项参数当作外部表，输入文件前必须
再给一个选项）：

```bash
iasl -e DSDT.aml -ve SSDT-PL1-25W.dsl      # DSDT.aml = ..\ACPI-全表\DSDT_XMCC_XMCC2129_00000002.aml 的副本
```

5 个变体均 0 Errors, 0 Warnings, 0 Remarks, 0 Optimizations，输出 AML 与上表一致（外部表
不进 AML）。外部对象 6 个：`\PWRU`、`\PPL1`、`\PL1E`、`\CLP1`、`\_SB.PC00.MHEN`、
`\_SB.PC00.MHBR`（OEM DSDT 根作用域/`\_SB.PC00` 的字段单元）。

## 离线行为测试（`acpiexec` 20260408）

统一测试包在 `..\test\`（`harness.dsl/aml`、`run_matrix.py`、`matrix.out`）。与 PL1 有关的部分：

- `PL1_TESTS` 20 条（`TINI`：写 `\PPL1`/MHEN/MHBR/`\PWRU`、清 PL1E/CLP1、调 `ZTHM._INI()`、读回
  `{PPL1, PL1E, CLP1}`）：n=3 的 35 W→25 W、等于、低于跳过、0→25 W、`0x7FFF` 跳过、375 W 边界
  与超界、MHEN=0、MHBR=0；n=1/2/4/5/6 的缩放与上界；n=0/7/15 跳过；n=4 的 `0x1770`/`0x1771` 边界；
- 非 Darwin 1 条（PL1 35 W 不动、`TSTA` 返回 0）；
- OEM 命名空间检查与变体冒烟（15/20/25/30/35 W → `0x78/0xA0/0xC8/0xF0/0x118` + `{1,1}`）。

结果见 `..\test\matrix.out`（`RESULT: ALL PASS`）。复现命令见 `..\test\README.md`。

## 设计要点回顾

- **命名**：OEM ID `ZPSS`，Table ID `ThermL1`，设备 `\_SB.ZTHM`（`_HID "ZPSS0001"`）——自编
  命名，避免与 OEM 命名空间冲突（16 张 OEM 表已核对，见 `..\test\matrix.out`）；
  `_OSI("Darwin")` 在 `ACPI→Add` 注入表里不会被 OC 的 `_OSI→XOSI` 补丁改写（该补丁只作用于
  固件表），`SSDT-XOSI` 正是依赖这一点。
- **寄存器来源**：OEM DSDT 根作用域 `CPWR` 区域（`GMHB()+0x5000`，即 MCHBAR）字段
  `Offset(0x938) PWRU,4`、`Offset(0x9A0) PPL1,15 PL1E,1 CLP1,1`。
- **守卫**：`_OSI("Darwin")` → `MHEN==1 && MHBR!=0` → `\PWRU ∈ 1..6` → 当前 `\PPL1` 为 0 或
  在 `[目标, 0x177<<n]` → 写 `\PPL1 = 目标`、`\PL1E = 1`、`\CLP1 = 1`；只降不抬，0（未配置）
  视为允许设置。
- **不做什么**：不写 PL2（那是 `SSDT-PL2` 的 0x59A4）、不写 MSR 0x610、不碰 EC/风扇/SMM/电压。
- **不沿用 OEM 的 `SPL1()`**：OEM `SPL1` 用 GNVS `PLVL/PLCS/PSCP`（16 张表里无写入者），
  且开头 `PPUU = (PWRU-- << 2)` 的 `--` 在 ASL 里是“返回自减后的值并写回字段”——在
  acpiexec 里验证过：得到 `(PWRU-1)<<2`（n=2/3 时恰为 2^n）并顺手把 `\PWRU` 改小 1（写回
  MCHBAR+0x5938 低 4 位）。所以本表不碰那条链，只读 `\PWRU`、不写它。
