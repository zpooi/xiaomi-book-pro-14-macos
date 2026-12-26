# MX450（10DE:1F97）与 1401 / NullMoth 驱动“魔改”可行性研究

> 调研日期：2026-12-26。纯只读研究，**未修改任何 EFI / config.plist / kext，未运行 1401、install.sh、kmutil 或任何下载的二进制**。
> 适用对象：TIMI A34R（Xiaomi Book Pro 14 同平台 OEM，i7-11390H，Iris Xe `8086:9A49`，MX450 `10DE:1F97` 2 GB，eDP 2560×1600@120 Hz，目标 macOS Tahoe 26.7.5）。
>
> **📘 落地文件已生成（2026-12-26）**：本报告中的补丁已做成拿来即用的文件包，并另写了分阶段操作手册——
> - **详细上手教程**：`MX450-补丁与上手教程.md`（第 0–9 章：阶段 0–2、A–E 分支决策、离线编译与逐条验收、NMTrust 进阶、卸载与 FAQ）；
> - **补丁包**：`MX450-补丁包\`（含 `patches/0001-nvrmfb-headless-n0.patch`、`prepatched/nvrm-fb.cpp`、5 个 macOS 脚本与 `README.md`）；
> - **离线源码与固件**：`MX450-离线源码与固件\`（4 个离线归档 + `SHA256SUMS.txt` + `说明.txt`）。
> - 本报告 §3.4 / §4.3 / §6 已补充这些落地文件与本次复核修正的细节。

---

## 0. 一句话结论

1. **“MX450 不被 1401 认卡，所以要魔改驱动加设备 ID”这个前提不成立。** 你的 MX450（`1F97`）在 NullMoth 3.4.1 的安装器白名单、1401 的 GSP 型号表、kext 的 PCI class 匹配（`0302` 3D 控制器）和 NVIDIA 官方 GSP 固件里**本来就被支持**，**不需要改 ID、不需要改 Info.plist、也不需要因为“不认卡”去改源码或打二进制补丁**。
2. **唯一现实的目标**是：内屏和桌面继续由 Iris Xe（WhateverXe）驱动，让 MX450 作为一块**无显示输出（headless）的第二块 Metal 设备**，给显式选它的应用做渲染/计算。它**不能**接管内屏、**不能**实现 Windows 式的“按负载自动切 N 卡”、也没有 CUDA（macOS 下只有 Metal 计算路径）。
3. **真正卡住它的不是 MX450 的 ID，而是两件事：**
   - **第一关（打包/集合层，不是 GPU 代码）**：WhateverXe-Graphics 装进 `/Library/Extensions` 的 3 个 `AppleIntelTGL*` kext 与 NullMoth kext 在 macOS 26 上重建 AuxKC（辅助内核扩展集合）时如何共存（`#649`）。
     - **本次调研推翻了此前“`#649` 证明两套栈无法在同一 AuxKC 共存”的强判断**：`#649` 里失败的 `kmutil` 命令带了 **`-L`（`--no-system-collection`，排除 SystemKC）**，而 `AppleIntelTGL*` 依赖的 `AppleCentauriManager` → `AppleEmbeddedPCIE` 解析很可能正是因为 `-L` 排掉了 SystemKC 才失败；WhateverXe-Graphics 自己的官方脚本用的是 **`-B … -S …`（明确链接 BootKC 和 SystemKC）+ `-r /Library/Extensions` + 全部 `-p`**。NullMoth 3.4.1 官方 `install.sh` 恰恰**也是 `-B $KB -S $KS`、不带 `-L`**，并在 3.3 加了 `kexts_lost` 防漏机制。
     - **因此 `#649` 不能当成“共载必败”的证据**；3.4.1 在 Tahoe 26.7.5 上直接跑官方安装流程**有机会直接共载成功**（但仍未经实测，`kexts_lost` 在丢 kext 时的重试若失败会安全 `die` 回滚 AuxKC）。
   - **第二关（headless 设备发布）**：即使共载成功、4 个 NullMoth kext 全部加载、`rm_init_adapter` 成功，MX450 也有可能像 `#800`、`#636` 那样报 **`heads 0 connectors 0`**，这时 3.4.1 原版代码存在**一处真实的源码缺陷**（`kapiInit` 在 `n == 0` 时提前 `return false`），会导致**每次开机白等约 30 秒才放行 WindowServer、再多等约 60–160 秒才放出 N 卡 Metal**，并在“桌面稳定满 45 秒前被硬重启 2 次”时触发 boot guard 自锁或自动回滚。
     - **这才是“魔改”真正有价值、且改动极小的地方**：只需在 `NVRMFB` 一个 kext 的 `nvrm-fb.cpp` 里改一个 `n == 0` 分支（约 10 行，见 §3.4），修好后**只需重编 `NVRMFB.kext` 这一个文件**（`NVRM`、`NVAccel`、`NVRMAGDC` 和 Metal 插件全部保持官方原版，且编译 `NVRMFB` 不需要预编译 NVIDIA OGKM），即可把 WindowServer 放行提前约 30 秒、让核显桌面就绪后 2 秒内放出 N 卡 Metal，并在内核枚举瞬间就清掉启动计数器（不必等用户态 45 秒守护进程兜底）。
4. **完全不需要魔改的方向（别浪费时间/别踩坑）**：
   - 改 `IOPCIPrimaryMatch` / 加 `1F97`：已经支持。
   - `nmhybrid=1..4`（让 N 卡合成桌面再拷到内屏）：官方写明**从未在任何混合显卡笔记本上真机运行过**；HP ProBook 440 G8（同样 `9A49`+`1F97`）实测 panic；`#649` 实测冻结/死锁；且 3.4.1 包里附带的 `NMIntelFB.kext` 仍是**有 panic bug 的 2.9 旧二进制**（本次已核对 SHA-256 与 `#649` 崩溃报告中的完全一致）。
   - `nvfbigpu=1`（代理显示头）：要求固件 GOP 帧缓冲还在接管内屏；内屏已经被 WhateverXe 接管时不适用，且代理刷新率有已知 bug。
   - 闭源二进制魔改（直接 hex 改 kext 不加签名/CDHash）：会同时撞上 AMFI 库校验、`NMTrust` 白名单 CDHash 失效和 kext 依赖签名校验，**不可行也不必要**，因为有完整源码（GPL-3.0 / PolyForm）。

---

## 1. 已经“开箱支持”的部分（不需要魔改）

| 项目 | 本机实测/事实 | NullMoth 3.4.1 / 1401 源码证据 | 结论 |
|---|---|---|---|
| PCI 设备 ID | `10DE:1F97`（MX450） | `install.sh` 的 `SUPPORTED_IDS` 明确列出 `1F95 1F96 1F97 1F98 1F99 1F9C`（共 251 个 ID，来自 NVIDIA `open-gpu-kernel-modules` tag `620.70.06`） | 已在白名单 |
| PCI 设备类别 | class `0302`（3D 控制器，`CC_030200`） | 4 个 kext 的 `Info.plist` 都是 `IOPCIPrimaryMatch = 0x000010de&0x0000ffff` + `IOPCIClassMatch = 0x03000000&0xff000000`；`NVRM::probe`（`NVRM.cpp:743`）调 NVIDIA RM 的 `rm_is_supported_pci_device()`；`NVAccel::probe`（`nvrm-accel.cpp:816`）明确接受 `sub == 0x00 \|\| sub == 0x02` | 不需要改 plist，也不要伪造 `class-code`（`#104` 证明伪造 `class-code=FFFFFFFF` 会让 `NVRM` 直接不 probe） |
| GSP 固件 | TU117M 属于 Turing | `package/fw_fetch.sh` 从 NVIDIA 官方 `NVIDIA-Linux-x86_64-620.70.06.run`（钉死 SHA-256 `29118e3a…`）提取未修改的 `gsp_tu10x.bin` 和 `ucodes_tu10x.bin` | 用 NVIDIA 原版 GSP，无需提取 Windows 驱动 |
| 芯片识别 | TU117 | `NVRM.cpp` 按 `arch == 0x160 && impl == 7` 识别 `"TU117"`；支持表 `docs/MAC-PARITY.md:139` 把 MX450 归为 Turing 档 | 官方知道这颗芯片 |
| 系统版本门槛 | macOS Tahoe 26.7.5 | `nvrm_kernel_supported()` 接受 `version_major == 24 \|\| 25`（Darwin 25 = macOS 26）；1401 `driver_os_ok` 接受 `15\|26` | 26.7.5 在内核门槛内 |
| OpenCore 屏蔽 | 路线一 `EFI` 有 `disable-gpu = 1`（无伪造 `class-code`）；`EFI-NullMoth` 已移除 `disable-gpu` | `EFI-NullMoth-使用说明.md`；`#104`；Lilu 1.7.2 `kern_devinfo.cpp` | 试 NullMoth 必须用移除了 `disable-gpu` 的路线二配置。注：`disable-gpu` 本身由 WhateverGreen 调 Lilu `processSwitchOff()` 执行关闭，NVRM 不读它；`#104` 里让 NVRM 静默失配的是伪装 `class-code=FFFFFFFF` |

**关于官方文档的“Turing Pending”与实测数据**：
- `docs/CARD-SUPPORT.md` 的 `Physical validation` 一栏标 `Pending` 是指**官方维护者自己没在实体 Turing 卡上跑过整套认证矩阵**（他们认证的是 RTX 5060）；`BASELINE-IDENTITY.json` 里的 `"macOS 26"`、`"only on macOS 15"` 字样是 1.x 时代遗留的过期元数据（3.3/3.4 CHANGELOG、1401 `driver_os_ok` 和 `#649`/`#800`/`#673` 都表明驱动实际在 macOS 26 上运行）。
- 官方 `docs/NVIDIA-SUPPORT.md` 的 1401 首登遥测（2026-11-01 起，衡量“Metal 默认设备落在 N 卡上的比例”）：
  - Turing GTX 16 **TU117（GTX 1650）**：macOS 15 为 **251/608（约 41%）**，macOS 26 为 **807/1663（约 49%）**——**是所有受支持卡里最低的一档**（对比 RTX 50 在 macOS 26 是 7475/7724，约 97%）。
  - 注意官方说明：在 iGPU+dGPU 双显卡机器上，“Metal 默认设备在 N 卡”只代表 macOS 把默认设备选成了 N 卡（无头模式下默认设备故意留给核显，所以这个比例在双显卡笔记本上天然偏低）；**官方也承认 TU117 的数字还没拆分单显卡与双显卡机器**。
  - 全仓库 issue/PR 标题与正文搜索 `MX450`、`1F97` 均为 **0 条**；只有社区独立仓库（见 §2）有 `1F97` 实测。

---

## 2. 社区里最接近本机的 4 个实机案例（成败原因拆解）

### 2.1 `#649`（最接近本机的成功案例）
- 链接：https://github.com/nullmoth/nvidia-macos-driver/issues/649
- 硬件：Lenovo IdeaPad Gaming 3 15IHU6，i5-11320H（Tiger Lake-H35），核显 **Iris Xe `8086:9A49`**（与本机完全相同），独显 **GTX 1650 `10DE:1F9D`（TU117）**，无 MUX，内屏和 HDMI 都接核显（HDMI 实测插线 N 卡 0 响应）。
- 系统：macOS **26.7.3**（25G342），NullMoth **3.1**，SMBIOS `MacBookPro16,2`，SIP `0x0A43`。
- **成功的部分**：4 个 NullMoth kext 全部加载，`system_profiler SPDisplaysDataType` 显示：
  - `NVIDIA GeForce GTX 1650 — Metal Support: Metal 4`
  - `Intel Iris Xe Graphics (0x9a49) — Main Display, 1920x1080 internal`
  - 桌面留在 Iris Xe，GTX 1650 是第二块 Metal 设备。
