# 温控离线测试：SSDT-PL1 / SSDT-PL2 行为矩阵与 OEM 命名空间检查

本目录是 SSDT-PL1（动态 `\PWRU`）与 SSDT-PL2（0x59A4 dword 读改写）的离线验证复现包。
用 ACPICA 的用户态 AML 解释器 `acpiexec`（20260408）把**真实 OEM DSDT**、两套 EFI 里交付的
`SSDT-PL1.aml`/`SSDT-PL2.aml`、一个测试辅助表 `harness.aml` 一起加载，逐条执行并比对
读回的字段值——不接触真实硬件、不写任何寄存器，只是把 ASL 逻辑跑在解释器里。

## 文件

| 文件 | 大小 | SHA-256 | 说明 |
|---|---|---|---|
| `harness.dsl` | 2,116 B | `04ac7e038c28c4740614ef2d7650b743ba6b92aac6c806795ce285f6661c4123` | 测试辅助 SSDT（OEM ID `TEST`，Table ID `PL12Tst`），不进任何 EFI |
| `harness.aml` | 549 B | `764bd9e85ca0ae1305561f1254b87a4f063316b0571aac6625bde6dd9eda1e89` | `harness.dsl` 的编译产物（仅 acpiexec 用） |
| `run_matrix.py` | 10,933 B | `68c7f68f327d7e81118c2e0f8ef82981cb01fbb111b11788b2d525bdb27897ad` | 测试矩阵运行器（42 条 Darwin + 3 条非 Darwin + OEM 命名空间检查） |
| `matrix.out` | 5,891 B | `494742a79236b329a8bf051aca783a7423869fcd1920ea633a50dd31f5972c09` | 2026-12-25 用交付文件跑出的完整输出（`RESULT: ALL PASS`） |

`harness.dsl` 里四个方法（方法名最长 4 个字符，ACPI NameSeg 限制）：

- `TINI(Arg0=PPL1, Arg1=MHEN, Arg2=MHBR, Arg3=PWRU)`：写 `\PPL1`/`\_SB.PC00.MHEN`/
  `\_SB.PC00.MHBR`/`\PWRU`，清 `PL1E`/`CLP1`，调用 `\_SB.ZTHM._INI()`，返回
  `Package {PPL1, PL1E, CLP1}`；
- `TP2I(Arg0=PL2 dword, Arg1=MHEN, Arg2=MHBR, Arg3=PWRU)`：写同名共享字段与
  `\_SB.ZTH2.ZPLD`，调用 `\_SB.ZTH2._INI()`，返回 `Package {ZPLD}`；
- `TNOW()` / `TP2N()`：只读回当前值；
- `TSTA()`：返回 `{ZTHM._STA, ZTH2._STA}`。

## 重新跑一遍

前提：

1. `acpiexec.exe`（ACPICA 20260408，官方发布 `https://github.com/open-acpica/acpica/releases/tag/20260408`）；
   本套件不附带二进制。`iasl.exe` 同版本，仅在需要重编 `harness.dsl` 时用到。
