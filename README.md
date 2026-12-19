# EFI — Redmi Book Pro 14 2024 (Meteor Lake, Xe-LPG) for macOS Sequoia 15.x

简体中文 | [English](README_EN.md)

OpenCore EFI for **RedmiBook Pro 14 2024**（Intel Core Ultra 5 125H，Meteor Lake，核显 Xe-LPG `8086:7D55`，ACPI 设备名 `PC00.I2C0.TPD0` ELAN9048 触控板，ALC256 声卡，4×PDM 数字麦克风阵列）。

本 EFI 的最大特点：**核显采用自研逆向驱动栈**（Linux i915 移植，非方案抄写），因此`显卡`相关条目与常见 Intel EFI 不同——没有 WhateverGreen，Metal 加速由自研 `XeGfxAccel` 提供，配合 `XeGfx / XeGfxIntelFB / XeGfxAGDC` 系列 kext。

> 状态快照：2026-12-20（同步自内置盘正在使用的 EFI），macOS Sequoia 15.7.9 (24G830)，OpenCore DBG-108 (2026-09-23)，Lilu 1.7.2，AppleALC 1.9.8，IntelSSTDMIC 1.0.11，VoodooI2CHID 1.0.5，BTLEAdvFixup 0.9.14，AMFIPass 1.4.1，SMCBatteryManager 1.3.8

---

## 驱动状态

### ✅ 完全驱动

| 设备 | 驱动 | 说明 |
|------|------|------|
| 核显显示输出 | 自研 `XeGfx / XeGfxAccel / XeGfxIntelFB / XeGfxAGDC` | 2880×1800 HiDPI、120Hz 面板（桌面可分频至 60fps）、背光 PWM、亮度调节 |
| 亮度快捷键 | `SSDT-PNLF` + `BrightnessKeys` | F5/F6 |
| Wi-Fi | 可用（实测已联网）。OC 配置中 `AirportItlwm` 条目已禁用，`ForbiddenItlwm` 启用 | 保留 `itlwm_he=1` |
| 蓝牙 | `IntelBluetoothFirmware` + `BlueToolFixup` + `BTLEAdvFixup`（boot-arg `-btleadv`） | `IntelBTPatcher` 条目已禁用 |
| 键盘 | `VoodooPS2Controller`（仅键盘注入） | `ps2kbdonly=1`，触控板走 I2C |
| 触控板 | `VoodooI2C` + `VoodooI2CHID 1.0.5`（`VoodooI2CHID105.kext`） | **必须** `-vi2c-force-polling revcpu=1`（见下文） |
| USB | `RedmiXHCIPorts` | `USBToolBox` / `UTBMap` 条目已禁用 |
| NVMe | `NVMeFix` | |
| 电池状态 | `SMCBatteryManager 1.3.8` | 菜单栏电池图标、容量上报 |
| 引导 UI | `OpenCanopy`（GoldenGate 主题，`PickerMode=External`） | 图形引导选择界面，5 秒超时 |
| AirDrop | `BTLEAdvFixup` + boot-arg `-btleadv` | 可用（2026-12-20 实测） |
| 文件系统 | `OpenHfsPlus / OpenRuntime` | |

### ⚠️ 够用（可用但有已知限制）

| 设备 | 说明 |
|------|------|
| 扬声器/耳机输出 | `AppleALC 1.9.8`（ALC256，layout-id 11）。开机正常；使用一次语音输入（听写）后扬声器无声，重启恢复（2026-12-19 实测，原因未定位） |
| 内置麦克风 | 自研 `IntelSSTDMIC 1.0.11`（ACE 1.5 + IPC4 + `sof-mtl.ri` 固件；OC 注入 `IntelSSTDMIC111.kext`），DSP 直采 4 麦 PDM 阵列 → CoreAudio `Built-in Microphone`。**能正常收音**（语音输入可用）；注意它会触发上表的扬声器无声问题 |
| 桌面渲染 | 当前机器上 **Metal 加速可用**：另行安装的 `XeGfxAccel`（NMXAccel）提供 Metal 管线和零拷贝翻页，由另行安装的开机自启脚本激活。熔断或未激活时回退软件合成（CompositorSW），可配合“减少透明度”与 `xeintelfbhzdiv=2`（120→60fps）缓解卡顿。显卡组件的交付范围见下文 |
| 字体/弹幕渲染 | 软件合成下轻微重影/亚像素表现弱于原生 |

### ❌ 不支持