- **他遇到的集合问题与真正原因（本次关键纠正）**：
  - 他说官方安装器重建 AuxKC 后只剩 `NVRM` 一个，另外 3 个 kext 没进集合（在 3.1 上遇到）。
  - 他手动尝试把 `AppleIntelTGLCompat`、`AppleIntelTGLGraphics`、`AppleIntelTGLGraphicsFramebuffer` 一起放进集合时，用了：
    ```sh
    kmutil create -n aux -a x86_64 -z -x -L --kdk /Library/Developer/KDKs/KDK_26.7.3_25G342.kdk \
      -p ...（列出 4 个 NullMoth + 3 个 AppleIntelTGL） \
      -B /System/Library/KernelCollections/BootKernelExtensions.kc \
      -A /Library/KernelCollections/AuxiliaryKernelExtensions.kc --compress
    ```
  - 结果报错：`Unable to resolve dependencies: 'com.apple.driver.AppleCentauriManager' names a dependency on 'com.apple.driver.AppleEmbeddedPCIE', which was not found.`
  - **为什么这条命令会失败**（对照 `kmutil(8)` man page 与官方脚本）：
    1. **`-L` = `--no-system-collection`**（man page 原文：`If building an auxiliary collection, don't look for or generate a system kext collection`）。这条命令**既传了 `-L` 又完全没传 `-S`**，等于把 SystemKC 排除在依赖解析之外。`AppleCentauriManager` / `AppleEmbeddedPCIE` 属于系统侧 PCI/Thunderbolt 相关驱动，当依赖需要回到 SystemKC 查找时，`-L` 下自然解析不到。
    2. **`-x` = `--explicit-only`**（`Only consider the bundle identifiers and paths explicitly specified, along with their dependencies`），用它重建 AuxKC 会**丢掉所有没列出的第三方 kext**（其他驱动、Wi-Fi、声卡等）。
    3. 他用了 `--kdk ...`（说明他机器上装了匹配 KDK），而官方脚本根本不依赖 KDK，用 `--allow-missing-kdk`。
  - **对照两个“在 Tahoe 上正常工作的官方脚本”**：
    - **WhateverXe-Graphics 官方 `tools/auxkc.sh`**（在 Tahoe 26.7 上给无数 Tiger Lake 机器装 `AppleIntelTGL*`）：
      ```sh
      kmutil create -n aux -x -z -V release -r /Library/Extensions --allow-missing-kdk \
        -p /Library/Extensions/<每一个>.kext ... \
        -B /System/Library/KernelCollections/BootKernelExtensions.kc \
        -S /System/Library/KernelCollections/SystemKernelExtensions.kc \
        -A "$work/AuxiliaryKernelExtensions.kc" --no-authentication
      ```
      注意：**没有 `-L`**，有 `-S`，有 `-r`，显式 `-p` 每一个 kext。
    - **NullMoth 3.4.1 官方 `install.sh`**（第 23–25、436、644、652–660 行）：
      - `KARG=(--allow-missing-kdk)`，传 `-B $KB -S $KS`，**不带 `-L`**；
      - 测试集合（第 428 行）：把 `/Library/Extensions` 下除 NullMoth 外的**所有第三方 kext**（包括 `AppleIntelTGL*`）拷到 `$T/repo`，与 4 个 NullMoth kext 一起用 `--repository "$T/repo" -B $KB -S $KS` 建测试集合，然后检查 4 个 `com.nullmoth.*` 都在里面；
      - 实装集合（第 644 行起）：`--repository "$EXT" -B $KB -S $KS` 构建，随后跑 `kexts_lost "$KC" "$INS"`（3.3 新增）检查旧 AuxKC 里的 kext（包括 `com.apple.*` 标识的 `AppleIntelTGL*`）有没有漏掉；漏了就用 `-p` 把 `$EXT` 全部显式列出重试；如果 `com.apple.*` 的 kext 还是丢了，就 `die` **“the new kernel collection would leave out …, another graphics driver this Mac loads now; nothing was published”**，并在 `die` 触发的回滚里恢复旧 AuxKC。
  - **结论修正**：`#649` **没有证明** WhateverXe-Graphics 和 NullMoth 在 Tahoe 26.7 上不能共载到同一 AuxKC。它只证明了**“`-x -L`（排掉 SystemKC）+ 显式 `-p`”这条特定命令**无法解析依赖。NullMoth 3.4.1 官方安装器用的参数和 WhateverXe-Graphics 官方脚本一致（`-B` + `-S` + 不带 `-L`），所以**在本机 26.7.5 上直接跑官方安装器（先做 `CHECK=1`）有较大机会通过集合关**。唯一前提是本机已有的 `AppleIntelTGL*` 原本就是靠 WhateverXe-Graphics 官方脚本正常装进当前 AuxKC 的（可用 `kmutil inspect -a x86_64 -A /Library/KernelCollections/AuxiliaryKernelExtensions.kc | grep -i TGL` 在 macOS 里先确认）。

### 2.2 HP ProBook 440 G8（同为 `9A49` + `1F97`）——失败原因可解释，不是 MX450 的“死刑”
- 仓库：https://github.com/xieqingyu-china/HP-ProBook-440-G8-1401-MX450-EFI
- 硬件：i5-1135G7（Tiger Lake-UP3），核显 `8086:9A49`，独显 **MX450 2 GB `10DE:1F97`**。PCI 路径 `PciRoot(0x0)/Pci(0x6,0x0)/Pci(0x0,0x0)`（**与本机 MX450 的 ACPI 路径完全相同**）。
- 系统与栈：macOS **15.8.3**，NullMoth **3.0**（2026-12-02 测试，比 3.4.1 早很多），WhateverXe 0.8.3，SMBIOS `MacBookPro16,2`。
- 结果：4 个 kext 加载，`heads 0x0`，**NVIDIA Metal 不可用**，HDMI 不亮，`nvfbigpu=1` 无效，`nmhybrid=1` panic。
- **为什么它失败（读它的 `config.plist` + 驱动源码得出）**：
  1. 它的 `config.plist` 里有 `Kernel → Block → com.apple.iokit.IONDRVSupport, Strategy = Exclude`，**屏蔽了 `IONDRVSupport`**。而 `#135`（同为 Tiger Lake muxless）实测屏蔽 `IONDRVSupport` 后，**内屏只能卡在开机进度条，系统里一个 Intel framebuffer 都没有**（只有 `NVRMNVDAFramebuffer`）。
  2. 驱动源码 `nvrm-accel.cpp` 的 `headlessDisplayOwner()` 明确判断：找到的非 N 卡 `IOFramebuffer` 所在的 GPU 必须**挂着一个带 `MetalPluginName` 的加速器**（`gpuHasMetalAccelerator()`），否则 `*other` 被置回 `false`（注释原话：不能把不能给 WindowServer 提供 Metal 设备的固件帧缓冲当成桌面 GPU）。
  3. 接着 `headlessCheck()` 看到 `!other`（没有合格的另一块 GPU 在显示桌面），就**故意保留 `MetalPluginName` 不下发**，日志写 `MetalPluginName stays withheld so WindowServer starts on the firmware framebuffer`。所以它永远 `heads 0x0` 且没有 N 卡 Metal 设备！
  4. 它用 WhateverXe 0.8.3 + 0.4.x（较旧），且加 `nvfbigpu=1`（代理显示头要求读固件 console，而它的内屏已被显卡驱动接管/格式不符）。
- **对本机的意义**：
  - 我们的 `EFI-NullMoth` **没有屏蔽 `IONDRVSupport`**（`Kernel.Block` 为空），并且目标是让 WhateverXe 0.9.0 + Graphics 0.4.6 把内屏驱动成带 Metal 加速器的 `AppleIntelFramebuffer`（或者万一 `IONDRVSupport` 抢占失败，也有纯固件帧缓冲兜底）。只要核显 framebuffer 正常提供 Metal，`headlessDisplayOwner()` 就返回 `other = true`。
  - 注意：**核显本身必须先有 Metal**（WhateverXe 正常加速内屏）。如果本机 26.7.5 上 WhateverXe 只有显示没有 Metal（“7 MB VRAM / stub IOAccelerator”状态），`gpuHasMetalAccelerator()` 会返回 `false`，N 卡无头 Metal 同样不会放出来！

### 2.3 `#800`（2026-12-20，NullMoth **3.4.1** 最新实机报告）——揭示了无头模式的“白等 160 秒 + 自锁”bug
- 链接：https://github.com/nullmoth/nvidia-macos-driver/issues/800（截至 2026-12-26 仍为 open，0 评论，`main` 分支（领先 3.4.1 共 60 个提交）**也未修复**）
- 硬件：i5-12450H + RTX 2050 Laptop（`10de:25a9`），内屏在 Intel UHD（`46a3`），无 MUX，macOS 15.8.1，NullMoth **3.4.1**。
- 现象：每次开机到登录窗口约 **97 秒**（到解锁约 116 秒）；**进系统后桌面正常，RTX 2050 能作为 headless Metal 设备工作**。
- 内核日志时间线（关键）：
  - `NVRM-fb: device: heads 0 connectors 0`
  - 4 个 NVRMFB nub 全部 `getDisplays: none` → `kapiInit failed -- refusing to start`
  - `auto-go: heads published mask 0x0 (0 of nvfbheads 4) after 20 s`
  - `auto-go: accelerator level 1 NEVER took after 11 tries - not arming further`（又耗 11 秒）
  - `auto-go: boot hold RELEASED (display PARTIAL)`（约 82 秒时才放行 WindowServer）
  - `NVAccel: headless check: no NVIDIA display head, another GPU shows the desktop after 62 s -- MetalPluginName restored WITHOUT arming`（再等 62 秒才放出 MetalPluginName）
  - 最终 `debug.nvaccel_headless: 1`，`nvrm-display = "heads 0x0 accel 0 agdc -99 k5 -99 iop -99"`，**N 卡 Metal 可用，WindowServer 留在 AppleIntelFramebuffer**。
- **同仓库还存在的 TU117 相关失败模式**：
  - `#636`（MSI GF63，GTX 1650 Ti Max-Q TU117，macOS 26.7.3，驱动 3.0，无头）：`heads 0 connectors 0`、`kapiInit failed`，显卡初始化但无 Metal，维护者回复“Not fixed yet”。
  - `#76` / `#135`（MSI GF63，`1F9D` TU117，内屏 Intel `9A68`）：早期 `heads 0`；驱动 1.12/1.13 加入 headless 支持后，N 卡正确注册为 headless Metal 3，但因为屏蔽了 `IONDRVSupport` 且内屏没有 Intel framebuffer，内屏冻在开机进度条不动（WindowServer 在跑，外接/远程桌面正常）。
  - `#104`（Lenovo，`1F99` TU117M，4 GB，BAR1 256 MB，macOS 15.7.4）：N 卡接 HDMI 外屏点亮 2560×1440@144Hz + Metal 3；BAR1 因为卡本身最大只支持 256 MB（`sizes supported mask` 上限 256 MB）而无法放大（`not placed`），`go(2)` 前等待 10 秒 settle。这条证明：**GTX 16 / TU117 系列卡硬件层面 BAR1 上限就是 256 MB**（MX450 大概率同样如此），但 256 MB BAR1 并不妨碍 N 卡做计算/Metal 设备。
  - `#170`（XPS 15 7590，GTX 1650 `1F91` TU117，Sequoia 15.8.1，1.14.7）：UHD 630 内屏 + GTX 1650 **同时是两个 Metal 设备，重复 Metal compute 测试全部结果正确**。注意：他们禁用了 `IONDRVSupport` 的 Block（即 `Exclude` 反而让内屏正常），并且 Windows 下原本正常的彩色花屏在加上这条 Block 后消失（不同机器 `IONDRVSupport` 表现相反，需要以实测为准）。
  - `#494`（RTX 3080 Ti + WhateverXe 0.7.0 / Graphics 0.4.0，macOS 26.7.2）：两块 GPU 都枚举为 Metal 设备，各自跑 1024 次 Metal 计算零错误。注意官方回复“Not supported yet”（指官方不做双 GPU 支持保证）。他们还报告 Graphics 装完后 `system_profiler` 里两块卡都显示 Metal 2，但直接查 Metal API（feature family）N 卡仍是 Metal 3 特性集——**别只凭“关于本机”里写的 Metal 数字判断能否算题，要用 `MTLCopyAllDevices` 和实际计算测试验证**。

