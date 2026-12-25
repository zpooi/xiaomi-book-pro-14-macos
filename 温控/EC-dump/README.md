# 温控\EC-dump —— 只读 EC RAM dump 的 UEFI 小工具（ecdump.efi）

2026-12-25 建立。本目录给「温控」的 EC 只读侦察提供一条**不需要 Linux Live U 盘**的路：
一个自写的 UEFI 小程序 `ecdump.efi`，在进系统之前把 ACPI EC 的 256 字节 RAM（0x00–0xFF）以
十六进制打印到屏幕。**只读**（只发 RD_EC 命令 0x80，绝不发 WR_EC 0x81）。

## 0. 它与温控 README 的关系（硬门槛不变）

- `..\README.md` §5.4/§5.5 的硬门槛：在「只读 EC RAM dump（0x00–0xFF，空闲/满载/Fn+K 前后
  各一份）」完成并核对寄存器语义之前，**不做任何 EC 写入 / SMI 调用**。
- §5.5 原来写的是 Linux Live U 盘 + `ec_sys write_support=0`。本目录是同目的的替代/补充工具
  （不需要 Linux），但**只做读**，范围也只有 0x00–0xFF（256 字节）。Linux `ec_sys` 法仍是
  「参考方法」，两者结果可互相印证。
- 拿到 dump **不等于**门槛解除：它只是「语义核对」这一步的原料。写 EC 仍然不做（§5.4 的
  fail-safe 例子：写错一个字节就可能触发 EC 保护，风扇锁 5000+ RPM 或 CPU 锁 0.8 GHz）。

## 1. 它做什么（安全边界）