| 项目 | 说明 |
|------|------|
| 睡眠 / 休眠唤醒 | ❌ **不支持**：`XeGfxIntelFB` 未实现 `setPowerState`，睡眠后显示状态无法恢复（黑屏需强制断电）。建议 `sudo pmset sleep 0` 关闭系统睡眠、仅保留关屏 |
| HDMI / 外接显示输出 | ❌ **不支持**：自研 FB 仅实现 pipe A 内屏 eDP 路径，未实现 DDI / DP 输出与热插拔检测 |

### ❓ 尚未验证

| 项目 | 说明 |
|------|------|
| 麦克风增益管线 | 1.0.6 的 GAIN 增益静音回归在当前 1.0.11 上是否已修复：未复测 |
| 连续互通（接力 / 通用剪贴板等） | 未验证（AirDrop 已确认可用，见上表） |
| FaceTime / 通话降噪 | DMIC 直采不含 DSP 降噪，未验证 |

---

## 关键 boot-args（config `NVRAM → Add → 7C436110…`）

```
debug=0x100 ps2kbdonly=1 itlwm_he=1 -btleadv
ipc_control_port_options=0 amfi=0x80
-sstdmiclayout=7 -sstdmicgain=400
-vi2c-force-polling revcpu=1
```

- `-btleadv`：配合 `BTLEAdvFixup`，启用蓝牙广播修复
- `-sstdmiclayout=7`：选择内置 layout 7（RedmiBook Pro / Meteor Lake，4 麦 48kHz）。不用它则驱动留在原生 HDA 路径（无声）
- `-sstdmicgain=400`：麦克风增益百分比（驱动上限 400，即 4×/+12dB），1.0.6 起作用于 DSP GAIN 模块
- `-vi2c-force-polling revcpu=1`：**触控板必需**，强制 I2C HID 轮询模式；丢失则触控板不枚举
- `ps2kbdonly=1`：PS2 只注册键盘
- `amfi=0x80` + `AMFIPass`：加载自研未签名 kext 所需
- 故意**不带** `-v`：保持图形化安静启动

## 自研核显驱动栈说明

以下版本是当前机器系统中另行安装的组件。仓库仅包含 OC 中已禁用的旧版 `XeGfx.kext`，不包含下列显卡驱动栈和桌面自启脚本。仅复制本仓库的 EFI 不能复现当前机器的显卡加速状态，另行获取并安装这些组件后才可尝试复现；本仓库目前未提供安装包和安装步骤。

```
/Library/Extensions/（运行中实际加载的版本；OC 里 0.0.47 的 XeGfx.kext 条目已禁用）：
  XeGfx          0.0.48   PCI/平台层（仿 Linux i915）
  XeGfxAccel     0.9.6    加速/合成辅助
  XeGfxIntelFB   0.10.9   帧缓冲（背光、EDID、VBL 活动门控、刷新分频）
  XeGfxAGDC      0.1.1    AGDC 对接
```

- `XeGfxIntelFB` 带自启动保险丝：连续多次 attach 失败会自锁，此时在另一系统/恢复模式执行
  `nvram -d 7C436110-AB2A-4BBB-A880-FE41995C9F82:xeintelfb-starts` 解锁
- 显卡驱动改动后需重建 AuxKC（无 KDK 用 `kmutil create -n aux --volume-root / --allow-missing-kdk …`）

## 目录

```
EFI/                          # 仓库中的外层目录
└── EFI/                      # 复制此目录到 EFI 分区根目录
    ├── BOOT/BOOTx64.efi
    └── OC/
        ├── config.plist      # 平台序列号为生成的占位值，请自行重新生成
        ├── ACPI/             # SSDT / 补丁版 DSDT（TPDINIT、PNLF、USB 映射等）
        ├── Drivers/          # OpenRuntime / OpenHfsPlus / OpenCanopy
        ├── Kexts/            # 26 个顶层 kext；config 启用 22 条，涉及 18 个顶层 kext
        ├── Resources/        # GoldenGate 主题
        └── Tools/            # OpenShell / NativeWindows
```

## 使用注意

1. **AMI 固件不认 `bless`/Apple 启动变量**：装好后需在 BIOS 启动菜单手动选择 `UEFI: <盘符>`（OpenCore）；换盘引导同理
2. 修改 EFI 后建议**冷启动**（关机再开机）；热重启偶发 I2C 设备不枚举
3. 触控板失效先检查 boot-args 是否含 `-vi2c-force-polling`
4. 恢复模式操作后务必全量核对 `config.plist`（boot-args 与 ACPI/Kexts 列表易被回退）

## 致谢

OpenCorePkg、Lilu、VirtualSMC、VoodooI2C/VoodooPS2、AppleALC、itlwm、Intel Bluetooth firmware；
自研部分：XeGfx 显卡栈、IntelSSTDMIC 麦克风驱动（SOF MTL IPC4 逆向实现）、以及本仓库其余构建产物。
