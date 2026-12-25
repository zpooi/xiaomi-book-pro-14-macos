本目录：本机 OEM ACPI 全表（2026-12-25 从 Windows 注册表取得，只读存档）
=====================================================================

这里是这台 TIMI A34R / TM2129-02N（BIOS XMATG4B4P0209，OEM ID XMCC、OEM Table ID
XMCC2129）固件暴露的 16 张 ACPI 表的原始字节，加上 14 份 iasl 反编译文本（.dsl）。
只作只读资料：不放进任何 EFI、不参与引导；任何脚本都不在这里运行。

一、怎么拿到的（Windows 注册表，不需要 Linux 启动盘）
----------------------------------------------------
Windows 启动时把固件 ACPI 命名空间里的每张表原样缓存在注册表：
  HKLM\HARDWARE\ACPI\<表键>\<OEM ID>\<OEM Table ID>\<OEM Revision>
  值名 00000000（REG_BINARY），值内容就是该表原始字节。
本机 OEM ID = XMCC，OEM Table ID = XMCC2129。表键 = 签名去尾部空格并去重后的名字：
  DSDT、FADT、RSDT、SSDT，以及 12 张同签名 SSDT 的键 SSD1 … SSDC。
注意：键名 FADT 里的表签名是 FACP；键名 RSDT 里的表签名是 XSDT；注册表里的 FACS
键不是 AML 表（FACS 是固件 ACS 数据块），没有导出。

取法（管理员 PowerShell，只读；输出文件名按本目录命名规则整理）：
  $k = 'HKLM:\HARDWARE\ACPI'
  foreach ($t in 'DSDT','FADT','RSDT','SSD1','SSD2','SSD3','SSD4','SSD5','SSD6',
                  'SSD7','SSD8','SSD9','SSDA','SSDB','SSDC','SSDT') {
      $rev = (Get-ChildItem "$k\$t\XMCC\XMCC2129").PSChildName
      $b   = (Get-ItemProperty "$k\$t\XMCC\XMCC2129\$rev").'00000000'
      [IO.File]::WriteAllBytes("$t`_$rev.aml", $b)
  }
本目录文件名：<表键>_<OEMID>_<OEMTableID>_<OEMRev 8 位十六进制>.aml
例：DSDT_XMCC_XMCC2129_00000002.aml。

为什么以前只有 1 张：早先用 GetSystemFirmwareTable('ACPI','SSDT') 只能取到第一张 SSDT
（14,746 B，即本目录的 SSDT_XMCC_XMCC2129_00000000.aml），其余 12 张 SSDT 没取到；
注册表里 16 张都在。固件另有 8 张 PmRef CPU 表（Cpu0Ist/Cpu0Psd/Cpu0Cst/Cpu0Hwp/
ApIst/ApHwp/ApPsd/ApCst，_PSS/_PPC 的动态生成表）不常驻注册表，不属于本存档。

二、清单（16 张 AML 共 473,894 B；14 份 .dsl 共 3,270,881 B）
-------------------------------------------------------------
表键  OEM Rev      大小 B    SHA-256（完整值另见 SHA256SUMS.txt）
DSDT  0x00000002  345,398  66c1ff323a6d1c6126fb7843c314cf5ca0f1d35ec9f69bd9d43ca72a9cc17d6b
FADT  0x00000002      268  7d7d7a55e2ada162cc08d768b1bf53e0a638c87c873fcadd5afb457db0a6cb8b  (签名 FACP)
RSDT  0x00000002      268  481382c630fa314a7d42753e6148a29f5bbac48c1d0bc374e241e6e2215be781  (签名 XSDT)
SSD1  0x00003000    9,564  25db9a408419e02604521d0a1863a5714fe6ec6199e360de5686ad5214bd7cbc
SSD2  0x00001000   15,475  ac0df867a7bb92d6d863a9ad006be6daf0ef0c3fe6c610cd9c2b6bb4e4fc3a54
SSD3  0x00003000    6,719  106e3ab5a30113c01e16fa8795522b7706a15c777b850780903a75535a2ee36e
SSD4  0x00003000   13,056  3aea457c062a5e8efaa3fccb8a372bf5219dd005cb98d0a82c0f67cfff1a5121
SSD5  0x00001000   46,152  03ad01bb92947eebf8d1b5fea88dd058e658eaeee3639e0502ecc13dcc9ae90c
SSD6  0x00001000    1,915  680e1df591b843a59267e7f3bda2be7ac99b3fb6a7a12017a800eeea21346daa
SSD7  0x00001000    2,928  8b5c33a4f33e94608bfa8831667f06e927cef61dd9d5ff5a70472c708961e92b
SSD8  0x00000000      298  f2f5cf8f4f9c1f454221277af1b979c3bd0b672382e5df79a91478cb6bdf5166
SSD9  0x00003000    1,980  e46960ea62d4246797a7bc9459dc2afec8c3694a75ef5db0c315c5c50715562d
SSDA  0x00000002    3,331  e2f88710af51b2bb2cb8c749d7212ae36ab7c9d6203122bc4c2603174fd576eb
SSDB  0x00001000   11,548  220574b1e7fec9b1e2bda074ee8e84c0be5633b7d96f382203a32401bb9f6e51
SSDC  0x00001000      248  a6674d3f6e0a8f19ec3ce2e0092f3a888d2bf7bc77781136fc93c9a130204b89
SSDT  0x00000000   14,746  5e23abfcfa746fc2f7e87009afc55b5f627394634f2bdbeb9764886e44c79f5b