2. 一个可写的测试目录 `<testdir>`，放 4 个文件：
   - `DSDT.aml` —— OEM DSDT 副本：把 `..\ACPI-全表\DSDT_XMCC_XMCC2129_00000002.aml` 复制为 `DSDT.aml`；
   - `SSDT-PL1.aml`、`SSDT-PL2.aml` —— 两套 EFI `OC\ACPI\` 里的交付文件（25 W / 35 W 默认档）；
   - `harness.aml` —— 本目录文件。
3. OEM 表目录 `<oemdir>`：`..\ACPI-全表\`（16 个 `*.aml`，供 OEM 命名空间检查）。

把 `run_matrix.py` 复制到临时工作目录（不要在数据目录里运行解释器），然后：

```bash
python -I -X utf8 run_matrix.py <acpiexec.exe> <testdir> <oemdir>
```

运行器会在 `<testdir>` 里写 `darwin-1.log`、`darwin-2.log`、`nondarwin-1.log`、`oem.log`，
并逐条打印 `PASS/FAIL`。交付版本（2026-12-25）的期望结果：

```
darwin (PL1-25W + PL2-35W, 2 batches, rc=[0, 0]): 42/42 passed
non-darwin (1 batches, rc=[0]): 3/3 passed
oem load: rc=0, ACPI: 17 ACPI AML tables successfully acquired and loaded
oem namespace check: no AE_ALREADY_EXISTS / collisions involving ZTHM, ZTH2, ThermL1, ThermL2
RESULT: ALL PASS
```

（`matrix.out` 就是这次运行的完整输出；退出码 0 = ALL PASS，1 = 有失败。）

### 两个 acpiexec 的坑（运行器里已处理）

- `acpiexec -b "<批处理串>"` 单条批处理串上限 **1023 字符**（超了会报
  `The length of command line (1566) exceeded maximum (1023)` 且 0 条结果）。运行器把
  Darwin 的 42 条切成 2 批（每批 ≤ 900 字符），非 Darwin 1 批。
- 批处理里 `Execute \TINI 0xC8 1 0x1FDB 3` 传 4 个参数（`TINI`/`TP2I` 都是 4 参）；
  方法名必须 ≤ 4 个字符，否则 iasl 直接报语法错误。

### 重编 harness.aml（可选）

```bash
iasl -ve harness.dsl     # -> harness.aml 549 B，0 Errors, 0 Warnings, 1 Remark, 2 Optimizations
```

1 条 Remark 与 2 条 Optimization 是 iasl 对测试用辅助表的提示（`-ve` 不打印文本；不影响产物），
产物与本目录的 `harness.aml` 逐字节相同（SHA-256 `764bd9e8…`）。`SSDT-PL1.aml`/`SSDT-PL2.aml`
的重编见 `..\SSDT-PL1-源码\README.md`、`..\SSDT-PL2-源码\README.md`。

## 测试矩阵（对交付的 25 W PL1 + 35 W PL2；`run_matrix.py` 顶部是唯一的数据源）

PL1（20 条，期望值 `{PPL1, PL1E, CLP1}`，目标 = `25 << n`，上界 = `0x177 << n` = 375 W）：

| 组 | 覆盖 |
|---|---|
| n=3（1/8 W，本机典型） | 35 W→25 W（`0x118→0xC8`+1,1）、等于 25 W（补写 1,1）、12 W 跳过、0→25 W、`0x7FFF` 跳过、375 W 边界→25 W、`0xBB9` 超界跳过、MHEN=0 跳过、MHBR=0 跳过 |
| 单位指数 n | n=2 70 W→`0x64`、n=2 20 W 跳过；n=1 50 W→`0x32`；n=4 35 W→`0x190`、n=5 40 W→`0x320`、n=6 64 W→`0x640` |
| 非法 n | n=0、n=7、n=15 全部跳过 |
| n=4 边界 | `0x1770`（375 W@n=4）→`0x190`；`0x1771` 跳过 |

PL2（21 条，期望值 `{PL2 dword}`，TW=0x2E 即 `0x5C0000`；目标 = `35 << n`，置位
`0x00018000` = enable|clamp）：

| 组 | 覆盖 |
|---|---|
| n=3 基本 | 64 W→`0x5D8118`、等于 35 W→补 clamp、已 clamp 不变、limit 0→35 W |
| n=3 守卫 | 12 W 跳过、`0x7FFF` 跳过、375 W 边界→35 W、`0xBB9` 超界跳过、lock bit31=1（64 W 与 limit 0 两种）跳过、MHEN=0、MHBR=0、n=0、n=7 跳过 |
| 其它 n | n=2→`0x5D808C`、n=4→`0x5D8230`、n=1→`0x5D8046`、n=6→`0x5D88C0`、n=4 边界 `0x1770`→`0x5D8230` |
| 时间窗保留 | TW=0x7F（`0xFE0000`）→`0xFF8118`（高 16 位原样保留）；TW=0 →`0x18118` |

另 1 条 `TSTA`：Darwin 下 `{0xF, 0xF}`；非 Darwin 批（不装 Darwin）3 条：PL1/PL2 均不动、
`TSTA` 返回 `{0x0, 0x0}`。

OEM 命名空间检查：把 `..\ACPI-全表\` 的 16 张 OEM 表 + `SSDT-PL1.aml` + `SSDT-PL2.aml` +
`harness.aml` 一起加载（`Osi Install Darwin; Execute \TSTA`），检查无 `AE_ALREADY_EXISTS`/
`AE_NAME_COLLISION`/`AE_OWNER_ID_LIMIT`，且日志里没有涉及 `ZTHM/ZTH2/ThermL/ZPSS/ZPLR`
的解析错误；`ACPI: 17 ACPI AML tables successfully acquired and loaded`，其中
`ThermL1`/`ThermL2` 两张自编表以 `ZPSS` 正常列出。对照组：只加载 16 张 OEM 表时
`\_SB.PC00.LPCB.H_EC` 等 OEM 自身缺失的 External 会有 `AE_NOT_FOUND` 噪声（OEM 表之间
互相引用、缺 H_EC 定义），这些噪声与本套件的表无关，运行器只匹配上面列出的冲突模式。

## 变体冒烟（2026-12-25 另测，非本矩阵的一部分）

用同样的 harness 对 11 个交付 AML 各跑一条典型用例（`TINI 0x118 1 0x1FDB 3` / `TP2I 0x5C8200 1 0x1FDB 3`）：
PL1 15/20/25/30/35 W 依次写入 `0x78/0xA0/0xC8/0xF0/0x118` 并置 `{1,1}`；PL2 25/30/35/40/45/50 W
依次写入 `0x5D80C8/0x5D80F0/0x5D8118/0x5D8140/0x5D8168/0x5D8190`。即每个变体写入的原始值与表名一致。

## 局限

矩阵验证的是 AML 的解释结果（字段初值→字段终值）与命名空间不冲突，不能替代真机验证：
真机上 `MHEN`/`MHBR`/`PWRU` 的实读值、macOS 是否执行设备级 `_INI`、以及固件/微码是否在
运行期回写 0x59A0/0x59A4，需要按 `..\README.md` §3 的命令上机确认。
