# SSDT-PL1 源码、生成器与离线测试

本目录是两套 EFI 里 `OC\ACPI\SSDT-PL1*.aml` 的完整可复现来源。面向使用者的说明见 `..\README.md`，回退见 `..\..\回退备份-20261225-温控\说明.md`。

## 文件

| 文件 | 说明 | 大小 | SHA-256 |
|---|---|---|---|
| `make_pl1.py` | 生成器（模板 + 瓦数列表） | 3,159 B | `de884801af27f0bd19c1fad7ccbf79dd3778d710f6ba2eba9f7f01da553d2867` |
| `SSDT-PL1-15W.dsl` | 15 W（`0x78`） | 2,622 B | `dcd5795a3f7658e770d0f9699e0c956188b28d6b6a6edcab1a9edb50d595fb02` |
| `SSDT-PL1-20W.dsl` | 20 W（`0xA0`） | 2,622 B | `d1276d9bd60de4a8551321e5b37957383ccff5f42e39663134078a5efee11f96` |
| `SSDT-PL1-25W.dsl` | 25 W（`0xC8`，= EFI 里的 `SSDT-PL1.aml`） | 2,622 B | `772de80c21d05dc20f5f893119569a103616f4f9547170e26a6422239eed467a` |
| `SSDT-PL1-30W.dsl` | 30 W（`0xF0`） | 2,622 B | `3a52f53e9db8351a2af92ab9264a6c4eb57302f1dc004cc867cab96d37d9ecad` |
| `SSDT-PL1-35W.dsl` | 35 W（`0x118`） | 2,625 B | `2f6573ca5d870c8310ae26f07272298fe659162023bfc44f612e08f690655090` |
| `test/harness.dsl` | acpiexec 离线测试用辅助表（不进 EFI） | 1,069 B | `a532bee005ff820b31bd21c06ae0c1d4ae04097d4bdf7eed66285e74f4719a22` |
| `test/harness.aml` | `test/harness.dsl` 的编译产物（仅 acpiexec 用，不进 EFI；可用 `iasl -ve` 复现） | 254 B | `b7fbd6b675e92bc24aaa650bd50d8a54ce710bdc0c827de7de9fb924a41347eb` |

全部为 LF 行尾、ASCII/UTF-8 无 BOM。`.dsl` 里的长注释不参与编译，修改注释后重新编译得到的 AML 与交付的逐字节相同（已验证）。

## 重新生成 `.dsl`

```bash
python -I -X utf8 make_pl1.py <输出目录>
```

在 `<输出目录>` 写出 `SSDT-PL1-15W.dsl` … `SSDT-PL1-35W.dsl` 共 5 个文件（会覆盖同名文件）。要新增/修改瓦数：改 `main()` 里的 `(15, 20, 25, 30, 35)`；原始值 = 瓦数 × 8（1/8 W 单位，见 `..\README.md` §1）。注意模板里的下界是目标原始值（只降不抬）、上界固定 `0x0BB8`（375 W @ 1/8 W，超过视为不可信/被锁而跳过）。生成器保留 `%(w)d`/`%(raw)d`/`%(rawx)s` 三个占位符，若改注释请勿引入单独的 `%`。

## 编译（ACPICA `iasl` 20260408）

```bash
iasl -ve SSDT-PL1-25W.dsl      # -> SSDT-PL1-25W.aml (263 B)
cp SSDT-PL1-25W.aml SSDT-PL1.aml
```

5 个文件编译结果（与两套 EFI 的 `OC\ACPI\` 下的同名文件一致）：

| 输入 | 输出 AML | AML 大小 | AML SHA-256 |
|---|---|---|---|
| `SSDT-PL1-15W.dsl` | `SSDT-PL1-15W.aml` | 263 B | `2c3c1378e98ee876f6726c4397295523072ad6ce04c9eebfa9fd998bcc0e8c6b` |
| `SSDT-PL1-20W.dsl` | `SSDT-PL1-20W.aml` | 263 B | `8244b7bb1bee1050c4f013aef7c803b35f65c46ca49aa315a391f4a949f22c10` |
| `SSDT-PL1-25W.dsl` | `SSDT-PL1-25W.aml` | 263 B | `abb41eac00e389cf2f6ff701fac15b9dd5d2b99bedc876f7c714f337a849af4c` |
| `SSDT-PL1-30W.dsl` | `SSDT-PL1-30W.aml` | 263 B | `b3532df3e9624bec0260699375afbf0e7f84749fd4865102dcc59de019577af9` |
| `SSDT-PL1-35W.dsl` | `SSDT-PL1-35W.aml` | 265 B | `12d07db674d5a4dbef311c96dec3e552870f219e949b01feb5378b63e33760c9` |

`iasl` 20260408 来自 `https://github.com/open-acpica/acpica/releases/tag/20260408`（官方 ACPICA 发布，非本套件附带）。`iasl` 的 `-e`（外部表解析）检查：

