# RedmiBook Pro 14 2024 (Core Ultra 5 125H) Hackintosh EFI — 显卡加速求助

本仓库公开一份可在 **RedmiBook Pro 14 2024 / Intel Core Ultra 5 125H（Meteor Lake）/ macOS Sequoia 15.x** 上完成开机、Wi-Fi、蓝牙的 OpenCore EFI。目标：请社区协助把 **核显（Intel Arc / Meteor Lake GT2）驱动起来**，实现图形加速。

> EFI 已脱敏：`config.plist` 中的序列号、MLB、SystemUUID、ROM 已置零，`PlatformInfo/Automatic = true`。请勿直接复用公开身份信息，实际使用时让 OpenCore 自动生成或自行生成唯一值。

## 硬件与软件

| 项目 | 信息 |
| --- | --- |
| 机型 | RedmiBook Pro 14 2024 |
| CPU | Intel Core Ultra 5 125H，Meteor Lake，14 核 18 线程 |
| 核显 | Intel Arc Graphics（Meteor Lake GT2） |
| 屏幕 | 14"，2880 × 1800，120Hz |
| 内存 / 存储 | 16GB / 32GB LPDDR5x；PCIe 4.0 NVMe |
| 系统 | macOS Sequoia 15.x（kext 配置主要限定 Darwin 24.6.0） |
| 引导 | OpenCore，UEFI 驱动 OpenRuntime + OpenHfsPlus |

## 当前状态

| 功能 | 状态 | 依据 |
| --- | --- | --- |
| 开机进入系统 | ✅ 可用 | 当前 EFI 即从可正常启动的机器上导出 |
| NVMe / 安装盘 | ✅ 可用 | config `#Build` 备注：`restore NVMe, remove cpus=1` |
| Wi-Fi | ✅ 可用 | AirportItlwm 2.4.0，`itlwm_he=1` 等 boot-args |
| 蓝牙 | ✅ 可用 | IntelBluetoothFirmware 2.5.0 + IntelBTPatcher 2.5.0 + BlueToolFixup 2.7.2 |
| 键盘 | ✅ 可用 | VoodooPS2Controller 2.3.7 + VoodooPS2Keyboard（`ps2kbdonly=1`） |
| 触控板 / USB 地图 | ⚠️ 未确认 | `EFI/diag.sh` 就是为此排查留下的诊断脚本 |
| 显卡加速 | ❌ 不可用 | XeGfx 0.0.47 已放入但 `Enabled=false`；仅 UEFIGraphicsFB 1.0.0 在 24.6.0 启用 |

## 显卡相关的关键配置

`EFI/OC/config.plist` 中的现状：

- 已放入 `XeGfx.kext` v0.0.47（含 `Resources/mtl_guc_70.bin`），但 **Kernel/Add 中 Enabled = false**，MinKernel 24.0.0 / MaxKernel 24.99.99。
- `UEFIGraphicsFB.kext` v1.0.0 已启用，但限制 MinKernel = MaxKernel = 24.6.0。
- `DeviceProperties/Add` 为空，**没有** framebuffer / device-id 注入，也没有 WhateverGreen。
- 当前 boot-args：

  ```
  -v keepsyms=1 debug=0x100 io=0x1f ps2kbdonly=1 itlwm_he=1 itlwm_mtl_internal_aux=1 ipc_control_port_options=0
  ```

- 已启用的重要 Kernel quirk：`AppleCpuPmCfgLock`、`AppleXcpmCfgLock`、`AppleXcpmExtraMsrs`、`DisableIoMapper`、`ProvideCurrentCpuInfo` 等。
- config 备注原文：

  ```
  Redmi 125H Recovery UI breakthrough 2026-11-29: restore NVMe, remove cpus=1, disable XHCI(0:14:0), DummyPowerManagement=True, io=0x0c
  ```

## 希望社区帮忙确认

1. Meteor Lake GT2 在 Sequoia 15.x 上是否已有可用的加速路径；XeGfx 0.0.47 的正确启用方式、内核版本限制和必需 boot-args。
2. 是否需要额外的 WhateverGreen / framebuffer 注入 / GUC firmware 配置，或必须替换掉 UEFIGraphicsFB。
3. 启用 XeGfx 后黑屏、卡苹果标志、进系统无加速等具体现象，分别该如何抓取有效日志定位。
4. （次要）触控板 I2C 与 USB 端口映射的后续完善方向。

## 如何复现与提供反馈

1. **先备份你自己的 EFI**，不要直接覆盖日常可用的引导盘。
2. 将本仓库 `EFI` 目录放到 EFI 分区；如需测试显卡，把 `Kernel/Add` 里的 `XeGfx.kext` 改为 `Enabled = true`。
3. 无法进系统时，用 OpenShell 或另一块启动盘恢复备份的 config.plist。
4. 请附上以下信息，便于定位：

```sh
log show --last 10m --style compact 2>/dev/null | grep -iE "XeGfx|IOGraphics|framebuffer|guc|drm|Intel" > ~/Desktop/gpu-log.txt
ioreg -l -w0 2>/dev/null | grep -iE "Display|Framebuffer|VGA|Intel" > ~/Desktop/gpu-ioreg.txt
system_profiler SPDisplaysDataType > ~/Desktop/gpu-sp.txt
```

反馈时请说明：macOS 具体版本（含 build）、XeGfx 是否启用、失败发生阶段（OpenCore 阶段 / 苹果标志 / 登录界面 / 进系统后）、以及上述日志文件。USB / 触控板问题可运行 `sh /Volumes/EFI/EFI/diag.sh`，它会把 `diag-*.txt` 写到 EFI 分区。

## 目录结构

```
EFI/
├── BOOT/BOOTx64.efi
└── OC/
    ├── OpenCore.efi
    ├── config.plist              # 已脱敏
    ├── ACPI/                     # DSDT/SSDT/APIC 补丁，含启用与未启用项
    ├── Drivers/                  # OpenRuntime.efi, OpenHfsPlus.efi
    ├── Kexts/                    # Wi-Fi/蓝牙/PS2/NVMe/XeGfx/UEFIGraphicsFB 等
    └── Tools/OpenShell.efi
diag.sh                           # USB/I2C/内核日志诊断脚本
```

只上传当前生效的 `config.plist`；历史 `config.plist.bak-*` 等备份文件不在此仓库中。各 kext / 驱动的版权与许可证归原作者所有。