.dsl 是 ACPICA iasl 20260408（https://github.com/open-acpica/acpica/releases/tag/20260408）
`iasl -d` 对同名 .aml 的反编译输出；DSDT 的反编译文本 2,441,954 B。FADT/RSDT 是数据表，
没有 AML 也没有 .dsl。XML 校验、反编译都与原始 .aml 一一对应（文件名同前缀）。

三、每张表里有什么（只列与热/风扇/功耗/平台相关的要点）
------------------------------------------------------
DSDT  (345,398 B)  主命名空间。根作用域 RAPL 镜像：
                   OperationRegion (CPWR, SystemMemory, \_SB.PC00.GMHB () + 0x5000, 0x1000)，
                   Field: Offset(0x938) PWRU,4；Offset(0x9A0) PPL1,15 PL1E,1 CLP1,1
                   → MCHBAR+0x5938[3:0] = 功率单位指数 n（1/2^n W），MCHBAR+0x59A0 = PL1
                   （位 14:0 限额、15 enable、16 clamp）。OEM 的 SPL1()/RPL1()/GUAM()
                   用 GNVS 里的 PLVL/PLCS/PSCP 调这套字段，但这三个变量在 16 张表里
                   没有任何写入者（写者应在 Windows DTT 服务里），macOS 上不会自己生效。
                   另有 PEPD._DSM、GMHB()/HBUS 等；对 \_SB.PC00.LPCB.H_EC.CFAN、
                   \_SB.IETM、\_SB.PC00.TCPU、\_SB.PC00.NTGP、SEN1–5、WMID 等只有
                   External 引用——H_EC 在 16 张表里没有定义。
SSD1  (9,564 B)    Intel DTT 的 processor participant：PNVS（SystemMemory 0x69B2C000，
                   0x65 字节）、\_SB.PR00–PR0F 的 _PDC/_OSC/GCAP 与 APCT/APPT/APPS/HWPT、
                   ACM（INTC1025）、CPU0IST/APIST/CPU0CST 包。
SSD2  (15,475 B)   Intel DTT 主体（热管理/功率策略）。设备：IETM (INTC1040)、
                   TCPU（CPWR 镜像：0x5930–0x593A + 0xF40 的 PTD1/TRA1/PMX1/PMN1/
                   PTD2/TRA2/PMX2/PMN2，ACPI 里无人使用、无文档）、TFN1 (INTC1044)
                   风扇设备、CHRG (INTC1043)、TPWR (INTC1047)、BAT1 (INTC1050)、
                   SEN1–SEN5 (INTC1043)、TPCH。
                   方法：PPCC/NPCC（PPCC 按 ODV0 返回 mW 包：1→{0,25000,35000,48000,
                   48000,500}+{1,64000,64000,0,0,500}；2→{0,35000,35000,48000,48000,500}；
                   3→{0,15000,15000,48000,48000,500}；0x0B→{0,10500,35000,48000,48000,500}；
                   0x0D→{0,15000,15000,48000,48000,500}）、CPNU/CPL0–2/STDP/SPPC/PCCC/SPUR。
                   TFN1 有 _FPS（12 档）但 _FSL 是**空包**：没有 ACPI 风扇转速设定路径。
SSD3  (6,719 B)   PEG0–PEG3 PCIe 根端口：_STA/_INI/_PRT/_DSM/_PRW/_PS0/_PS3/_DSD、
                   L23D/DL23（L2/L3 链路电源）、HPME/HPEV（热插拔事件）。与散热无关。
SSD4  (13,056 B)  GFX0.DD01–DD2F 显示设备树（_ADR/_DCS/_DGS/_DSS：显示输出与
                   DisplayID/亮度类查询）。与散热无关。
SSD5  (46,152 B)  PC00.TXHC xHCI 及其 RHUB 端口、C2PW/C2PM（USB 端口电源），以及
                   带条件的 GFX0 _S3D/_PS0/_PS3（显卡 D3 电源切换）。与散热无关。