### 2.4 其他持续存在的短板（即使成功加载也要面对）
- **小 BAR1 内存预算与分配器未根治**：
  - `#169`：TU117（4 GB 显存）在 256 MB BAR1 下，桌面合成表面要占 BAR1 里的 **192 MB 预算**（`nvrmfb_vram_budget_bytes = 201,326,592`），用一段时间后出现 `REFUSED — BAR1 budget spent`、`mapMemory(KERNEL) failed` 和闪屏/黑帧。维护者在 2026-12-03 回复：**“allocator itself is not fixed yet”**，3.1 起只是增加日志；2026-12-21 仍有用户确认 3.4.1 下问题仍在（关联 `#767`、`#792`、`#801`）。
  - 缓解：无头模式下 WindowServer 留在核显，不占用 N 卡的 BAR1 scanout 预算（`#800` 实测桌面正常）；不要试图让 N 卡开桌面/翻转。
- **启动延时与 BAR1 放置**：
  - 3.4.1 源码 `nvrm_startup_policy.h` 中 `nvrmAutoGoSettleMs`：`ms = bar1Placed ? (turing ? 10000u : 500u) : 100000u; if (haveArg) ms = argMs;`。
  - **即：只要 boot-args 里写了 `nvrmsettle=10000`，无论 BAR1 有没有放置成功，settle 都是 10 秒而不是 100 秒**（修正 `#54` 时期旧驱动的“100 秒覆盖 bug”）。本机 `EFI-NullMoth` 已带 `nvrmsettle=10000`。
  - 但注意 `#803`（XPS 15 9500，GTX 1650 Ti，`BAR1 stuck at 256 MB`，手动开了 BIOS Resizable BAR 也没用，因为**卡硬件 ReBAR 支持掩码上限就是 256 MB**）：日志 `the card offers no larger size and the console is not inside it - not placing`。在 3.4.1 里 `nvrmsettle=10000` 已经把这段压缩到 10 秒，真正拖慢的是后面 `#800` 的 **20 秒等头 + 11 秒尝试 arm + 62 秒无头检查**。
- **MX450 只有 2 GB 显存（比所有已报成功的 TU117 4 GB 卡少一半）**：
  - `plugin/nvmtl_vk.c` 里 `NVMTL_VRAM_HEADROOM_MB` 默认 1024 MB，但 3.4.1 包内 `nvrm610.conf` 设为 `256`，且有 `nvmtl_vk_headroom_eff()` 自动钳制（测量模式下最多保留 `bud/9` 余量的一半），不会因为 256 MB 保留值把 2 GB 卡锁死；`nvrm610.conf` 还设了 `NVMTL_VRAM_WS_NONIMAGE_MB=0`。
  - `nvmtl_vk_ws_reserve()` 默认按卡显存的 **29%** 预留内部预算（2 GB 卡约 590 MB 预留，给应用建议的工作集约 1.4 GB）。
  - 后果：**能跑轻量 Metal compute、Blender/小模型测试、OpenGL/Metal 测试，但别指望跑 8B 本地大模型（`Hackintosh-cuda` Qwen3-8B Q4 权重就要 ~5 GB，2 GB 显存放不下）或大型 3A 游戏**。LLM 最多考虑 1B–1.5B Q4 小模型，且还要跨过 CUDA/显存限制（见下）。
- **没有 CUDA，也没有 Tensor Core / RT Core / AV1 硬解**：
  - `docs/WINDOWS-PARITY.md:47`：**CUDA blocked**（NVIDIA 闭源 `libcuda` 许可禁止修改/反汇编，NVK 也没有开放 CUDA runtime）；开放路线是 Metal 计算（`plugin/` 把 Metal AIR 经 Rust 翻译器转成 SPIR-V，再走 Mesa NVK/NAK 编译器到 GPU）和 Vulkan compute。包里的 `Hackintosh-cuda` 是 GeekAudio 把 llama.cpp 的 CUDA 后端映射到 NVK 的封装，不是原生 CUDA。
  - `docs/MAC-PARITY.md:139`：MX450 属于 “Turing without RT cores”，标为 **M1 级别对齐**（无硬件光追、无 AV1 解码、无 DLSS Tensor Core 路径；DLSS 4 转换对无 Tensor Core 卡不可用）。
  - 性能预期：MX450 2 GB 大约是桌面 GTX 1650 的一半不到（且显存减半），做通用 Metal 计算未必比 i7-11390H 的 Iris Xe 96EU 快很多，部分场景甚至受驱动翻译开销和小 BAR1 传输拖累。**它的价值更多是“验证这块 N 卡能不能在 macOS 里动起来并跑通 Metal compute”，而不是性能飞跃。**
- **功耗与睡眠/唤醒**：
  - **RTD3 空闲断电在 muxless 笔记本上目前不可靠**：`#672`（含 2026-12-22 在 **3.4.1 / macOS 26.7.4** 的实测）显示，N 卡成为 Metal 设备后，`Dock`、`Finder`、`loginwindow`、`Spotlight` 等系统进程都会打开 `NVAccel` 的 user client（即使没有 GPU channel），导致客户端计数不归零，RTD3 永不触发；手动 `_OFF` 还可能报 `0xe00002c2` 失败。结果可能是 **N 卡一直通电发热（Windows 下空闲 56°C，macOS 下可能更高），续航和键盘温度变差**。
  - **睡眠/唤醒易坏**：`#159`（GTX 1650 TU117 笔记本在 Tahoe 睡眠唤醒后 N 卡失效、Geekbench/Minecraft 卡死、系统假死）官方 12 月回复仍为 **“Not fixed yet”**。在 N 卡修好睡眠前，日常使用可能要禁用睡眠或接受睡眠后 N 卡掉线/重启恢复。

---

## 3. 真正值得“魔改”的源码级问题（按优先级与证据）

下面这处改动针对“NVKMS 枚举成功但 0 个显示句柄（`n == 0`）的 muxless 独显被正确识别为 headless Metal 设备”，**不碰 RM、不碰 GSP、不碰显示时序、不改 ABI 头文件**，只改 `NVRMFB.kext` 一个文件里的几行 C++。

### 3.1 缺陷根因：`kapiInit` 在 `n == 0`（0 个显示句柄）时提前 `return false`，跳过了 `connected-displays` 写入和 `fbGuardCleared`
- **位置**：`kexts/NVRMFB/fb/nvrm-fb.cpp`，`NVRMNVDAFramebuffer::kapiInit()`：
  - **v3.4.1 tag（`f2ca179b`）精确行号**：第 **1300–1302** 行（main `9b26f25` 在 1322–1324 行，文本相同）：
    ```cpp
    if (gNDpy < 0) {
        NvU32 n = 0; NvKmsKapiDisplay handles[NVKMS_KAPI_MAX_CONNECTORS * 2];
        if (!fKms->getDisplays(fDev, &n, NULL) || n == 0) { FBLOG("getDisplays: none"); return false; }
    ```
  - 正常情况下后面第 **1332** 行（v3.4.1）才会把结果写到 provider（`NVRMDisplay` nub）上：
    ```cpp
    if (getProvider()) getProvider()->setProperty("connected-displays", (unsigned long long)gNDpy, 32);
    ```
  - 第 **1343** 行才有清启动计数的调用：
    ```cpp
    if (n > 0 && gNDpy == 0) fbGuardCleared("NVKMS lists this card's connectors and none has a display");
    ```
    注意作者只处理了 `n > 0 && gNDpy == 0`（“有连接器句柄但没接显示器”），漏掉了 `n == 0`（NVKMS 直接列出 0 个显示句柄）的情况。而在笔记本无头独显（`#800`、`#636`）上，`ri->numConnectors` 与 `getDisplays` 返回的都是 **0**。

### 3.2 这一行 `return false` 引发的三重连锁后果（逐行对照源码）
1. **卡住 `NVRM` 的 boot hold，白等 20 秒等头 + 10 秒 arm 重试（共约 30 秒）**：
   - `NVRM` 在 `startGPU` 里把 `fBootHold = 1; adjustBusy(1)`（`NVRM.cpp:893`，占住 IOKit busy，使 WindowServer 的 `IOKitWaitQuiet` 阻塞等待）。
   - `go(2)` 成功后进入 `NVRM.cpp:1243` 的 20 秒等头循环。第 1260 行的提前退出条件是 `if (!mask && nvrmNoDisplayAnywhere()) break;`。
   - `nvrmNoDisplayAnywhere()`（`NVRM.cpp:1158`）遍历所有 `NVRMDisplay` 读 `connected-displays`，调用 `nvrmNoDisplayOnAnyConnector`（`nvrm_startup_policy.h:22`）。该纯函数要求 **`counts[i] < 0` 时立刻返回 false**（即任何一个 nub 没写 `connected-displays` 都不行，注释原话：`A nub that has not published is not evidence of an empty connector list`）。
   - 因为 `kapiInit` 在 1302 行提前返回，`#800` 实测 4 个 `NVRMDisplay` nub 上只有 `fb-index` 和 `gpu-id`，全都没有 `connected-displays` → `nvrmNoDisplayAnywhere()` 永远 false → 20 秒傻等满。
   - 接着 `nvrmReleaseBeforeArming`（`policy.h:56`：`return headMask == 0 && noDisplayAnywhere;`）也是 false，所以**不会执行 `earlyRelease`**（1271 行），而是先调 `nvrmArmDisplayStack`（1175 行：向 `debug.nvaccelfb` 写 1 并等 level 1，失败每秒重试一次，最多 10 次 + 最后 1 次日志共 11 次尝试 ≈ 10 秒），等它彻底失败（`#800` 的 `accelerator level 1 NEVER took after 11 tries`）后才在 1278 行 `releaseBootHold("display PARTIAL")` 放行 WindowServer。`#800` 日志里从 settle 结束到放行整整耗掉这 ~30 秒，与源码逐行吻合。
2. **让 `NVAccel` 的无头检查死等满 `fHeadlessDeadlineSec`（60 秒 + settle 秒数）才恢复 `MetalPluginName`**：
   - `NVAccel` 为了不让自己抢走 WindowServer，启动时会暂时把 `MetalPluginName` 撤下，并调度 `headlessCheck` 每 2 秒轮询（`nvrm-accel.cpp:456–548`）。
   - `fHeadlessDeadlineSec = nvrmHeadlessDeadlineSec(60, settleMs)`（`policy.h:11`）= **`60 + settle 秒数`**（settle 由 `nvrm-autogo-settle-ms` 属性读取）。
     - 若 `nvrmsettle=10000` 生效（settle = 10 s），deadline = **70 秒**（从 `armHeadlessCheck` 启动时刻起算）；
     - 若 `nvrmsettle` 没传，TU117 因 BAR1 未放置默认 settle = 100 s，deadline = **160 秒**。
   - `headlessCheck`（`nvrm-accel.cpp:564`）的提前恢复条件 `early = other && headlessNoDisplayHere()` 中，`headlessNoDisplayHere()`（464 行）要求**至少见到一个带 `connected-displays` 的 `NVRMDisplay` nub 且见到的全部为 0**。因为 4 个 nub 全都没这个属性，`headlessNoDisplayHere()` 永远 false → `early` 永远 false。
   - 结果：即使核显早已点亮桌面（`other == true`），也必须等到 60/70 秒 deadline 之后才在 584 行 `me->setProperty("MetalPluginName", me->fMetalPlugin)`。`#800` 里 `95.52 s` 才打出 `MetalPluginName restored WITHOUT arming`，就是这么来的。
