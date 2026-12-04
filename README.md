# RedmiBook Pro 14 2024 (Core Ultra 5 125H) OpenCore EFI 适配记录

本仓库记录一份可在 **RedmiBook Pro 14 2024 / Intel Core Ultra 5 125H（Meteor Lake）/ macOS Sequoia 15.x** 上完成开机、Wi-Fi、蓝牙的 OpenCore EFI。当前核显尚未实现完整图形加速，但已有轻微效果；相关配置与调试入口如下。

> EFI 已脱敏：`config.plist` 中的序列号、MLB、SystemUUID、ROM 已置零，`PlatformInfo/Automatic = true`。请勿直接复用公开身份信息，实际使用时让 OpenCore 自动生成或自行生成唯一值。
>
> 当前同步版本：**2026-12-03 23:50 备份（AppleALC 部署前的上一版）**。本版不包含 AppleALC / 声卡 device-id、layout-id 注入。

## 硬件与软件

| 项目 | 信息 |
| --- | --- |
| 机型 | RedmiBook Pro 14 2024 |
| CPU | Intel Core Ultra 5 125H，Meteor Lake，14 核 18 线程 |
| 核显 | Intel Arc Graphics（Meteor Lake GT2） |
| 屏幕 | 14"，2880 × 1800，120Hz |
| 内存 / 存储 | 16GB / 32GB LPDDR5x；PCIe 4.0 NVMe |
| 系统 | macOS Sequoia 15.x（kext 配置主要限定 Darwin 24.6.0） |
| 引导 | OpenCore，UEFI 驱动 OpenRuntime + OpenHfsPlus；启用 OpenCanopy 启动主题 |

## 当前状态

| 功能 | 状态 | 依据 |
| --- | --- | --- |
| 开机进入系统 | ✅ 可用 | 当前 EFI 即从可正常启动的机器上导出 |
| NVMe / 安装盘 | ✅ 可用 | config `#Build` 备注：`restore NVMe, remove cpus=1` |
| Wi-Fi | ✅ 可用 | AirportItlwm 2.4.0，`itlwm_he=1` 等 boot-args |
| 蓝牙 | ✅ 可用 | IntelBluetoothFirmware 2.5.0 + IntelBTPatcher 2.5.0 + BlueToolFixup 2.7.2 |
| 键盘 | ✅ 可用 | VoodooPS2Controller 2.3.7 + VoodooPS2Keyboard（`ps2kbdonly=1`） |
| 触控板 | ✅ 可用 | VoodooI2C 2.9.1 + VoodooI2CHID 1.0 + `DSDT-REDMI-TPDINIT.aml` / `SSDT-REDMI-TPDINIT.aml`，配合 `-vi2c-force-polling` |
| 亮度键 | ✅ 可用 | `SSDT-PNLF.aml` + BrightnessKeys.kext（Fn 亮度键） |
| CPU 名称 | ✅ 可用 | RestrictEvents.kext + `revcpu=1` / `revcpuName`，`ProcessorType = 3841` |
| USB 端口映射 | ⚠️ 未确认 | RedmiXHCIPorts.kext 启用；USBToolBox / UTBMap 放入但未启用；随 EFI 附有 `EFI/diag.sh` 诊断脚本 |
| 显卡加速 | ⚠️ 部分效果 | XeGfx 0.0.47 仍未启用；`amfi=0x80` 与 UEFIGraphicsFB 组合下观察到轻微加速效果 |

## 显卡相关的关键配置

`EFI/OC/config.plist` 中的现状：

- 已放入 `XeGfx.kext` v0.0.47（含 `Resources/mtl_guc_70.bin`），但 **Kernel/Add 中 Enabled = false**，MinKernel 24.0.0 / MaxKernel 24.99.99。
- `UEFIGraphicsFB.kext` v1.0.0 已启用，但限制 MinKernel = MaxKernel = 24.6.0。
- `DeviceProperties/Add` 为空，**没有** framebuffer / device-id 注入，也没有 WhateverGreen。
- 当前 boot-args：

  ```
  keepsyms=1 debug=0x100 io=0x1f ps2kbdonly=1 itlwm_he=1 itlwm_mtl_internal_aux=1 ipc_control_port_options=0 amfi=0x80 -vi2c-force-polling revcpu=1
  ```