SSD6  (1,915 B)   TPM（INTC6000 / MSFT0101）。
SSD7  (2,928 B)   PTID（INT340E / PNP0C02）功耗/温度遥测桩：RPMD 返回 0x1A 字节全 0，
                   WPMD/ISPC/ENPC/RPCS/RPEC 均为桩；只有静态 TSD/OSD/PSD 包。没有风扇。
SSD8  (298 B)     只有 External 声明的空壳表。
SSD9  (1,980 B)   WMID（PNP0C14）WMI 设备。
SSDA  (3,331 B)   WCAM（摄像头）与 XHCI.RHUB.HS01–HS10 的 _UPC/_PLD（USB 端口能力与
                   物理位置）。与散热无关。
SSDB  (11,548 B)  PEG0.PEGP（独显 MX450 所在根端口）+ NXHC/NHUB/SS01–06 + WMI1/WMI2
                   （PNP0C14）+ _PSS 引用。与散热无关。
SSDC  (248 B)     MDSZ=0x1E0、PDSP（SystemIO 0xB2）、GPCD（SystemMemory 0x693E8000，
                   0x200 字节）、PCDE/HBID：小米私有的固件数据桥（写 0x17 到 0xB2 后
                   从 DBUF 取数据）。没有风扇字段。
SSDT  (14,746 B)  即早先的 SSDT-08：EC0/ADP1/BAT0/KBD0/PS2M/LID0/SLPB/AMW0/RBTN/UBTC/
                   CR01–03/TPD0；热区 TZ00/TZ01（_TMP/_CRT/_SCP，macOS 不消费）、
                   TMP1–5、DTPJ/XWEV/WH15、ECMB（0xFE802000，0x300 字节，只读状态字段）。
                   EC RAM 的 ACPI 字段（EC0 字段区）里没有任何风扇占空比/转速寄存器。

四、对温控的结论（细节见 ..\README.md 第 5 节、..\..\EFI-使用说明.md §5.11）
--------------------------------------------------------------------------
1. 16 张表里没有可用的 ACPI 风扇控制接口：TFN1 的 _FSL 为空包（无 _FIF/_FST 配套），
   PTID 只是遥测桩（RPMD 全 0），EC RAM 的 ACPI 字段里没有风扇寄存器，H_EC 在全部表里
   未定义。
2. OEM 的功耗限制来自 RAPL 镜像：DSDT CPWR.PWRU/PPL1(+PL1E/CLP1) 在 MCHBAR+0x5938/
   0x59A0；没有任何 OEM 表声明 PL2（MCHBAR+0x59A4）。本套件自制的 SSDT-PL1 用
   \PWRU 动态缩放写 PL1，SSDT-PL2 对 0x59A4 做 dword 读改写写 PL2——依据就是这张存档
   加 Linux RAPL/setPL/XE-PM 的位定义（见 ..\README.md §1）。
3. OEM 的 Windows 温控服务是 Intel DTT（SSD1/SSD2 的 IETM/TCPU/TFN1 等），靠 Windows
   驱动/服务读写 EC 与 MSR；macOS 下不运行，ACPI 里也没有能被 macOS 触发的风扇路径。
4. 仍未拿到的只有运行期 EC RAM 内容（需要只读 ec_sys dump，见 ..\README.md §5）。

五、校验与使用
--------------
- SHA256SUMS.txt：本目录 30 个数据文件（16 .aml + 14 .dsl）的 SHA-256，sha256sum 清单格式
  （`<hash> *<文件名>`，本机 Git Bash 的 sha256sum 默认二进制模式；`sha256sum -c` 与
  `verify-sha256.ps1` 都能读），在本目录执行 `sha256sum -c SHA256SUMS.txt` 校验。
  README.txt 本身不在清单内。
- 离线验证：温控\test\run_matrix.py 的 OEM 命名空间检查把 16 张 .aml 与自制的
  SSDT-PL1/SSDT-PL2/harness 一起交给 ACPICA acpiexec 20260408 加载，结果 17 张 AML
  装载成功、无 AE_ALREADY_EXISTS 或名字冲突（见 ..\test\matrix.out）。
- 这些表被当作不可信数据只读解析（iasl -d / acpiexec 加载）；没有在本机或任何环境
  执行过其中方法以外的写操作。

六、变更记录
------------
2026-12-25  目录建立；原 README（“等 Linux 导出全表”）作废，改为本版。16 张 OEM 表
            与 14 份 .dsl 从 oc-work\acpi-full（注册表导出 + iasl -d）复制入库；
            新增 SHA256SUMS.txt。