3. **Boot Guard 在内核态不清零，只靠用户态 45 秒 LaunchDaemon 兜底 → “45 秒窗口内硬重启 2 次”会自锁或触发自动回滚**：
   - `nvrm_off.h`（`NVRM` 和 `NVRMFB` 都包含）定义：
     - NVRAM 变量 `nullmoth-nv-starts`，阈值 `NVRM_GUARD_LIMIT = 2`。
     - `nvrm_driver_off()`（第 62–75 行）：如果 `nullmoth-remove` 存在，或 **`nullmoth-nv-starts >= 2`**（通过 `nullmoth-guard-off-this-boot` 在当次开机内锁存），返回 `true`——`NVRM`、4 个 kext 的 `probe`/`start` 全都因此直接退出，效果完全等同于加了 `-nvoff`。
     - `nvrm_guard_count_start()`（85 行）：NVRM 启动时把 `nullmoth-nv-starts` 加 1，并立即用 `kIONVRAMSyncNowPropertyKey` 强制刷入 NVRAM（注释明确说是为了防 panic/硬重启丢计数，引用 `#529`）。
     - settle 等待 >5 秒时会调 `nvrm_guard_pause_for_wait` 暂时减 1，**但 settle 一结束、`go(2)` 之前（`NVRM.cpp:1216`）就调用 `nvrm_guard_resume_after_wait(cleared > 0)` 把计数加回去**，除非 `debug.nvrmfb_guard_cleared == 1`。
     - 内核态设置 `debug.nvrmfb_guard_cleared` 并调 `nvrm_guard_display_up`（删除 `nullmoth-nv-starts`、写入 `nullmoth-nv-ok = 1`）的唯一入口是 `NVRMFB` 的 `fbGuardCleared()`（`nvrm-fb.cpp:4792`）。全文只有 3 处调用它（v3.4.1 行号 1343、3341、3390）：1343 要求 `n > 0`；3341 要求 `nvfbigpu` 代理成功；3390 要求正常显示 scanout 就绪。而 `nvrm-accel.cpp:591–593` 注释明确说明：到达 headless deadline 恢复 `MetalPluginName` 时**故意不清 boot guard**。
   - **那官方是怎么防止无头笔记本被误关的？** 本次读完 `install.sh` 全文找到了答案——它不在内核里清，而是装了两个 LaunchDaemon 兜底（`install.sh:701–830`）：
     1. **`bootguard.sh`（`com.nullmoth.bootguard`，每次开机 `RunAtLoad`）**：等 `WindowServer` 进程连续存在 **45 秒**且这 45 秒内没有新的 `WindowServer*.ips` 崩溃/看门狗报告，就执行 `nvram -d nullmoth-nv-starts`、`nvram nullmoth-nv-ok=1`（第 792–793 行）。**`#800` 报告者能反复重启几十次而驱动不被关掉，靠的就是这个用户态守护进程**（只要每次进桌面后等够 45 秒再重启）。
     2. **`lastgood.sh`（`com.nullmoth.lastgood`，仅覆盖安装旧版时安装）**：每次开机检查 NVRAM——如果有 `nullmoth-nv-ok` 就自删退出；如果 `nullmoth-nv-starts` ≥ `02`（即前两次启动都没等到 45 秒桌面稳定标志），就把 `$BK` 备份的旧驱动和旧 AuxKC 恢复回去并 `shutdown -r now`（第 713–732 行）。
   - **风险窗口在哪里**：虽然正常等进桌面 45 秒不会被锁，但当你测试 MX450 遇到“黑屏/卡在登录前 97 秒/外接异常”时，**人很容易在 45 秒倒计时完成前强制关机或按 Reset**。只要连续 2 次这样硬重启（且 NVRAM 正常持久化）：
     - 第 3 次开机 `nvrm_driver_off()` 直接判定 `nullmoth-nv-starts >= 2` → 整套 NullMoth 驱动拒绝启动（日志表现像“驱动突然丢了”）；
     - 若是覆盖安装，`lastgood.sh` 还会把刚装的新驱动自动回滚成旧版并重启。
     补丁调用 `fbGuardCleared` 后，`go(2)` 一完成枚举（通常在开机后十几秒内）就内核态清掉计数并写入 `nullmoth-nv-ok`，**提前关闭这 45 秒脆弱窗口**。

### 3.3 为什么 `nvfbheads=0` 不能用来绕过
- `nvrm_display_publish`（`NVRM.cpp:122–124`）：`if (!PE_parse_boot_argn("nvfbheads", ...) || want < 1) want = 1;` —— `nvfbheads=0` 会被强制改回 `1`。
- 把 nub 全去掉（例如 `-nvfbheads` 或屏蔽 `NVRMFB`）也不行：`nvrmNoDisplayOnAnyConnector` 在 `n == 0` 时 `seen = false` 返回 `false`，`nvrmNoDisplayAnywhere()` 照样为 false；而 `headlessNoDisplayHere()` 也要求 `seen == true`。
- **所以正确的做法不是消灭 nub，而是让每个 `NVRMDisplay` nub 如实报告 `connected-displays = 0` 并清掉 guard。**

### 3.4 推荐补丁（只改 `NVRMFB` 一个文件，只需重编 `NVRMFB.kext`）

**文件**：`kexts/NVRMFB/fb/nvrm-fb.cpp`（基于 tag `v3.4.1`，第 1300–1302 行）

原代码：
```cpp
    if (gNDpy < 0) {
        NvU32 n = 0; NvKmsKapiDisplay handles[NVKMS_KAPI_MAX_CONNECTORS * 2];
        if (!fKms->getDisplays(fDev, &n, NULL) || n == 0) { FBLOG("getDisplays: none"); return false; }
```

改为：
```cpp
    if (gNDpy < 0) {
        NvU32 n = 0; NvKmsKapiDisplay handles[NVKMS_KAPI_MAX_CONNECTORS * 2];
        if (!fKms->getDisplays(fDev, &n, NULL)) { FBLOG("getDisplays call failed"); return false; }
        if (n == 0) {
            // Muxless headless dGPU: NVKMS enumerated and reports zero display handles.
            // Publish 0 on THIS NVRMDisplay nub so nvrmNoDisplayAnywhere() and
            // headlessNoDisplayHere() both see enumerated, display-free lists, and clear
            // the boot guard so this working headless start is not counted as a failure.
            // Do NOT touch gNDpy: it must stay < 0 so sibling nubs (published serially
            // with waitQuiet) also enter this block and publish their own property.
            if (getProvider()) getProvider()->setProperty("connected-displays", (unsigned long long)0, 32);
            fbGuardCleared("NVKMS enumerated zero display handles on a headless GPU");
            FBLOG("ENUMERATED: 0 connected display(s) of 0 handle(s) -- headless nub");
            return false;   // NVRMFB still refuses to start a display head
        }
```

> **【已落地的成品文件与哈希（2026-12-26）】**
> - 标准 unified diff 补丁：`MX450-补丁包\patches\0001-nvrmfb-headless-n0.patch`（`-p1` 格式，SHA-256 `5d3b5604a8f6cac374f4e2c24db767314d92d805f205fe964f48cba07f03a9bb`；注释前缀带 `mx450-patch-headless-n0:` 标记，逻辑与下面完全一致）。
> - 预打补丁完整源码：`MX450-补丁包\prepatched\nvrm-fb.cpp`（SHA-256 `494e12884fe6d9d90fc815efa6e43dd3013d28898b1c061c10edc4d6a5c5ffe6`，原文件 SHA-256 `3c6276ff507966a8b72c64486a2c3bf5fe3d760aab23aa3019948f66a8c6d9b1`；已用独立 unified-diff 解析器对原版打补丁比对，**逐字节相等**）。
> - 离线一键编译与打包脚本：`MX450-补丁包\scripts\build_nvrmfb_offline.sh`（自动核对离线 4 文件与补丁哈希、校验官方包基线、打补丁、跑官方 `fb_build.sh`、处理 `exit 4`、用**官方包 `Info.plist` 3.4.1** 组装签名、替换并更新 `SHA256SUMS`、跑双完整性自检，并生成 `run_patched_install.sh` 包装器）。

**这段补丁经过逐行核对的 5 个关键点**：
1. **不要写 `gNDpy = 0`（极易踩的坑）**：`gNDpy` 是 `nvrm-fb.cpp:957` 的文件级全局变量，初值 `-1`，而 `if (gNDpy < 0)` 是**所有实例共享的只执行一次守卫**。`nvrm_display_publish`（`NVRM.cpp:125–138`）是 for 循环按 nub 0 → nub 1 → … **串行** `registerService()` 发布的（精确复核：**只有 `i == 0` 且 `want > 1` 时做 `nub->waitQuiet(10s)`**，nubs 1..3 发布后不阻塞在 publish 里、异步完成 `start`/`kapiInit`）。若第一个 nub 把 `gNDpy` 改成 `0`，后续 nub 执行到 `kapiInit` 时 `gNDpy` 已非负，就会跳过整个 `if (gNDpy < 0)` 块而不写 `connected-displays`，导致 `nvrmNoDisplayOnAnyConnector` 在 `-1` 处返回 false（补丁只成功一半）。**保持 `gNDpy` 为 `-1` 不动**，4 个 nub 就都会各自把 `connected-displays = 0` 写到自己的 `getProvider()` 上。（另注：`#800` 日志里 4 次枚举相隔数秒主要与 settle/GSP/nub0 阻塞有关，不能单凭时间间隔推断每次都有 waitQuiet，以上以 `NVRM.cpp:135–138` 源码为准。）如果第一个 nub 把 `gNDpy` 改成 `0`，后面 3 个 nub 就会跳过整个 `if (gNDpy < 0)` 块而不写 `connected-displays`，导致 `nvrmNoDisplayOnAnyConnector` 在 `-1` 处返回 false（补丁仍失败一半）。**保持 `gNDpy` 为 `-1` 不动**，4 个 nub 就都会各自把 `connected-displays = 0` 写到自己的 `getProvider()`（即各自的 `NVRMDisplay` nub，已通过 `IOService::start` 的 `provider` 确认）上。
2. **保留 `return false` 与 `gNDpy` 原值，不会误触发 `nvfbigpu` 代理**：
   - `gNDpy` 保持 `-1` 时，`NVRMNVDAFramebuffer::start` 在 `kapiInit` 返回 false 后直接走 3323–3331 行退出，`super::start()` 不会被调用（与原版 0-head 行为一致），不会生成任何 `NVRMNVDAFramebuffer` 服务给 WindowServer。
   - 万一 `gNDpy` 被其他路径改过，补丁也没把 `n` 改成非零或让 `kapiInit` 返回 true，因此第 1399 行的 `proxyFind()` 分支不会被额外触发，且 `proxyFind` 本身还要求 boot-arg `nvfbigpu=1`（默认 0，`nvrm-fb.cpp:3524–3525`）。
3. **`fbGuardCleared` 在本文件内直接可用、无副作用**：
   - 第 7 行已 `#include "../nvrm_off.h"`，第 554 行已前向声明 `static void fbGuardCleared(const char *why);`，定义在第 4792 行：注册一次 `debug.nvrmfb_guard_cleared` sysctl（供 `NVRM.cpp:1216` 读取；**注意该 OID 是在首次调用 `fbGuardCleared` 时才注册的，所以未触发补丁前 `sysctl` 读它会报 `unknown oid`，属正常，补丁触发后读值必为 `1`**）、调用 `nvrm_guard_display_up` 删除 NVRAM `nullmoth-nv-starts`、写入 `nullmoth-nv-ok = 1` 并 `setProperty(kIONVRAMSyncNowPropertyKey, kOSBooleanTrue)` 请求内核立即同步 NVRAM（内部带 `static bool cleared` 幂等保护，多次调用只执行一次，打印 `NVRM: boot guard cleared: <why>`）、置 `gGuardCleared = 1`。
4. **清 guard 与 `go(2)` 时序完全契合**：
   - `NVRM` 读取 `debug.nvrmfb_guard_cleared` 决定是否恢复计数器是在 10 秒 settle **刚结束、`s->go(2)`（`:1225`）尚未执行** 时（`NVRM.cpp:1216`）；4 个 nub 是在随后的 `go(2)` 内部（`NVRM.cpp:2108` `nvrm_display_publish`）创建的。nub 0 在 `registerService` 同步触发驱动匹配/`start`/`kapiInit`，nubs 1..3 由系统异步匹配启动。
   - 因此日志顺序会是：settle 期间先打 `NVRM: boot guard: start 1 not counted during the 10 s wait ...`（计数减回 0）→ settle 结束时打 `NVRM: boot guard: start 1 counted again, arming the display (the driver turns itself off after 2)`（计数加回 1，**这是补丁运行前的正常步骤，打补丁后也会看到**）→ 紧接着 `go(2)` 里 nub 0 的 `kapiInit` 调 `fbGuardCleared` → 打 `NVRM: boot guard cleared: NVKMS enumerated zero display handles on a headless GPU`，把刚加回的计数删掉、写 `nullmoth-nv-ok=1` 并请求内核立即同步 NVRAM。清计数之后 `go(2)` 后续代码不再恢复计数，**彻底杜绝自锁**。
