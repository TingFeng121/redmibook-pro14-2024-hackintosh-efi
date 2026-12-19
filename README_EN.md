# EFI — Redmi Book Pro 14 2024 (Meteor Lake, Xe-LPG) for macOS Sequoia 15.x

[简体中文](README.md) | English

OpenCore EFI for **RedmiBook Pro 14 2024**, with Intel Core Ultra 5 125H, Meteor Lake Xe-LPG graphics (`8086:7D55`), an ELAN9048 touchpad at `PC00.I2C0.TPD0`, ALC256 audio and a four-microphone PDM array.

The graphics stack is a custom reverse-engineered port based on Linux i915. It uses no WhateverGreen. Metal is provided by the separately installed `XeGfxAccel`, together with the `XeGfx`, `XeGfxIntelFB` and `XeGfxAGDC` kexts. See the graphics section for what this repository actually includes.

> Snapshot from the internal disk EFI, 2026-12-20. macOS Sequoia 15.7.9 (24G830), OpenCore DBG-108 (2026-09-23), Lilu 1.7.2, AppleALC 1.9.8, IntelSSTDMIC 1.0.11, VoodooI2CHID 1.0.5, BTLEAdvFixup 0.9.14, AMFIPass 1.4.1 and SMCBatteryManager 1.3.8.

## Device status

### Working

| Device | Driver | Notes |
|---|---|---|
| Internal display | Custom `XeGfx / XeGfxAccel / XeGfxIntelFB / XeGfxAGDC` | 2880×1800 HiDPI, 120 Hz panel, optional 60 fps desktop pacing, PWM backlight and brightness control. These graphics components are installed separately. |
| Brightness keys | `SSDT-PNLF` + `BrightnessKeys` | F5/F6 |
| Wi-Fi | `ForbiddenItlwm` | Connected in testing. `AirportItlwm` is disabled in the OC configuration. `itlwm_he=1` remains in boot arguments. |
| Bluetooth | `IntelBluetoothFirmware` + `BlueToolFixup` + `BTLEAdvFixup` | Uses `-btleadv`. `IntelBTPatcher` is disabled. |
| Keyboard | `VoodooPS2Controller` | Keyboard only, with `ps2kbdonly=1`. The touchpad uses I2C. |
| Touchpad | `VoodooI2C` + `VoodooI2CHID 1.0.5` | `VoodooI2CHID105.kext` and both `-vi2c-force-polling` and `revcpu=1` are required on this setup. |
| USB | `RedmiXHCIPorts` | `USBToolBox` and `UTBMap` entries are disabled. |
| NVMe | `NVMeFix` | |
| Battery | `SMCBatteryManager 1.3.8` | Battery icon and capacity reporting. |
| Boot picker | `OpenCanopy` | GoldenGate theme, external picker and five-second timeout. |
| AirDrop | `BTLEAdvFixup` + `-btleadv` | Tested working on 2026-12-20. |
| Filesystem and runtime | `OpenHfsPlus / OpenRuntime` | |

### Working with limitations

| Device | Notes |
|---|---|
| Speakers and headphone output | `AppleALC 1.9.8`, ALC256, layout-id 11. Audio works after boot, but speakers become silent after using dictation and recover after a restart. Observed on 2026-12-19. The cause has not been identified. |
| Internal microphone | Custom `IntelSSTDMIC 1.0.11` using ACE 1.5, IPC4 and `sof-mtl.ri`, injected as `IntelSSTDMIC111.kext`. The four-microphone PDM array records through CoreAudio as `Built-in Microphone`. Voice input works, with the speaker issue noted above. |
| Desktop rendering | Metal works on the current machine using the separately installed `XeGfxAccel` (NMXAccel), zero-copy flipping and an autostart script. If activation fails or its protection disables it, the desktop falls back to software composition. Reduce Transparency and `xeintelfbhzdiv=2` may help with performance in that state. See the graphics section below. |
| Fonts and scrolling text | Under software composition, slight ghosting and weaker subpixel rendering than native are observed. |

### Unsupported

