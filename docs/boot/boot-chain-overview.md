# Boot Chain Overview

This document describes the complete boot chain for cubieBSD on the
Cubieboard (Allwinner A10). Each stage is responsible for initializing
hardware, loading the next stage, and handing off control.

See [ADR-003](../../decisions/003-boot-method.md) for the architectural
decision behind this boot method choice.

## Boot Chain Diagram

```
 Power On
    |
    v
+------------------+     0xFFFF0000 (32KB on-chip ROM)
|      BROM        |     Burned into silicon, cannot be modified
|  (Boot ROM)      |     Checks SD card sector 16 for eGON.BT0 header
+--------+---------+
         |
         | Loads eGON.BT0 image from SD sector 16 (8KB) to SRAM A1
         v
+------------------+     0x00000000 (SRAM A1, 32KB)
|       SPL        |     sunxi-spl.bin (part of u-boot-sunxi-with-spl.bin)
|  (Secondary      |     Initializes DRAM controller, clocks, power
|   Program        |     Loads U-Boot proper from SD (~sector 80)
|   Loader)        |
+--------+---------+
         |
         | Loads U-Boot to DRAM
         v
+------------------+     0x4A000000 (DRAM)
|     U-Boot       |     Full bootloader with shell, drivers, EFI subsystem
|   (EFI mode)     |     Built from source with CONFIG_EFI_LOADER=y
|                  |     Discovers EFI/BOOT/BOOTARM.EFI on FAT partition
+--------+---------+
         |
         | EFI boot: loads and runs BOOTARM.EFI
         v
+------------------+
|   loader.efi     |     FreeBSD loader(8) compiled as EFI application
|  (FreeBSD        |     Reads /boot/loader.conf from UFS root
|   EFI Loader)    |     Loads kernel and DTB
+--------+---------+
         |
         | Loads DTB + kernel
         v
+------------------+     Device Tree Blob
|       DTB        |     sun4i-a10-cubieboard.dtb
| (Device Tree     |     Hardware description passed to kernel
|  Blob)           |
+--------+---------+
         |
         | DTB pointer passed via register
         v
+------------------+
|  FreeBSD Kernel  |     /boot/kernel/kernel
|                  |     Receives DTB, initializes drivers
|                  |     Mounts root filesystem (UFS)
|                  |     Starts /sbin/init
+------------------+
```

## Stage Details

### 1. BROM (Boot ROM)

| Property         | Value                                      |
|------------------|--------------------------------------------|
| Location         | On-chip ROM at 0xFFFF0000                  |
| Size             | 32KB                                       |
| Loaded by        | Hardware reset (ARM high vectors mode)     |
| Loads from       | SD card sector 16 (8KB byte offset)        |
| Loads to         | SRAM A1 at 0x00000000                      |
| Initializes      | Basic SoC clocks, checks boot media        |
| Hands off to     | SPL if eGON.BT0 header is valid            |

The BROM is mask-programmed into the Allwinner A10 silicon. On power-on
reset, the ARM core fetches its first instruction from 0xFFFF0000 (high
vectors mode). The BROM checks for a valid boot image on the SD card by
reading sector 16 and verifying the eGON.BT0 magic bytes and checksum.
If the SD card check fails, the BROM tries the onboard NAND flash next.
If neither has a valid eGON image, the BROM falls back to FEL mode (USB
boot/recovery).

See [brom-details.md](brom-details.md) for full details.

### 2. SPL (Secondary Program Loader)

| Property         | Value                                      |
|------------------|--------------------------------------------|
| Location         | SD card sector 16 (8KB byte offset)        |
| Size             | Up to 24KB (SRAM A1 constraint)            |
| Loaded by        | BROM                                       |
| Loads from       | SD card ~sector 80 (40KB byte offset)      |
| Loads to         | DRAM at 0x4A000000                         |
| Initializes      | DRAM controller, PLL clocks, PMIC (AXP209) |
| Hands off to     | U-Boot proper                              |

The SPL is the first stage of U-Boot (sunxi-spl.bin). It is severely
size-constrained because it must fit entirely in SRAM A1 (32KB). Its
primary job is to initialize the DRAM controller so that the much larger
U-Boot proper can be loaded into main memory. On the Cubieboard, the SPL
also configures the AXP209 power management IC over I2C to supply the
correct voltages.

### 3. U-Boot (EFI Mode)

| Property         | Value                                      |
|------------------|--------------------------------------------|
| Location         | SD card ~sector 80 (40KB byte offset)      |
| Size             | ~400KB typical                             |
| Loaded by        | SPL                                        |
| Loads from       | FAT partition on SD card                   |
| Loads to         | Various DRAM addresses                     |
| Initializes      | Full hardware: MMC, USB, network, display  |
| Hands off to     | loader.efi via EFI boot                    |