5. **修复后的完整时间线**（同时修好原版 `NVRM` 和原版 `NVAccel`）：
   - `go(2)` 内 4 个 nub 各自完成 `connected-displays = 0` 写入；
   - `go(2)` 返回后进入 `NVRM.cpp:1243` 等头循环，第 0 轮 `nvrmNoDisplayAnywhere()` 即为 **true** → 立即 `break`（日志 `auto-go: no display on any NVIDIA connector - not waiting for heads`），**省掉 20 秒傻等**；
   - `nvrmReleaseBeforeArming(0, true)` 为 **true** → `NVRM.cpp:1271` 立即 `s->releaseBootHold("no NVIDIA display head can arm yet; arming continues for a later hotplug")`（完整日志行是 `NVRM-xnu: boot hold RELEASED (no NVIDIA display head can arm yet; arming continues for a later hotplug) at uptime <ms> ms after 0 ms in the cap timer — WindowServer's IOKitWaitQuiet may return`），**在跑 `nvrmArmDisplayStack` 之前就放行 WindowServer**。原版无头时在 `boot hold` 期间跑满 20s 等头循环 + `nvrmArmDisplayStack`（`:1181` 打印 `auto-go: accelerator level 1 NEVER took after 11 tries - not arming further`，注意 `i+1` 打印出来是 **11 tries**），再加上 10s settle 与 `go(2)` 耗时，`boot hold` 会卡住 `IOKitWaitQuiet` 总计约 40–80 秒（`boot hold RELEASED (display PARTIAL) ...`）。打补丁后那 ~10s arm 重试（`:1175–1191` 后台循环重试 `debug.nvaccelfb=1`）仍会跑完并打 `NEVER took after 11 tries`，但**已经在 `boot hold` 放行之后**转到后台执行，不再挡 WindowServer；
   - WindowServer 在核显 framebuffer 上正常启动；`NVAccel` 每 2 秒的 `headlessCheck` 此时看到 `other == true` 且 `headlessNoDisplayHere() == true`（4 个 nub 全是 0）→ `early = true` → **核显桌面一就绪后的下一轮 2 秒轮询就把 `MetalPluginName` 恢复并打上 `NVAccelHeadless = true`**，不再等 70/160 秒！

### 3.5 补丁评估补充
- **要不要顺手把 `NVAccel` 的 `kHeadlessDeadlineSec` 从 60 改成 15？**
  - **非必需，首版补丁建议不改 `NVAccel`**。理由：只重编 `NVRMFB.kext` 最简单（见 §4.3：不需要预编译 OGKM、没有 per-OS 分支、一个二进制同时支持 macOS 15/26）；只要 `connected-displays` 写上了，原版的 `early` 路径几秒就能恢复 `MetalPluginName`，根本走不到 deadline。把改动限制在 1 个文件、1 个分支，出问题时定位最干净。
  - 只有当你日志里看到 `connected-displays` 属性仍因某种原因缺失、走满了 deadline 时，才考虑补改 `nvrm-accel.cpp:456` 的 `kHeadlessDeadlineSec`（注意要重编 macOS 26 专用 `NVAccel` 并处理 OGKM `compile_cmds.sh` 依赖，见 §4.3）。
- **开机 `nvfb=1 nvfbheads=4` 保持不动**：不要因为无头就改成 `nvfb=0`——`nvfb=0` 会让 `NVRMFB` 在 3252 行直接拒绝启动（日志 `boot-arg nvfb=1 absent`），nub 上照样没有 `connected-displays`！这是很容易搞错的一点（`nvfb=1` 是允许 NVRMFB 做 KAPI 枚举和属性发布的开关，不等于一定点亮 N 卡显示器）。

**不建议改的源码**：
- 不要改 `NVRM::startGPU` / GSP 初始化 / `placeLargeBar1`（256 MB BAR1 是卡硬件限制，强搬 BAR1 在 `#451` 等报告里和 panic 有关）。
- 不要改 `IONDRVSupport` 的全局 Block 去配合 `nvfbigpu=1`（见 §4 明确排除的方向）。

---

## 4. 其他“魔改”手段评估

### 4.1 OpenCore 配置 / boot-args / 配置文件层（优先于改二进制）
1. **保持 WhateverXe 的 AMFI 信任链完整（本机 `EFI-NullMoth` 的一个隐患）**
   - 本机 `EFI-NullMoth` 目前同时启用了：
     - `AMFIAnchor.kext` + `AMFIAnchorInjector.kext`（WhateverXe 0.9.0 + Graphics 0.4.6 官方指定信任链）
     - `AMFIPass.kext`（官方 1.4.1）
     - boot-args：`amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0`（外加 `-amfipassbeta`），SIP `csr-active-config = 0x0A43`。
   - **潜在冲突**：`amfi_get_out_of_my_way=0x1` 的作用是直接关闭 AMFI 的强制执行（这也是 1401 早期让 WindowServer 加载 N 卡插件的办法）。如果 AMFI 整个被关掉：
     - N 卡插件确实能加载，**但 WhateverXe 的官方 `AMFIAnchor` 前提（README 原话：`Keep AMFI enabled`）被破坏**，WhateverXe-Graphics 重签名的 `AppleIntelTGL*` 库校验行为会变得不可预期（轻则核显 Metal 失效，重则 WindowServer 拒绝核显插件而黑屏——而核显没 Metal 又会触发 §2.2 的 `other == false` 导致 N 卡 Metal 也不下发，双输！）。
     - AMFIAnchor 官方 `Docs/Validation.md` 测试通过的共存组合是：**AMFI 保持开启 + AMFIAnchor（在 Lilu 后）+ 官方 stock AMFIPass 1.4.1（在 AMFIAnchor 后，Tahoe 加 `-amfipassbeta`）**，**不用** `amfi_get_out_of_my_way` / `amfi=0x80`。
   - **NullMoth 3.3+ 官方给出的正解是 `NMTrust.kext`**：
     - 它是一个 **OpenCore kext**（放进 `EFI/OC/Kexts/NMTrust.kext`，在 `Kernel → Add` 里排在 **Lilu 之后**；3.4.1 安装包内路径 `Library/NullMoth/kexts/NMTrust.kext`）。
     - 原理（`kexts/NMTrust/nmtrust.cpp` 注释）：包裹内核的 `mac_file_check_library_validation` 和 `mac_file_check_mmap` 两个 MAC 检查点，**只放行**同时满足两个条件的文件：(a) cdhash 在 `NMTrustList.kext` 白名单里（安装器每次装驱动自动从 `NVMTLDriver.bundle` 和 `nvmtl` 里的 `.dylib` 读取并生成，`install.sh` 第 612–638 行）；(b) 位于 `/Library/GPUBundles` 目录内。其他所有文件照常交给 AMFI。
     - 1401 官方做法是**两步走**（`nullmoth-setup.sh` 第 143–150 行）：第一次装驱动时保留 `amfi_get_out_of_my_way=0x1 amfi=0x80` 先确保进桌面，同时把 `NMTrust.kext` 放进 EFI；重启确认 `sysctl debug.nmtrust_routed == 2`、`debug.nmtrust_hashes >= 1`、`debug.nmtrust_allowed >= 1` 后（1401 里叫 `--code-signing on`），**移除 `amfi_get_out_of_my_way=0x1 amfi=0x80 ipc_control_port_options=0`、关闭 `AMFIPass.kext`**，让 AMFI 恢复开启（AMFIAnchor 也就能正常工作了），同时 `csr-active-config` 保持 `0x0A43`（文件系统保护仍需关闭才能写 `/Library/Extensions` 和 AuxKC）。
     - **这是本机要同时跑好 WhateverXe 0.9.0 和 NullMoth 3.4.1 的最干净路径**，但它本身要求先能装一次驱动并重启验证 `debug.nmtrust_*`，门槛比直接改 plist 高。

2. **`IONDRVSupport` Block（`Kernel → Block → com.apple.iokit.IONDRVSupport`）**
   - NullMoth README 建议 `Exclude`，目的是“防止固件帧缓冲抢走 NVRMFB 的 display index 0”。
   - 但在本机 `nmhybrid` 关闭、N 卡永远 0 connectors 的场景下，**`NVRMFB` 根本不会启动**（`kapiInit` 返回 false），N 卡永远不会成为 display index 0。此时去 `Exclude` `IONDRVSupport` 只会冒 `#135` 那种“核显没有 Intel framebuffer、内屏冻结在开机 logo”的风险。
   - **对本机建议：不添加 `IONDRVSupport` Block（维持 `EFI-NullMoth` 现状，`Block` 为空）**，让 WhateverXe 的 `AppleIntelTGLGraphicsFramebuffer` 正常接管内屏并提供 Metal 加速器——这正是 `headlessDisplayOwner()` 判定 `other = true` 所需要的。
   - 例外：如果实测像 `#170` 那样开机进入登录界面出现大面积彩色花屏（固件帧缓冲冲突），再评估 `Exclude` 并同时确认 `ioreg -r -c IOFramebuffer` 里有带 Metal 的 `AppleIntelFramebuffer`（而不是只有 `IONDRVFramebuffer`）。

3. **关于 `gfxrst=4` 与其他参数的清理（纠正“必加”误区）**
   - `gfxrst=4`：**在本机不是必需项**。无论是 NullMoth `README` / `install.sh` 第 917 行（检测 bundle ID `as.vit9696.WhateverGreen`），还是 `nvrm-fb.cpp:3293–3299`（用 `OSMetaClass::getMetaClassWithName("WhateverGreen")` 检查类名），判断对象都是 **WhateverGreen** 的 `IOFramebuffer::initFB` 钩子。本次已直接检索本机 `WhateverXe` 二进制：包含 `"WhateverXe"` 类名，**不包含 `"WhateverGreen"` 字符串**——即 WhateverXe 不注册名为 `WhateverGreen` 的元类（或至少这段检查检测不到它），所以 `NVRMFB` 与 `install.sh` 都不会要求 `gfxrst=4`。加上它无害（对核显 WhateverXe 无副作用），但不加也不会因此 panic。
   - 确保 N 卡路径 `PciRoot(0x0)/Pci(0x6,0x0)/Pci(0x0,0x0)` 下**没有** `disable-gpu`、没有 `class-code` 覆盖（`EFI-NullMoth` 已满足），同时确认没有 `SSDT-Disable_GPU*.aml` 或 `SSDT-NoHybGfx.aml` 在 `ACPI → Add` 里启用（本机 `EFI` 与 `EFI-NullMoth` 的 `config.plist` 都没加这类 SSDT）。**修正“路线一是靠 `disable-gpu` 禁 N 卡”的说法**：`disable-gpu` 是由 **WhateverGreen** 读取后调用 Lilu `DeviceInfo::processSwitchOff()`（`Lilu/Sources/kern_devinfo.cpp:401–443`，对 `IOPCIDevice` 执行 `requestTerminate`）才生效的，Lilu 自身只导出该函数而不自动调用；本机路线一 `EFI` **没有加载 WhateverGreen**、也没有给 MX450 写 `class-code`（只有 `disable-gpu=01000000`），所以路线一的这个属性**实际不会终止 MX450**。真正在 `#104` 里挡住 `NVRM` 的是伪装 `class-code=FFFFFFFF`（破坏 `IOPCIClassMatch = 0x03000000&0xff000000`）。**由此推出两个重要实操结论**：① 试 NullMoth 前依然建议删干净该 `DeviceProperties` 项保持整洁，但它不是决定性的；② **切回路线一 EFI 不能阻止已安装的 `NVRM` 主 kext 运行**，想关 N 卡必须用 `nvrm_driver_off()` 认可的手段（`nullmoth-remove` 或 `-nvoff`）。
   - **不要**加 `ResizeGpuBars=13` 或强制放大 BAR（`#104` 有人设了 `ResizeGpuBars=13` 后从 OC 菜单启动 Windows 直接蓝屏；而且 MX450 硬件 ReBAR 上限大概率 256 MB，放大无意义）。