```bash
# 用本机 OEM DSDT + SSDT-08 作为外部表，确认 5 个外部对象全部能解析
# 注意：iasl 的 -e 会把后面所有非选项参数都当成外部表，所以输入文件前必须再给一个选项（如 -ve）
iasl -e DSDT.aml SSDT-08.aml -ve SSDT-PL1-25W.dsl
```

期望 `Compilation successful. 0 Errors, 0 Warnings, 0 Remarks`（`DSDT.aml`/`SSDT-08.aml` 指 OEM 表 dump，见 `..\README.md` 第 5 节；本机 OEM DSDT 为 345,398 B）。5 个变体全部按此编译均 0 错误 0 警告 0 备注，输出 AML 的 SHA-256 与上表逐项一致（外部表不进入 AML，结果与单独编译相同）。外部对象：`\PPL1`、`\PL1E`、`\CLP1`、`\_SB.PC00.MHEN`、`\_SB.PC00.MHBR`（均为 DSDT 根作用域/`\_SB.PC00` 的字段单元）。

## 离线行为测试（`acpiexec` 20260408）

`test/harness.dsl` 是仅用于测试的辅助 SSDT：

- `TINI(Arg0=PPL1, Arg1=MHEN, Arg2=MHBR, Arg3=unused)`：写入初值、清 `PL1E/CLP1`、调用 `\_SB.ZTHM._INI()`，返回 `Package {\PPL1, \PL1E, \CLP1}`；
- `TNOW()`：只读回 `{PPL1, PL1E, CLP1}`。

复现步骤（在放有 `DSDT.aml`（OEM）、`SSDT-PL1.aml`、`harness.aml` 的目录里）：

```bash
iasl -ve test/harness.dsl                          # -> harness.aml（254 B，SHA-256 b7fbd6b675e92bc24aaa650bd50d8a54ce710bdc0c827de7de9fb924a41347eb；1 条 Remark = Arg3 未使用）
acpiexec -b "Osi Install Darwin; Execute \TINI 0x118 1 0x1FDB 0" DSDT.aml SSDT-PL1.aml harness.aml
acpiexec -b "Execute \TINI 0x118 1 0x1FDB 0" DSDT.aml SSDT-PL1.aml harness.aml      # 不安装 Darwin
```

（`TINI` 需要 4 个参数，最后一个是占位；`Execute \TINI 0x118 1 0x1FDB` 只给 3 个时 acpiexec 会提示 `Insufficient arguments`，结果仍按缺省 0 处理，但请按 4 个参数写。）

输出里的 `Evaluation of \TINI returned object ... [Package] Contains 3 Elements` 三个整数即 `{PPL1, PL1E, CLP1}`。完整测试矩阵（10 组初值/守卫组合）见 `..\README.md` §1「离线验证」。`acpiexec` 启动时关于 OEM 缺失符号（如 `\_SB.EPC._STA.EPCS`、`\_SB.PC00.XHCI.RHUB.HS14`）的 `AE_NOT_FOUND` 报错是 OEM 表本身在模拟环境里的已知噪声，与本表无关；测试中不要使用 `-b "Osi ..."` 以外的 OEM 方法调用。

## 设计要点回顾

- 命名：OEM ID `ZPSS`，Table ID `ThermL1`，设备 `\_SB.ZTHM`（`_HID "ZPSS0001"`）——自编命名，避免与缺失的 OEM SSDT 里可能存在的真实 `THRM` 设备冲突；`_OSI("Darwin")` 在 `ACPI→Add` 注入表里不会被 OC 的 `_OSI→XOSI` 补丁改写（该补丁只作用于固件表），`SSDT-XOSI` 正是依赖这一点。
- 仅一次写入：`\PPL1 = 目标原始值`（25 W 为 `0xC8`）、`\PL1E = 1`、`\CLP1 = 1`，在 `_INI` 里执行一次；不写 PL2（MCHBAR+0x59A4）、不写 MSR、不碰 EC/SMM。
- 守卫：`_OSI("Darwin")`、`MHEN==1`、`MHBR!=0`、`%(rawx)s <= 当前 \PPL1 <= 0x0BB8`。