U-Boot is a full-featured bootloader with an interactive shell, scripting
support, and extensive driver coverage. For cubieBSD, U-Boot is built from
source with `CONFIG_EFI_LOADER=y` and `CONFIG_EFI_GRUB_ARM32_WORKAROUND=y`
enabled, which activates U-Boot's built-in EFI subsystem with proper cache
flushing for 32-bit ARM. On boot, U-Boot's EFI subsystem automatically looks for
`EFI/BOOT/BOOTARM.EFI` on the FAT partition and runs it — no boot.scr
is needed.

See [ADR-002](../../decisions/002-bootloader.md) for the bootloader decision and
[uboot-for-cubieboard.md](uboot-for-cubieboard.md) for build
instructions and configuration.

### 4. loader.efi (FreeBSD EFI Loader)

| Property         | Value                                      |
|------------------|--------------------------------------------|
| Location         | `EFI/BOOT/BOOTARM.EFI` on FAT partition   |
| Size             | ~300KB typical                             |
| Loaded by        | U-Boot EFI subsystem                       |
| Loads from       | UFS root partition (FreeBSD slice)         |
| Loads to         | DRAM addresses per loader(8)               |
| Initializes      | FreeBSD boot environment, loader variables |
| Hands off to     | FreeBSD kernel with DTB pointer            |

loader.efi is FreeBSD's `loader(8)` compiled as an EFI application. It uses
EFI services (provided by U-Boot's EFI subsystem) for console I/O, disk
access, and memory management. It reads `/boot/loader.conf` from the UFS
root partition, loads the kernel and the device tree blob, and passes
control to the kernel.

This is the same loader used on aarch64 and x86 EFI systems, making the
boot flow consistent across FreeBSD platforms and directly transferable
to Linux EFI boot workflows.

See [loader-efi.md](loader-efi.md) for details.

### 5. DTB (Device Tree Blob)

| Property         | Value                                      |
|------------------|--------------------------------------------|
| Location         | /boot/dtb/sun4i-a10-cubieboard.dtb         |
| Size             | ~20KB typical                              |
| Loaded by        | loader.efi                                 |
| Consumed by      | FreeBSD kernel                             |

The device tree blob is a binary representation of the board's hardware
layout. It tells the kernel what peripherals exist, at what addresses,
with what interrupts, and how they are connected. The DTB for the
Cubieboard describes the A10 SoC, DRAM, MMC controllers, USB, SATA,
Ethernet, GPIO, I2C buses, and more.

### 6. FreeBSD Kernel

| Property         | Value                                      |
|------------------|--------------------------------------------|
| Location         | /boot/kernel/kernel on UFS root partition  |
| Loaded by        | loader.efi                                 |
| Receives         | DTB blob pointer in register r2            |
| Initializes      | MMU, drivers, virtual memory, scheduler    |
| Mounts           | Root filesystem per vfs.root.mountfrom     |
| Starts           | /sbin/init (PID 1)                         |

The kernel parses the DTB to discover hardware, initializes device
drivers, sets up virtual memory, and mounts the root filesystem. Once
the root is mounted, it executes `/sbin/init` which starts the userland
boot process.

## Boot Timing (Approximate)

| Stage       | Duration   |
|-------------|------------|
| BROM        | <100ms     |
| SPL         | ~200ms     |
| U-Boot      | ~2s        |
| loader.efi  | ~1s        |
| Kernel init | ~5-10s     |
| **Total**   | **~8-13s** |

> **Note:** These are pre-bringup estimates based on similar ARM hardware.
> Actual timings will be measured during Phase 5 (first boot) and may differ
> significantly.

## Failure Modes

| Failure                           | Symptom                          | Recovery                        |
|-----------------------------------|----------------------------------|---------------------------------|
| No SPL on SD card                 | BROM tries NAND (may boot factory OS); FEL mode if NAND also invalid | Re-image SD card, or use sunxi-fel |
| Bad eGON checksum                 | Same as above — BROM tries NAND, then FEL | Re-dd the U-Boot binary to SD   |
| SPL cannot init DRAM              | Partial serial output from SPL, then hang | Check DRAM chips, try FEL with known-good SPL |
| U-Boot EFI cannot find BOOTARM.EFI| Drops to U-Boot shell           | Check FAT partition layout      |
| loader.efi cannot find kernel     | Drops to loader prompt           | Check UFS partition and paths   |
| Kernel panic on mount             | Panic message on serial console  | Boot single-user, check fstab   |

## Related Documents

- [brom-details.md](brom-details.md) -- Allwinner A10 Boot ROM details
- [sd-card-layout.md](sd-card-layout.md) -- SD card partitioning
- [uboot-for-cubieboard.md](uboot-for-cubieboard.md) -- U-Boot build and configuration
- [loader-efi.md](loader-efi.md) -- FreeBSD EFI loader
- [egon-header-format.md](egon-header-format.md) -- eGON boot header format
- [fel-mode-recovery.md](fel-mode-recovery.md) -- FEL mode recovery
- [ADR-003](../../decisions/003-boot-method.md) -- Boot method decision