4. **按应用控制谁用 N 卡（源码核查后的精确语义，纠正旧教程两处错误）**
   以下逐行核对 `v3.4.1` `NVMTLDevice.m:777–815` 的 `nvmtl_process_is_allowed()`（按顺序执行）：
   - **第 1 关：WindowServer 硬编码拒绝（784–787 行）**：如果进程名是 `WindowServer`，且 `debug.nvaccel_headless` 为 1 → 直接 `return false`。所以**无头模式下桌面绝不可能切到 N 卡，和 allow 文件怎么写无关**，非常安全。
   - **第 2 关：环境变量与内置测试工具（788–789 行）**：若设置了 `NVMTL_ENABLE` 环境变量（仅调试用，不要在系统环境给所有 App 设），或进程名是 `mtlprobe`/`nvmtltest`/`nvmtlrender`，直接放行（跳过文件检查）。
   - **第 3 关：读取 `/Library/GPUBundles/nvmtl-allow.txt`（790–808 行；读不到文件 → 拒绝所有 App）**，规则如下（**以官方 v3.4.1 代码为准，注意 `!` 的含义和旧教程相反！**）：
     - `#` 开头或空行：注释/忽略。
     - **`-进程名`**：**拒绝**该进程（`getprogname()` 精确匹配可执行文件名，如 `-Safari`）。若命中，立刻 `return false`；若不匹配，**继续往下读下一行**（`continue`）。因此把 `-进程名` 写在 `*` **上面**，就是**黑名单**（只禁掉这几个 App，其他全放行）——例如某个 App 用 N 卡会崩溃时，这样写最实用：
       ```text
       # 黑名单示例：禁用容易崩溃的 App，其他应用正常可见 MX450
       -WindowServer
       -SomeCrashyApp
       *
       ```
     - **进程名** 或 **`*`**：**允许**。`*` 匹配一切；普通进程名精确匹配 `getprogname()`。
     - **`!进程名` 或 `!*`**（**注意纠正旧文档“`!` 表示排除”的错误说法**）：代码第 799–805 行里 `!` 设的是 `armedOnly = true`，含义是**“允许，但前提是该 N 卡处于 armed（显示已启用）状态；若未 armed（`debug.nvaccelfb == 0`）则不生效并中断列表匹配”**，并不是“拒绝”。在无头模式下 N 卡从不 arm（`debug.nvaccelfb = 0`），所以 **`!` 开头的规则在无头模式下等于不授予设备**。默认文件里的 `!WindowServer` 只是跟在 `*` 后面的一条永远轮不到（且 armed 条件不满足）的死规则，真正挡 WindowServer 的是第 1 关的硬编码。
     - **从头到尾没有任何一条允许规则命中** → 返回 `false`（日志：`no rule in nvmtl-allow.txt matches <进程名>: no device`）。所以如果想做**白名单模式**（只让 Blender 和测试工具看到 MX450），就这样写（**不要写 `*`**）：
       ```text
       # 白名单示例：只允许以下可执行文件名使用 MX450，其他进程一律看不到
       blender
       mtlprobe
       ```
       （注意：白名单模式下如果普通 App 启动慢或 UI 工具误调 Metal，它们只会看到 Intel 核显，不会受影响；用 `getprogname()` 即二进制文件名匹配，不能填中文 App 显示名或 bundle ID。）
   - **`/Library/GPUBundles/nvmtl-gpu-policy.txt` 在无头模式下不生效（纠正 `未适配项-尝试记录.md` 与旧说明）**：
     - `NVMTLDevice.m:750–753` 的 `nvmtl_gpu_policy_allows()` 第一行逻辑写死：`if (sysctlbyname("debug.nmhybrid", &lv, ...) != 0 || lv <= 0) return true;` —— **只有 `lv > 0`（即 `nmhybrid` 开启时）才会读取 `nvmtl-gpu-policy.txt`**；无头模式直接跳过（第 813 行调它时立即返回 true）。
     - 所以之前文档里说的“用 `nvmtl-gpu-policy.txt` 控制哪些 App 用 MX450”对无头模式**是无效的**，必须用 `nvmtl-allow.txt`（按上面的真实语法）替代。
   - **`NVMTL_CARD` 也不能用来在 Intel iGPU 和 NVIDIA 之间切换**：
     - `nvmtl_card_select.h`（第 1–10、41–51 行）：它是在**多个 NVAccel 实例之间**（多张 NVIDIA 卡，需 `nvmultigpu=1`）选第几块 N 卡（通过 `NVMTL_CARD` 或 `nvrm610.conf` 用户段指定序号 `0`–`7`），注释明确说本插件**每个进程只运行一个 Vulkan device**。Intel 核显有自己的驱动，不归 NVMTL 管。
     - 应用想用哪块 GPU，由应用自己的 `MTLCopyAllDevices()` / 设置项决定；`MTLCreateSystemDefaultDevice` 默认会选核显（macOS 默认低功耗主屏 GPU），无头 N 卡不会抢走默认设备。

5. **可以魔改 `install.sh` 吗？——可以，而且比硬敲 `kmutil` 安全**
   - 如果 3.4.1 官方 `install.sh` 在实装时因为 `kexts_lost` 报错退出（提示 `AppleIntelTGL…` 会丢失），不要手动去敲带 `-x -L` 的 `kmutil`。
   - 优先方案：在备份 AuxKC 后，用 **WhateverXe-Graphics 官方 `tools/auxkc.sh` 同款参数**在 `/Library/Extensions` 里同时放好 `AppleIntelTGL*` 和 4 个 NullMoth kext 构建一次 AuxKC（`-n aux -x -z -r /Library/Extensions --allow-missing-kdk` + 对 `$EXT` 下每个 `.kext` 加 `-p` + `-B …/BootKernelExtensions.kc -S …/SystemKernelExtensions.kc -A 临时文件.kc`），并用 `kmutil inspect` 确认 **`AppleIntelTGLCompat`、`AppleIntelTGLGraphics`、`AppleIntelTGLGraphicsFramebuffer` 以及 4 个 `com.nullmoth.*` 全都在新集合里**，再替换 AuxKC。
   - 为什么强调“先输出到临时文件再 inspect 再替换”：`-x` 不会自动纳入仓库里未列出的 kext，只要显式 `-p` 列全了 `/Library/Extensions` 下的每一个 kext，它就是安全的；但如果漏列了某个 kext 就会把它丢掉。`install.sh` 第 652–660 行本身做的就是这个逻辑（显式 `-p` 列出 `$EXT` 全部 kext 重试），所以它比手写脚本更稳，优先让官方安装器自己走完这套逻辑。

### 4.2 二进制补丁（直接改 3.4.1 编译好的 kext 机器码）
- **结论：不推荐，完全不必要。**
  - 修改 kext 二进制里的指令会改变 Mach-O `__TEXT` 段哈希 → 原有 code signature 作废，必须 `codesign --force --sign -` 重签，并在 SIP 非完整保护（`0x0A43`）与 AMFI 规则配合下重建 AuxKC。
  - 补充一个准确事实（本次核对 `install.sh:609–638`）：`NMTrustList.kext` 里收集的 CDHash **只来自 `/Library/GPUBundles/NVMTLDriver.bundle` 和 `nvmtl` 下的 `.dylib`/bundle**（由 `NMTrust.kext` 在 `mac_file_check_mmap` / `mac_file_check_library_validation` 两个用户态库加载钩子里放行 `/Library/GPUBundles` 目录下的这些文件），**并不包含 `/Library/Extensions` 下的内核 kext**。kext 能不能加载由内核 kext 签名策略 + SIP `0x0A43`（含允许未由 Apple 签发证书签名的 kext 等标志）+ 重签后的 ad-hoc 签名一致性决定。但无论如何，改机器码注入带 `OSNumber`/`setProperty` 的分支远不如直接编译官方提供的 `nvrm-fb.cpp` 干净可靠。

### 4.3 源码重编译与替换的完整、可执行步骤（只需重编 `NVRMFB.kext` 一个文件）
1. **在哪编译**：必须在 **macOS** 上编译（Windows 编不出 XNU 的 `-fapple-kext` 二进制）。
   - 可以等本机黑苹果装好 Tahoe 后，在本机装 **Xcode 16 + Command Line Tools**（`xcodebuild -version` 确认）；也可以在任意一台 Intel Mac（macOS 15/26，装 Xcode 16）上编好后把 `NVRMFB.kext` 拷回来（x86_64 kext 不绑定编译机型号，只要 macOS 版本部署目标 `MINVER` 够低，如 `15.0`， Tahoe 就能加载）。
2. **准备两份源码**（都只需源码与头文件，**不需要先编译 NVIDIA RM**）：
   - 驱动源码：checkout tag **`v3.4.1`**（commit `f2ca179bed`），不要直接用 `main`（`main` 已前进 60 个提交且未发版测试）。`v3.4.1` 许可证为 PolyForm Noncommercial 1.0.0（个人非商业修改自用完全允许）。
   - NVIDIA 开源内核模块源码：`open-gpu-kernel-modules` checkout tag **`620.70.06`**（只取头文件）。
3. **打 §3.4 补丁并编译 `NVRMFB.kext`**：
   ```bash
   cd /path/to/nvidia-macos-driver-3.4.1
   # 编辑 kexts/NVRMFB/fb/nvrm-fb.cpp，按 §3.4 替换第 1302 行那一行为 n == 0 分支（注意不要写 gNDpy = 0）
   OGKM=/path/to/open-gpu-kernel-modules MINVER=15.0 bash build/fb_build.sh "$PWD/kexts" "$HOME/nvfb-build"
   ```
   - 脚本内部执行 `xcrun clang++ -arch x86_64 -mmacosx-version-min=15.0 -fapple-kext -mkernel -nostdinc … -lkmodc++ -lkmod -lcc_kext`，输出 `$HOME/nvfb-build/NVRMFB.kext`（自动拷入 `kexts/NVRMFB/fb/Info.plist`，**不修改原 kext 的任何依赖库列表或 `OSBundleLibraries`**，与官方 `NVRM`/`NVAccel` ABI 完全不变，因为我们没碰任何头文件里的结构体布局）。
   - **注意 `warn_ceiling.sh` 退出码 4 的坑**（`#649` 评论者踩过）：脚本在编译或链接后会把警告数与 `warn_ceiling.sh` 里的上限比对；若你的 Xcode 小版本导致系统头文件或链接器多吐了几个 warning，脚本会 `exit 4` 并**跳过最后的 `cp Info.plist`**。遇到 `exit 4` 时先打开 `$HOME/nvfb-build/fb.err` 和 `fbld.err` 确认只是无害 warning（而不是代码错误），再手动 `cp kexts/NVRMFB/fb/Info.plist "$HOME/nvfb-build/NVRMFB.kext/Contents/Info.plist"` 即可。