- 2026-12-03 起新增 `amfi=0x80`；此后同步的上一版又加入 `-vi2c-force-polling revcpu=1` 并移除 `-v`。XeGfx 仍保持 `Enabled=false`，但核显观察到轻微加速效果，具体生效路径待确认。
- 本版 ACPI 使用 `DSDT-REDMI-TPDINIT.aml` / `SSDT-REDMI-TPDINIT.aml`（原生 Goodix I2C HID 初始化）替代此前的 `SSDT-TPD0-APIC.aml`；`SSDT-TPD0-APIC.aml` 仍保留在目录中但设为禁用。
- 已启用的重要 Kernel quirk：`AppleCpuPmCfgLock`、`AppleXcpmCfgLock`、`AppleXcpmExtraMsrs`、`DisableIoMapper`、`ProvideCurrentCpuInfo` 等。
- config 备注原文：

  ```
  Redmi 125H Recovery UI breakthrough 2026-11-29: restore NVMe, remove cpus=1, disable XHCI(0:14:0), DummyPowerManagement=True, io=0x0c
  ```

## 待验证的技术点

1. Meteor Lake GT2 在 Sequoia 15.x 上的完整加速路径；`amfi=0x80` 与 UEFIGraphicsFB 的作用边界。
2. XeGfx 0.0.47 的启用方式、内核版本限制和必需 boot-args。
3. WhateverGreen / framebuffer 注入 / GUC firmware 配置与 UEFIGraphicsFB 的取舍。
4. （次要）USB 端口映射与触控板手势的进一步完善。

## 复现与日志采集

1. **先备份你自己的 EFI**，不要直接覆盖日常可用的引导盘。
2. 将本仓库 `EFI` 目录放到 EFI 分区；如需测试显卡，把 `Kernel/Add` 里的 `XeGfx.kext` 改为 `Enabled = true`。
3. 无法进系统时，用 OpenShell 或另一块启动盘恢复备份的 config.plist。
4. 记录以下信息：

```sh
log show --last 10m --style compact 2>/dev/null | grep -iE "XeGfx|IOGraphics|framebuffer|guc|drm|Intel" > ~/Desktop/gpu-log.txt
ioreg -l -w0 2>/dev/null | grep -iE "Display|Framebuffer|VGA|Intel" > ~/Desktop/gpu-ioreg.txt
system_profiler SPDisplaysDataType > ~/Desktop/gpu-sp.txt
```

问题记录建议包含：macOS 具体版本（含 build）、XeGfx 是否启用、失败发生阶段（OpenCore 阶段 / 苹果标志 / 登录界面 / 进系统后）、以及上述日志文件。USB 问题可运行 `sh /Volumes/EFI/EFI/diag.sh`，它会把 `diag-*.txt` 写到 EFI 分区。

## 更新记录

- 2026-12-04：同步 2026-12-03 23:50 的上一版 EFI（AppleALC 部署前）。增量改动：触控板改为 `DSDT/SSDT-REDMI-TPDINIT.aml` 原生 Goodix I2C HID 初始化并更新 VoodooI2CHID；加入 `SSDT-PNLF.aml` + BrightnessKeys 支持亮度键，RestrictEvents 修正 CPU 名称；启用 OpenCanopy 主题及 GoldenGate 资源；boot-args 调整为 `keepsyms=1 ... amfi=0x80 -vi2c-force-polling revcpu=1`（移除 `-v`），`ProcessorType = 3841`。`config.plist` 已按仓库惯例脱敏。此版未重新运行 ocvalidate。
- 2026-12-03：新增 VoodooI2C 2.9.1（含 VoodooGPIO / VoodooInput / VoodooI2CServices）、VoodooI2CHID 1.0 与 `SSDT-TPD0-APIC.aml`，触控板可用；`config.plist` 的 boot-args 增加 `amfi=0x80`；核显观察到轻微加速效果。ocvalidate 校验结果：`No issues found`。
- 2026-12-02：初始公开版本，开机 / NVMe / Wi-Fi / 蓝牙 / 键盘可用，XeGfx 未启用。

## 目录结构

```
EFI/
├── BOOT/BOOTx64.efi
└── OC/
    ├── OpenCore.efi
    ├── config.plist              # 已脱敏
    ├── ACPI/                     # DSDT/SSDT/APIC 补丁，含 TPDINIT / PNLF / APIC 等
    ├── Drivers/                  # OpenRuntime.efi, OpenHfsPlus.efi, OpenCanopy.efi
    ├── Kexts/                    # Wi-Fi/蓝牙/PS2/I2C 触控板/NVMe/XeGfx/UEFIGraphicsFB/BrightnessKeys/RestrictEvents 等
    ├── Resources/                # OpenCanopy GoldenGate 主题资源
    └── Tools/OpenShell.efi
diag.sh                           # USB/内核日志诊断脚本
```

只上传当前生效的 `config.plist`；历史 `config.plist.bak-*`、`config.pre-*.plist` 等备份文件不在此仓库中。各 kext / 驱动的版权与许可证归原作者所有。