- 只用 x86 的 `in`/`out` 指令访问端口 **0x66**（EC 状态/命令）与 **0x62**（EC 数据）。
  这两个端口来自 OEM ACPI 的 EC0 `_CRS`（SSDT-08 的 EC0；见 `..\ACPI-全表\`）。
- 只发一个 EC 命令：**RD_EC（0x80，读一个字节）**。绝不发 `WR_EC`（0x81），没有别的命令；
  不改 EC RAM、不写 SMI、不写 MSR、不改内存或 ACPI 对象、不装驱动、不联网。
- 每次等待都有上限（计数轮询 + `pause`），超时就打印 `?? ` 并继续下一个地址，不会死等。
- 运行方式：作为 UEFI 应用从 U 盘启动（`\EFI\BOOT\BOOTX64.EFI`）——固件调用入口，程序用
  SystemTable 里的 `ConOut` 打印、`ConIn` 等按键；打印完等按键退出（等按键也有上限，
  0x08000000 次轮询没人按就自己返回固件）。
- 每读一个字节的标准握手（ACPI EC 规范）：
  1. 读 0x66 的 status，等 bit1（IBF）= 0；
  2. 向 0x66 写命令 0x80（RD_EC）；
  3. 再等 IBF=0；
  4. 向 0x62 写地址（0x00–0xFF 的当前地址）；
  5. 等 status bit0（OBF）= 1；
  6. 从 0x62 读出数据。
  等待计数上限：IBF 阶段 0x40000 次、OBF 阶段 0x100000 次（每次带 `pause`，量级是几十到
  几百毫秒，对正常 EC 的应答绰绰有余）。
- 输出：清屏（ConOut→ClearScreen）→ 一行抬头
  `EC RAM dump 0x00-0xFF via ports 0x62/0x66 (RD_EC 0x80, read-only)`
  → 16 行（每行 `地址:` 加 16 个两位大写十六进制字节，如 `3C: 00 A5 .. ..`）
  → `Read-only dump done. Press any key to exit...`。

## 2. 文件

| 文件 | 大小 | SHA-256 | 说明 |
|---|---|---|---|
| `ecdump.efi` | 2,048 B | `8a26f2effc6c6062f75637017620d6046d82a7f681909c7361d52b85c35429c6` | 只读 EC dump 的 UEFI 应用（PE32+，x86-64，Subsystem 10）。不进任何 EFI 目录、不参与 OpenCore 引导 |
| `make_ecdump.py` | 13,895 B | `bdb062c3721fe45f50625745f6ba3978240e0c53f0735b42a6a4d40ff975096a` | 生成器：手写 x86-64 机器码 + 手工组装的 PE32+ 头（只用 Python 标准库） |
| `check_ecdump.py` | 4,198 B | `34ee754fe3eddd85fdff74b255060676ca4d8597cb979acce49df36e513a2b2e` | 结构检查（PE 头/节/重定位/字符串）；带第二个参数时导出 `.text` 的 Go `BYTE` 流做反汇编交叉核对 |
| `ecdump-disasm.txt` | 6,610 B | `54536ecc6aee329b6853507213cd4bc4b539808173026f1574211846d5227140` | `go tool objdump` 对 `.text` 465 字节的解码（129 条指令，0 条非法）；文件头有地址换算与要点 |
| `make-ecdump-usb.ps1` | 4,994 B | `e93b65fc2d30f57c2777c495cd7e2070353ed9830292c2470dd3c982331d39e1` | 把 `ecdump.efi` 写到 FAT32 U 盘 `\EFI\BOOT\BOOTX64.EFI` 并校验（Windows PowerShell；纯 ASCII） |
| `README.md` | 本文件 | — | 说明（不在上面的校验表里） |

`ecdump.efi` 是本套件自己生成的代码（`make_ecdump.py`），不是下载的第三方二进制。

## 3. 怎么用

### 3.1 准备 U 盘

- 一个**闲置**的 U 盘；先备份内容。文件系统必须是 FAT32（在「此电脑」里右键 U 盘 → 格式化 →
  文件系统选 FAT32；容量大于 32 GB 的盘 Windows 不提供 FAT32 选项，可用 Rufus 或 DiskGenius）。
- **不要直接用你引导 OpenCore 的那个 U 盘**：它的 `\EFI\BOOT\BOOTX64.EFI` 是 OpenCore 的引导
  文件，覆盖了就不能引导 OpenCore。`make-ecdump-usb.ps1` 遇到已有 `BOOTX64.EFI` 会拒绝
  （除非加 `-Force`）。如果只有这一个 U 盘，见 §3.4。

### 3.2 用脚本写入（推荐）

```powershell
powershell -ExecutionPolicy Bypass -File "D:\Desktop\黑苹果\温控\EC-dump\make-ecdump-usb.ps1" -Drive K
```

`K` 换成资源管理器里看到的 U 盘盘符（写成 `K:` 也行）。脚本依次检查：不是系统盘、盘存在、
是可移动盘、是 FAT32、`ecdump.efi` 存在且 SHA-256 等于上表；若 `K:\EFI\BOOT\BOOTX64.EFI` 已
存在而没加 `-Force` 则拒绝（防止误盖 OpenCore U 盘）；最后复制为 `K:\EFI\BOOT\BOOTX64.EFI`
并重新算哈希确认。它**不**格式化、**不**删别的东西。

手动等价操作：在 FAT32 U 盘根目录建 `EFI\BOOT\`，把 `ecdump.efi` 复制进去、改名为
`BOOTX64.EFI`。（注意 Windows 默认隐藏扩展名，别做成 `BOOTX64.EFI.efi`。）

### 3.3 启动、拍照

1. 插 U 盘 → 重启 → 开机 logo 时按 **F12**（部分版本为 Fn+F12，见 `..\..\EFI-使用说明.md`）
   → 在启动菜单里选 **UEFI:** 开头的那个 U 盘项
   （不要选 Legacy/非 UEFI 项；这个固件菜单里的条目名以实际显示为准）。
   - 如果 Secure Boot 开着而提示签名/安全启动错误：进 BIOS 设置关掉 Secure Boot（用 OpenCore
     的指南本来也要求关）。
2. 屏幕清屏后出现 16 行十六进制：**拍照**（或抄下来），确认有没有 `?? `。
3. 按任意键退出，然后关机。

### 3.4 只有一个 U 盘（上面是 OpenCore）

1. 先备份：把 `K:\EFI\BOOT\BOOTX64.EFI` 重命名为 `BOOTX64.EFI.opencore`（在资源管理器里直接
   改名即可）。
2. 把 `ecdump.efi` 复制成 `K:\EFI\BOOT\BOOTX64.EFI`。
3. 启动 dump、拍照、退出。
4. **恢复**：删掉这个 `BOOTX64.EFI`，把 `BOOTX64.EFI.opencore` 改名回 `BOOTX64.EFI`。
   `\EFI\OC\` 等其它文件不要动。**做完一定要改回来**，否则该 U 盘不能引导 OpenCore。
   （`make-ecdump-usb.ps1 -Force` 是直接覆盖、不留备份，所以只有一个 U 盘时优先用这个手动改名法。）

### 3.5 采哪几份

对应 `..\README.md` §5.5 的三类：

- **(a) 空闲**：开机后不进任何系统，直接 F12 从 U 盘启动 → dump。
- **(b) 满载**：进 macOS（或 Windows）跑 4 线程满载 1 分钟 → **立刻重启**（不是关机；关机会让
  EC 掉电复位）→ F12 → dump。这是「跨重启的近似满载态」：EC RAM 里与负载相关的字节可能保留，
  也可能在重启时被 EC 自己刷新；以对比结果为准。
- **(c) Fn+K 前后**：进系统按一次 Fn+K 切模式（看 OSD / 听风扇）→ 重启 → dump；再按一次 →
  重启 → dump。

说明：`ecdump.efi` 只在「进系统前」运行，**不能**在系统运行中现场读 EC。要严格在负载中读数，
仍得用 Linux `ec_sys` 法。本工具抓的是每次开机时刻的 EC RAM 快照；三份对比仍有判断力——
若模式/负载相关的字节在重启后保留，会以差异字节的形式出现。

## 4. 把结果交回

把 16 行的照片发到对话里，或按行抄写（`00: .. ..` … `F0: .. ..`）。有 `?? ` 请说明位置。
拿到后我会对照：

- SSDT-08 的 ACPI EC 字段：`SCPM@0x90`、`TUBO@0x6A`、`WHKE@0x58` 等
  （`..\ACPI-全表\` 的 SSDT 反编译文本）；
- 旧机型线索：0x95 / 0x98 / 0x9B / 0x9D（未验证，见 `..\README.md` §5.4）；
- 三份 dump 之间的差异字节。

**在寄存器语义核对清楚之前，仍然不做任何 EC 写入 / SMI 调用**（硬门槛不变）。

## 5. 构建、校验与复现

- 构建：`python -I -X utf8 make_ecdump.py ecdump.efi`（Python 3.13，只用标准库）。生成器
  里是手写的 x86-64 机器码和手工组装的 PE32+ 头：文件对齐 0x200、节对齐 0x1000，三节
  `.text`（vsize 0x1d1）/`.data`（0x12c）/`.reloc`（0xc），入口 RVA 0x1000，Subsystem 10
  （EFI Application），代码全部 RIP 相对、不需要实际重定位（`.reloc` 只有一条
  `IMAGE_REL_BASED_ABSOLUTE` 空块）。生成是确定性的（无时间戳/随机数），重跑得到同一份字节。
- 结构检查：`python -I -X utf8 check_ecdump.py ecdump.efi` → 期望 `ALL STRUCTURE CHECKS OK`。
  检查项：DOS/PE 签名、Machine 0x8664、3 节、PE32+、入口 0x1000 在 `.text` 内、各节
  文件/虚拟范围不越界不重叠、`.reloc` 数据目录与块结构、`.data` 里的 UTF-16LE 字符串
  （hexchars、抬头、`?? `、提示语）。
- 反汇编交叉核对：`python -I -X utf8 check_ecdump.py ecdump.efi t.s` 把 `.text` 的 465 字节
  写成 465 条 Go `BYTE` 流，再

  ```
  go tool asm -I "$(go env GOROOT)/pkg/include" -o t.o t.s
  go tool objdump -s blob t.o
  ```

  → 129 行指令、0 条非法。交付时的完整输出存为 `ecdump-disasm.txt`（文件头有说明：
  对象地址 0x921 对应 `.text` 偏移 0，与 RVA 恒差 −0x6DF）。编码对照（与 Go 汇编器对同一
  指令的输出逐字节一致）：`41 ff 55 30` = `call [r13+0x30]`（ClearScreen）、
  `41 ff 55 08` = `call [r13+8]`（OutputString）、`ff 53 08` = `call [rbx+8]`
  （ReadKeyStroke）、`ec` = `in al, dx`、`ee` = `out dx, al`、`0f 82` = `jb/jc`。
- 交付前在本机（Windows）做过的验证：
  1. `check_ecdump.py ecdump.efi` → `ALL STRUCTURE CHECKS OK`；
  2. Go 反汇编 → 129 条指令全部是预期指令；所有 CALL/LEA 的相对目标逐一核对（print 0xa61、
     ecread 0xa74、各数据串与 keybuf/obuf 偏移、各行/列循环回跳地址）；等待计数值
     （0x40000、0x100000、0x8000000）核对；
  3. PE 头字段与 OpenCore 包里的 EDK2 构建 `OpenShell.efi` 对照（Machine 0x8664、
     Subsystem 10、节标志 0x60000020 / 0xC0000040 / 0x42000040、SubsystemVersion 0.0 等一致）；
  4. `make-ecdump-usb.ps1`：PowerShell 语法解析 0 错、文件纯 ASCII；对本机 C:（系统盘）、
     不存在的 Q:、非法盘符 123 三个分支都按预期拒绝（exit 1）。
- **没有做过的验证**：没有真机 UEFI 环境执行（构建环境没有虚拟机/没有 UEFI 模拟器），所以
  「真机能不能正常显示、EC 是否应答」要等第一次实跑。若失败，见 §6。

## 6. 失败时的排查

- **F12 菜单里没有这个 U 盘**：确认 U 盘是 FAT32 且路径为 `\EFI\BOOT\BOOTX64.EFI`
  （文件名不能是 `BOOTX64.EFI.efi`）。
- **选 U 盘后黑屏 / 直接回到菜单**：固件拒绝启动这个 PE。先确认 Secure Boot 已关（与 OpenCore
  的要求一致）；仍有问题就把现象告诉我。
- **清了屏但一行都没有**：ConOut 没输出，把现象告诉我。
- **整屏都是 `?? `**：EC 没有应答 RD_EC。可能：(1) Boot Manager 阶段 EC 被固件 SMI 接管；
  (2) 这台机器的 EC 不是标准 0x62/0x66 协议。(2) 的可能性很小（ACPI EC0 的 `_CRS` 就是
  0x62/0x66）。**不要**因此去试写操作；改用 Linux `ec_sys` 只读法或放弃这半边。
- **零星的 `?? `**：那些地址读取超时；照实记录位置。
- **等按键不退出**：约 1–2 分钟后会自己返回（等待上限 0x08000000 次轮询）。也可以
  Ctrl+Alt+Del 重启。
- **屏幕字符乱码**：英文都是 UTF-16LE 的 CHAR16 串，正常 ConOut 应能显示；若乱码请描述现象。

## 7. 变更记录

- 2026-12-25 建立：`ecdump.efi`（2,048 B）、`make_ecdump.py`、`check_ecdump.py`、
  `ecdump-disasm.txt`、`make-ecdump-usb.ps1`、本 README。起因：`..\README.md` §5.5 的只读
  EC RAM dump 需要 Linux Live U 盘；这轮在 Windows 上先做一条不需要 Linux 的只读替代路径。