**§4.3 本次复核补充的 5 个实操要点（已全部内置于一键脚本 `build_nvrmfb_offline.sh`）**：
1. **必须用 Xcode 完整版，CLT 不够**：`fb_build.sh` 需要完整 Xcode 的 SDK 内核头与链接环境。Apple 官方给 Xcode 16 标注的宿主支持是 macOS 14/15；在 macOS Tahoe 26.7.5 上直接跑 Xcode 16.4 可能能跑也可能被系统拒绝（需实测）。实测不通时可直接用 Tahoe 兼容的 Xcode 26 跑（`fb_build.sh` 只是 `clang++` 编一个 `.cpp` 再链接），或借一台 macOS 15 + Xcode 16 机器编好 `MINVER=15.0` 拷回。用 `DEVELOPER_DIR=/Applications/Xcode-16.4.app/Contents/Developer` 可多版本并存而不改全局 `xcode-select`。
2. **组装 bundle 时优先用官方包里的 `Info.plist`（版本 `3.4.1`），而不是源码树里的（版本 `0.1`）**：两者只有 `CFBundleVersion` 与 `CFBundleShortVersionString` 不同（`0.1` vs `3.4.1`），其余 `OSBundleLibraries` / `CFBundleIdentifier` / `IOKitPersonalities` 完全一致；用官方 `Info.plist` 避免 kext 版本号倒退到 `0.1`。脚本已自动做 `plutil -convert xml1` 关键键一致性比对。
3. **运行 `install.sh` 必须显式传 `NULLMOTH_FW_RUN` 和 `NULLMOTH_AI=0`**：`install.sh` 第 221–228 行会先把自己整个包复制到 `/var/tmp/nullmoth-package.XXXXXX/pkgroot` 私有副本运行，放在原包目录旁边的 `.run` 文件在那里相对路径找不到——必须传 `NULLMOTH_FW_RUN="/绝对路径/NVIDIA-Linux-x86_64-620.70.06.run"`（或先拷到 `~/Downloads/`）。`.run` 只被 `fw_fetch.sh` 当压缩数据流解开抽固件，**永远不执行**，且**绝不放进 `pkgroot` 目录内**。传 `NULLMOTH_AI=0` 可避免给 2 GB 显存的 MX450 staging 几 GB AI/CUDA 环境。
4. **绝不要用 Finder 打开 `pkgroot` 文件夹，且 `pkgroot` 必须在 APFS 上**：Finder 打开会写 `.DS_Store`，触发 `sums_complete.sh` 报 `SHA256SUMS does not list ...` 而拒绝安装（清理由 `find <pkgroot> -name .DS_Store -type f -delete` 完成）。FAT32 不支持 Unix 权限/ACL，不能在上面解压或运行 `install.sh`。
5. **`CHECK=1` 预检不等于安全**：`install.sh` 在第 441 行打印 `CHECK PASS (nothing changed)` 后 `exit 0`，而 **SIP 检查（`:446–450`）、固件准备（`:456–463`）、`kexts_lost` 检查（实装 `:649`）全都在它后面**。另外 `AppleIntelTGLCompat.kext` 的 bundle ID 是 **`org.b00t0x.AppleIntelTGLCompat`**（不是 `com.apple.*`），若被非 `-x` 构建漏出 AuxKC，`install.sh` 只会打 NOTE 继续安装，重启后核显失去 Metal（进而让 `NVAccel` 判定 `other=false`）。**装前务必先用 `MX450-补丁包/scripts/auxkc_dryrun.sh` 预演 A/B/C 矩阵**；若只有带 `-x` 的 Case C 能收全核显 kext，用 `MX450-补丁与上手教程.md` §4.2.2 的「双安装器接力」（官方 `install.sh` 与官方 WhateverXe `.pkg` `postinstall` 配合，全程不改脚本、不手动 cp `.kc`）。

4. **签名、权限并替换进官方 3.4.1 安装包（让官方 `install.sh` 替你干脏活累活）**：
   - 为什么走官方包重跑，而不是手动替换 `/Library/Extensions/NVRMFB.kext`？
     - `install.sh` 第 233–238 行有严格的包完整性自检：`shasum -a 256 --strict -c SHA256SUMS --quiet` + `sums_complete.sh`。直接换掉包里的文件而不更新 `SHA256SUMS` 会立刻 `die "SHA256SUMS mismatch"`。
     - `install.sh` 的实装循环（第 493–497 行）只是 `ditto` 拷贝 `$HERE/Library/Extensions/NVRMFB.kext`（`kpath` 对 `NVRMFB` 走 `$HERE/Library/Extensions/`，而 `NVAccel` 才走 `Library/NullMoth/kexts/$MAJ/`），**不会替你重签拷贝进去的 kext**。所以必须先自己签好名。
     - 让 `install.sh` 跑完整流程，它会自动做好备份、重建 `NMTrustList`、按正确的 `-B -S` 参数重建 AuxKC、执行 `kexts_lost` 保护检查并清理 NVRAM `nullmoth-nv-starts` / `nullmoth-nv-ok`（第 699–700 行），同时更新 `bootguard`/`lastgood` 机制。
   - 具体操作（在 macOS 终端执行）：
     ```bash
     PKG=/path/to/nullmoth-nvidia-3.4.1-pkgroot   # 官方 3.4.1 tar.gz 完整解压目录的副本
     BUILD=/path/to/nvfb-build                    # fb_build.sh 的输出目录
     # 1) 用 ad-hoc 签名重签整个 kext（fb_build.sh 不签名，必须先签）
     codesign --force --sign - "$BUILD/NVRMFB.kext"
     codesign --verify --strict "$BUILD/NVRMFB.kext" || { echo "签名验证失败"; exit 1; }
     # 2) 替换包里的 NVRMFB.kext（先备份原包目录）
     rm -rf "$PKG/Library/Extensions/NVRMFB.kext"
     ditto "$BUILD/NVRMFB.kext" "$PKG/Library/Extensions/NVRMFB.kext"
     # 3) 同步更新 SHA256SUMS 里属于 NVRMFB.kext 的条目（其余文件哈希保持原样）
     python3 - "$PKG" <<'PY'
     import hashlib, os, sys
     pkg = sys.argv[1]
     target_dir = os.path.join(pkg, "Library/Extensions/NVRMFB.kext")
     new_lines = {}
     for root, _, files in os.walk(target_dir):
         for f in files:
             full = os.path.join(root, f)
             rel = os.path.relpath(full, pkg).replace(os.sep, "/")
             h = hashlib.sha256(open(full, "rb").read()).hexdigest()
             new_lines[rel] = f"{h}  {rel}\n"
     sums_path = os.path.join(pkg, "SHA256SUMS")
     kept = []
     for line in open(sums_path, encoding="utf-8"):
         parts = line.rstrip("\n").split(" ", 1)
         if len(parts) == 2:
             path = parts[1].lstrip("*")
             if path.startswith("./"):
                 path = path[2:]
             if path.startswith("Library/Extensions/NVRMFB.kext/"):
                 continue
         kept.append(line)
     open(sums_path, "w", encoding="utf-8").writelines(kept + sorted(new_lines.values()))
     print("updated", len(new_lines), "SHA256SUMS entries for NVRMFB.kext")
     PY
     # 4) 跑官方完整性自检（应当全部通过）
     (cd "$PKG" && shasum -a 256 --strict -c SHA256SUMS --quiet) && bash "$PKG/sums_complete.sh" "$PKG"
     # 5) 正常跑官方安装器（非交互重装当前版本；它会重新生成备份并重建 AuxKC）
     cd "$PKG" && sudo ./install.sh
     ```
   - 如果你用的是 **1401 Mac app** 内置的安装器（而不是独立 tar.gz 的 `install.sh`），它内部调的也是 `pkgroot/install.sh`；但建议直接用独立 tar.gz 包操作，不依赖 1401 app 的预检改写逻辑。
   - **权限**：`install.sh` 拷贝和构建集合时以 root 运行并设置权限；若你不跑安装器而是手动替换 `/Library/Extensions/NVRMFB.kext`，则必须执行：
     `sudo chown -R root:wheel /Library/Extensions/NVRMFB.kext && sudo chmod -R 755 /Library/Extensions/NVRMFB.kext && sudo codesign --force --sign - /Library/Extensions/NVRMFB.kext`（注意 chmod 755 后 codesign 再确认一次 `codesign --verify --strict`），然后重建 AuxKC。**优先走上面的重跑 `install.sh` 方案**，避免手动权限/路径出错。

- **补充：万一将来需要单独重编 `NVAccel`（本补丁不需要，仅备查）**
  - `NVAccel` 按系统分版编译（`install.sh:171–176`：`NVAccel` 取自 `Library/NullMoth/kexts/$MAJ/NVAccel.kext`，macOS 15 和 26 不同二进制，因为 Tahoe 把 `IOAcceleratorFamily2` 一些继承方法改成了私有，需要用 `gen_tahoe_fwd.py` 生成的 forwarder 编译）。
  - 且 `build/accel_build.sh` 第 17 行读取 `$OGKM/src/nvidia/_out/Darwin_x86_64/compile_cmds.sh` 第一行作为 RM 宏定义（`RMDEFS`）——这需要**先在 macOS 上完整跑过 NVIDIA OGKM 620.70.06 的 RM 构建**生成该文件。这就是为什么不改 `NVAccel` 能省下最多工作量。
  - `NVRMFB` 没有 per-OS 分支（`fb_build.sh` 头注释与 `install.sh:172` 都明确说明），**一个编译产物同时用于 macOS 15 和 26**。

---

## 5. 许可证与法律边界（简明）

- **3.4.1 正式版源码**（tag `v3.4.1`，commit `f2ca179b`）：根目录 `LICENSE` 为 **PolyForm Noncommercial 1.0.0**（允许非商业目的的修改、自用、分发；**不允许商业用途**；包内部分组件各自有不同许可：`translator` LGPL/GPL、Mesa MIT、NVIDIA OGKM MIT/GPL 双许可等，见包内 `licenses/`）。
- **2026-12-18 之后的 `main` 分支**：commit `9b26f25` 起许可证改为 **GPL-3.0-only**（“License: GPL-3.0-only from the next release”）。这意味着**下一个正式版（预计 3.5+）发布时官方驱动本体将变为 GPL-3.0**，对个人魔改、开源分享补丁和自行编译都更友好（允许修改和再分发，须附带源码和 GPL 许可）。
- 包内闭源第三方组件（如 `Hackintosh-cuda` 为 PolyForm Noncommercial；NVIDIA 固件按 NVIDIA 固件许可证**必须原样使用、不得反汇编修改**）：不要改 GSP 固件文件。

---

## 6. 给本机的实操建议与实验顺序（先不执行，等你决定）

> 当前状态：macOS 尚未在本机安装（只有 Recovery 镜像和两套 EFI）。**现在 Windows 下能做的只有准备；所有安装与编译都要等 macOS 装好并能在内屏正常进桌面之后。**

### 阶段 0：先验证核显（macOS 基线）——这是 N 卡无头 Metal 的前提
1. 先用**路线一 `EFI`** 把 Tahoe 26.7.5 装到**独立分区/独立 SSD**（不要覆盖唯一可用系统），确认：
   - 内屏正常点亮、WhateverXe 0.9.0 + Graphics 0.4.6 正常加速；
   - `system_profiler SPDisplaysDataType` 里 `Intel Iris Xe Graphics` 有 **Metal 支持（不是只有 7 MB 显存 / 无 Metal）**；
   - AMFI 保持开启（`csr-active-config = 0x0803`，本机路线一 `EFI` 目前就是 `0x0803` + `AMFIAnchor` + `AMFIAnchorInjector`，这是核显最稳的配置）。
2. 在 Windows 下顺手确认 HDMI 口物理归属（插着外接显示器时看显示器的父设备是不是 `VEN_10DE`）：
   - 若 HDMI 挂在 Intel 核显上，说明 MX450 **真的一个物理输出口都没有**，那么“让 N 卡输出画面到任何屏幕”在硬件布线层面就完全无解（除非外接显卡坞），只能做无头计算设备。若万一 HDMI 接在 MX450 上，N 卡走外接显示器反而有现成成功案例（`#104`）。

### 阶段 1：不魔改源码，先测官方 3.4.1 能不能直接成功（优先）
1. 制作**U 盘启动的 `EFI-NullMoth`**（不动硬盘里能正常进系统的路线一 EFI），做以下最小修正（**在你明确同意后我再帮你改，或给你精确改法**）：
   - 去掉 `nvfbigpu`（本来就没有）、不要加 `nmhybrid`、**不要加 `IONDRVSupport` Block**；
   - 保留 `nvrmsettle=10000`（强制 10 秒 settle）；
   - 加 `-nvrmnoflip`（保险：万一有显示路径误启动，强制 copy 路径防黑屏，无头模式下无副作用）；
   - **关于 AMFI 参数**：第一跳测试可以保留 NullMoth 需要的参数先验证能不能进桌面；一旦确认能进桌面，立刻按 §4.1 引入 `NMTrust.kext`（OpenCore kext，放 Lilu 后）并走 1401 验证过的两步法关掉 `amfi_get_out_of_my_way`/`amfi=0x80`/AMFIPass，保护 WhateverXe 的 AMFIAnchor。