| Feature | Notes |
|---|---|
| Sleep and hibernation wake | `XeGfxIntelFB` does not implement `setPowerState`. Display state cannot be restored after sleep and a forced shutdown is needed. Consider `sudo pmset sleep 0` to disable system sleep while retaining display sleep. |
| HDMI and external displays | The custom framebuffer implements the internal eDP pipe A path only. DDI/DP output and hot-plug detection are not implemented. |

### Not yet verified

| Feature | Notes |
|---|---|
| Microphone gain pipeline | The gain-related silence regression observed in 1.0.6 has not been retested on 1.0.11. |
| Continuity, Handoff and Universal Clipboard | Not verified. AirDrop has been tested separately. |
| FaceTime and call noise reduction | The DMIC capture path has no DSP noise reduction. Call behavior has not been verified. |

## Boot arguments

The configured arguments under `NVRAM → Add → 7C436110…` are

```text
debug=0x100 ps2kbdonly=1 itlwm_he=1 -btleadv
ipc_control_port_options=0 amfi=0x80
-sstdmiclayout=7 -sstdmicgain=400
-vi2c-force-polling revcpu=1
```

- `-btleadv` enables the Bluetooth advertising fix with `BTLEAdvFixup`.
- `-sstdmiclayout=7` selects the built-in Meteor Lake four-microphone, 48 kHz layout. Without it the driver remains on the native HDA path with no sound.
- `-sstdmicgain=400` requests 400% microphone gain, the driver maximum. Since 1.0.6 this applies to the DSP GAIN module. The gain path remains subject to the unverified issue above.
- `-vi2c-force-polling revcpu=1` forces I2C HID polling, required for the touchpad on this setup.
- `ps2kbdonly=1` limits PS2 registration to the keyboard.
- `amfi=0x80` and `AMFIPass` support loading the custom unsigned kexts.
- `-v` is omitted for a quiet graphical boot.

## Custom graphics stack

The versions below are installed separately on the current machine in `/Library/Extensions/`. The repository contains only an older, disabled `XeGfx.kext` in the OC configuration. It does not include the graphics stack below or the desktop autostart script. Copying this EFI alone will not reproduce the current machine's graphics acceleration. The components must be obtained and installed separately. This repository does not currently provide an installation package or instructions for them.

```text
XeGfx          0.0.48   PCI/platform layer based on Linux i915
XeGfxAccel     0.9.6    acceleration and composition
XeGfxIntelFB   0.10.9   framebuffer, backlight, EDID, VBL and pacing
XeGfxAGDC      0.1.1    AGDC integration
```

- `XeGfxIntelFB` can lock itself after repeated attach failures. From another system or recovery, clear the counter with `nvram -d 7C436110-AB2A-4BBB-A880-FE41995C9F82:xeintelfb-starts`.
- Graphics driver changes require rebuilding AuxKC. Without a KDK, the current setup uses `kmutil create -n aux --volume-root / --allow-missing-kdk …`.

## Repository layout

```text
EFI/                          # Outer repository directory
└── EFI/                      # Copy this directory to the EFI partition root
    ├── BOOT/BOOTx64.efi
    └── OC/
        ├── config.plist      # Generated placeholder platform identifiers
        ├── ACPI/             # SSDTs and patched DSDT
        ├── Drivers/          # OpenRuntime, OpenHfsPlus and OpenCanopy
        ├── Kexts/            # 26 top-level bundles, 22 enabled entries across 18 bundles
        ├── Resources/        # GoldenGate theme
        └── Tools/            # OpenShell and NativeWindows
```

Generate your own platform identifiers before use.

## Usage notes

1. The AMI firmware does not use `bless` or Apple boot variables for this setup. Select `UEFI: <drive>` in the BIOS boot menu to start OpenCore.
2. A cold boot is recommended after changing EFI. I2C devices occasionally fail to enumerate after a warm restart.
3. If the touchpad fails, check that `-vi2c-force-polling` is present in the boot arguments.
4. After recovery-mode work, check the full `config.plist`, including boot arguments and ACPI/kext lists.

## Credits

OpenCorePkg, Lilu, VirtualSMC, VoodooI2C/VoodooPS2, AppleALC, itlwm and Intel Bluetooth firmware. Custom work includes the XeGfx graphics stack, the IntelSSTDMIC microphone driver based on reverse engineering SOF MTL IPC4, and other builds in this repository.