2. 安装前准备回退：
   - 保留官方包里的 `uninstall.sh` 和安装器自动创建的 `/Library/NullMoth/backup-*`；
   - 复制一份 `/Library/KernelCollections/AuxiliaryKernelExtensions.kc` 到备份目录；
   - **救援开关真实做法（2026-12-26 勘误，替代旧版“按 Space 改 boot-args”说法）**：核对 OpenCore 1.0.5 `BuiltinPicker.c` 后确认，**OpenCore 按 `Space` 只能显示隐藏的辅助条目（Recovery、Reset NVRAM 等），不能编辑 `boot-args`**；而且本机 `config.plist` 的 `NVRAM.Delete` 包含 `boot-args`，每次开机进 Picker 前都会被 `config.plist` 重写，所以 `sudo nvram boot-args=...` 也不持久。真正可靠的三招：① 能进桌面时运行 `sudo bash MX450-补丁包/scripts/nvcard.sh off`（写 NVRAM `nullmoth-remove`，跨重启保留且不在 `NVRAM.Delete` 里；注意要在 `csr-active-config=0x0A43` 的 `EFI-NullMoth` 下写，路线一的 `0x0803` 缺 `0x40` NVRAM 写权限位）；② 进不去桌面时进 Windows 改 U 盘 `config.plist` 的 `boot-args` 末尾加 `-nvoff`（`NVRAM.Delete` 保证每次开机写入内核，优先级最高，立即禁用整套驱动，**比什么恢复工具都直接可靠**）；③ 计数卡死时用 OpenCore 按一次 Space 显示辅助项后选中 `Reset NVRAM` 回车。注意 1401 菜单的 `Start once without NVIDIA driver` 可能同时加 `-wexoff` 关掉核显（见 `未适配项` 记录），**不要用它当“只关 N 卡”的手段**。
3. 安装驱动（用官方 tar.gz，核对 `SHA256SUMS`，在 macOS 终端运行 `sudo ./install.sh`）：
   - 观察第 3 步 `test kernel collection` 和第 5 步实装 `kmutil create` 是否报 `AppleCentauriManager` / `AppleEmbeddedPCIE` 或 `AppleIntelTGL*` 丢失。
   - **如果报集合错误**：官方脚本会回滚，不会弄坏系统。把报错完整记下来；可以尝试 §4.1 第 5 条 的“官方 `auxkc.sh` 参数显式 `-p` 全部 kext + 带 `-S`”构建到临时集合文件，inspect 确认 `AppleIntelTGL*` 和 4 个 `com.nullmoth.*` 都在后再替换。
   - 若第一次安装因 `kexts_lost` 等原因反复过不去，**停止硬刚**，不要删系统 kext、不要强上 `-L`。
4. 重启后按顺序检查（命令只读）：
   ```sh
   kmutil showloaded --list-only | grep nullmoth
   ioreg -l -r -c IOPCIDevice | grep -i -B2 -A5 1f97   # 或看 nvrm-claimed / nvrm-probe
   sysctl debug.nvaccel_headless debug.nvaccel_heads_published debug.nmtrust_routed debug.nmtrust_hashes
   system_profiler SPDisplaysDataType
   ```
   判断标准（**不要只看 4 个 kext 是否加载**，以下为 v3.4.1 代码里真实的日志文本）：
   - `NVRM` 日志里依次看到 `rm_is_supported_pci_device OK; RM names 10de:1f97 "..."`（`NVRM.cpp:768`）和 `rm_init_adapter -> OK` + `PASS 2 REACHED: the adapter is up`（`NVRM.cpp:2085、2090`，说明 GSP 固件与 RM 初始化成功，这是第一关）；
   - `NVAccel` 日志出现 `headless check: ... MetalPluginName restored WITHOUT arming: apps get the NVIDIA Metal device, WindowServer stays on the display's GPU`；
   - `sysctl debug.nvaccel_headless` 为 `1`，且 `system_profiler SPDisplaysDataType` 里出现 N 卡的 Metal 支持项；
   - 内屏依然由 Intel 驱动且显示正常（有 Metal 加速）。

### 阶段 2：如果阶段 1 卡在 `heads 0 connectors 0`（日志出现 `getDisplays: none` + 每次开机多等 ~90 秒）——上 `NVRMFB` 单文件补丁
这时才真正需要“魔改”，只需按 **§3.4 改 `nvrm-fb.cpp` 一处**、按 **§4.3 只重编 `NVRMFB.kext`**，替换进官方 3.4.1 包、更新 `SHA256SUMS` 并重跑 `install.sh`（其余 kext、Metal 插件、GSP 固件全部不动）。
- 首次启动时如果想加 `-nvrmnoflip`（无头模式下非必需，仅防止意外点亮显示头走 zero-copy），**在 Windows 下写进 U 盘 `config.plist` 的 `boot-args` 再启动**（不要在 OpenCore 按 Space 试图编辑参数，Space 没这个功能）。
- **一键编译与安装命令（离线、零联网）**：把 `MX450-补丁包` 拷到 `~/MX450-补丁包`，离线 4 文件放在 `~/NullMothWork`（解压前），在终端运行（普通用户，不加 sudo）：
  ```bash
  bash ~/MX450-补丁包/scripts/build_nvrmfb_offline.sh \
    --offline "$HOME/NullMothWork" --work "$HOME/NullMothBuild"
  bash "$HOME/NullMothBuild"/stage-*/run_patched_install.sh
  ```
- **打好补丁后的预期日志**（用 `log show --last boot | grep -E 'NVRM|NVRMFB|NVAccel'` 或 `dmesg | grep -E 'NVRM'` 核对）：
  1. 不再出现只有 `getDisplays: none` 而没有属性发布的现象，改为出现 `ENUMERATED: 0 connected display(s) of 0 handle(s) -- headless nub`（4 次）和 `NVRM: boot guard cleared: NVKMS enumerated zero display handles on a headless GPU`；
  2. `auto-go: no display on any NVIDIA connector - not waiting for heads` 和 `auto-go: heads published mask 0x0 (0 of nvfbheads 4) after 0 s`（不再等 20 秒）；
  3. `boot hold RELEASED (no NVIDIA display head can arm yet; arming continues for a later hotplug)` 出现在 `accelerator level 1 ...` 日志**之前**（不再被那 10 秒 arm 重试卡住 WindowServer）；
  4. 几秒内出现 `NVAccel: headless check: no display on any NVIDIA connector and another GPU shows the desktop after N s -- MetalPluginName restored WITHOUT arming`（`early` 分支，而不是 `no NVIDIA display head` 死等分支）；
  5. 终端执行 `sysctl debug.nvaccel_headless debug.nvrmfb_guard_cleared` 应分别输出 `1` 和 `1`，`nvram -p | grep nullmoth` 中应看到 `nullmoth-nv-ok` 且**没有** `nullmoth-nv-starts`；
  6. `system_profiler SPDisplaysDataType` 同时列出 Intel Iris Xe（桌面内屏）和 NVIDIA GeForce（第二块 Metal 设备）。
- **如果打补丁后 `heads` 依然为 0 且 `debug.nvaccel_headless` 始终为 0**：检查日志里 `headlessDisplayOwner` 的 `owner` 是谁——如果写的是 `AppleIntelFramebuffer without a Metal accelerator` 或 `IONDRVFramebuffer`，说明问题不在 MX450，而在于**WhateverXe 没有给核显提供 Metal 加速器**（回到阶段 0 修核显 Metal，不要继续改 N 卡代码）。

---

## 7. 总体可行性评估（理性预期）

| 目标 | 可行性 | 需要的代价 / 风险 | 结论 |
|---|---|---|---|
| 让 MX450 被驱动“认到”并加载 kext | **高**（原生已支持） | 无 | 不用魔改 ID |
| 让 MX450 初始化 RM/GSP 成功 | **中等偏高** | Turing GSP + `nvrmsettle=10000` 在 TU117 上已被 `#104`/`#649` 验证；风险在 2 GB 显存型号首次实测与 256 MB BAR1 放置 | 大概率能初始化 |
| 让 MX450 与 WhateverXe 同时加载（AuxKC 共载） | **中等，比原先判断乐观** | `#649` 的共载失败主因是 `-L`（排除 SystemKC）；官方安装器参数正确且 3.3 后有 `kexts_lost` 保护；26.7.5 上待实测 | **值得直接试官方 3.4.1** |
| 让 MX450 成为无头第二块 Metal 设备（应用可选） | **中等** | 受 `heads 0 connectors 0`（`#800`/`#636`）与 TU117 整体低成功率影响；**很可能需要 §3.4 的小补丁**才能快速稳定出现；AMFI 参数与 AMFIAnchor 的协调必须做对 | **“魔改”主要发挥价值的地方，有明确源码方案** |
| 让 MX450 驱动内屏（2560×1600@120）或接管桌面 | **极低 / 当前不可行** | 硬件 muxless（内屏硬连 Intel）；`nmhybrid` 未在任何混合笔记本真机跑通且 panic；`nvfbigpu` 代理失效 | 不要投入 |
| 实现 Windows 式按负载自动切换 / Optimus | **不可行** | macOS 无此软件机制；插件每进程一个 Vulkan 设备；Apple 的自动图形切换依赖硬件 gmux 与 Apple 专有电源框架 | 死心 |
| 当 CUDA 计算卡跑深度学习/大模型 | **基本不可行（不是 CUDA）** | macOS 下无原生 CUDA；只能走 Metal 计算 / NVK；且 2 GB 显存极小 | 只能做 Metal compute 实验 |
| 日常稳定使用（睡眠唤醒、空闲断电、温度续航） | **偏低** | TU117 睡眠唤醒官方未修（`#159`）；RTD3 在 3.4.1 仍被后台进程阻止（`#672`）；N 卡可能常亮发热 | 适合当“玩票/验证”实验，不适合日常依赖 |

---

## 附：关键源码与资料位置索引

- 本地解包（只读，未执行）：
  - 3.4.1 包：`<作者本机临时目录>/oc-work\nullmoth-nvidia-3.4.1-extract-20261226\pkgroot\`
  - 仓库 clone：`<作者本机临时目录>/oc-work\research-1401-nvidia-20261226\repos\nvidia-macos-driver\`（main `9b26f25`）与 `…\1401\`（main `bd8844f`）
  - 精确 `v3.4.1` tag（commit `f2ca179b`）关键文件下载核对：`<作者本机临时目录>/oc-work\research-1401-nvidia-20261226\v341src\`
  - GitHub issue JSON 存档：`<作者本机临时目录>/oc-work\research-1401-nvidia-20261226\gh\`
- 关键在线链接：
  - 驱动仓库：https://github.com/nullmoth/nvidia-macos-driver （tag `v3.4.1`）
  - 1401：https://github.com/nullmoth/1401
  - `#649`（Iris Xe 9A49 + GTX 1650 TU117 无头 Metal 4 成功案例及 `-L` 失败命令）：https://github.com/nullmoth/nvidia-macos-driver/issues/649
  - `#800`（3.4.1 `heads 0 connectors 0` 白等 97 秒但最终 headless Metal 正常，根因分析在正文中）：https://github.com/nullmoth/nvidia-macos-driver/issues/800
  - `#636` / `#76` / `#135` / `#170` / `#104` / `#169` / `#159` / `#672` / `#673` / `#494`（同仓库 issue 编号）
  - HP ProBook 440 G8 MX450 EFI（同为 1F97+9A49 的失败样本，屏蔽了 IONDRVSupport）：https://github.com/xieqingyu-china/HP-ProBook-440-G8-1401-MX450-EFI
  - WhateverXe：https://github.com/b00t0x/WhateverXe 与 https://github.com/b00t0x/WhateverXe-Graphics （`tools/auxkc.sh`）
  - AMFIAnchor：https://github.com/b00t0x/AMFIAnchor （README 要求 Keep AMFI enabled；`Docs/Validation.md` 测过 stock AMFIPass 1.4.1）
  - `kmutil(8)` man page：`-x` = `--explicit-only`；`-L` = `--no-system-collection`（https://manp.gs/mac/8/kmutil ）
