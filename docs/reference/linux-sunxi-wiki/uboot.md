# U-Boot for Allwinner sunxi Platforms

Source: https://linux-sunxi.org/U-Boot

Note: This content was compiled from multiple sources as the original wiki page could not be automatically fetched.

---

## Overview

U-Boot (Das U-Boot) is the primary open-source bootloader for Allwinner sunxi platforms. The mainline U-Boot project includes comprehensive support for Allwinner SoCs, providing an open-source alternative to Allwinner's proprietary boot0/boot1 chain.

For sunxi platforms, U-Boot produces a **combined image** (`u-boot-sunxi-with-spl.bin`) that contains both the SPL (Secondary Program Loader) and U-Boot proper in a single file. This simplifies installation — one `dd` command writes the entire bootloader.

## Building U-Boot

### Prerequisites

```sh
# Cross-compiler for ARM (32-bit sunxi SoCs)
# Debian/Ubuntu:
sudo apt install gcc-arm-linux-gnueabihf

# FreeBSD:
pkg install arm-none-eabi-gcc

# Or use any arm-linux-gnueabihf cross-compiler toolchain
```

### Build for Cubieboard (A10)

```sh
git clone https://source.denx.de/u-boot/u-boot.git
cd u-boot
git checkout v2024.01  # or latest stable release

# Configure for Cubieboard
make CROSS_COMPILE=arm-linux-gnueabihf- Cubieboard_defconfig

# Build
make CROSS_COMPILE=arm-linux-gnueabihf- -j$(nproc)
```

### Build Output

After a successful build, the key files are:

| File                          | Description                                    |
|-------------------------------|------------------------------------------------|
| `u-boot-sunxi-with-spl.bin`  | Combined SPL + U-Boot (install this)           |
| `sunxi-spl.bin`              | SPL only (with eGON header)                    |
| `u-boot.bin`                 | U-Boot proper only (without SPL)               |
| `u-boot.img`                 | U-Boot proper in mkimage format                |

The **`u-boot-sunxi-with-spl.bin`** file is the one you install to the SD card.

### Available defconfigs for Allwinner Boards

```sh
# List all sunxi-related defconfigs
ls configs/ | grep -i -E "cubie|sunxi|a10|a13|a20|a31|h3|a64"
```

Common ones:

| defconfig                    | Board / SoC                    |
|------------------------------|--------------------------------|
| `Cubieboard_defconfig`       | Cubieboard (A10)               |
| `Cubieboard2_defconfig`      | Cubieboard2 (A20)              |
| `Cubietruck_defconfig`       | Cubietruck (A20)               |
| `A10-OLinuXino-Lime_defconfig`| A10-OLinuXino-LIME (A10)      |
| `A13-OLinuXino_defconfig`    | A13-OLinuXino (A13)            |
| `Bananapi_defconfig`         | Banana Pi (A20)                |
| `orangepi_one_defconfig`     | Orange Pi One (H3)             |
| `pine64_plus_defconfig`      | Pine64+ (A64)                  |

## Firmware Requirements

### 32-bit SoCs (A10, A13, A20)

No additional firmware blobs are required. The SPL initializes DRAM using open-source code, and U-Boot proper runs entirely from open-source software.

### 64-bit SoCs (A64, H5, H6)

64-bit Allwinner SoCs require additional firmware:

- **ARM Trusted Firmware (ATF / TF-A):** Required for the secure monitor (BL31)
- **crust (optional):** SCP firmware for power management

```sh
# Build ATF for A64:
git clone https://github.com/ARM-software/arm-trusted-firmware.git
cd arm-trusted-firmware
make CROSS_COMPILE=aarch64-linux-gnu- PLAT=sun50i_a64 bl31
export BL31=$(pwd)/build/sun50i_a64/release/bl31.bin

# Then build U-Boot with BL31 path set
cd /path/to/u-boot
make CROSS_COMPILE=aarch64-linux-gnu- pine64_plus_defconfig
make CROSS_COMPILE=aarch64-linux-gnu- BL31=$BL31 -j$(nproc)
```

## Installation

### Writing to SD Card

Write the combined image to the SD card at **8KB offset** (sector 16):

```sh
# Linux
sudo dd if=u-boot-sunxi-with-spl.bin of=/dev/sdX bs=1024 seek=8

# FreeBSD
sudo dd if=u-boot-sunxi-with-spl.bin of=/dev/da0 bs=1024 seek=8

# macOS
sudo dd if=u-boot-sunxi-with-spl.bin of=/dev/rdiskN bs=1024 seek=8
```

**Important:** Replace `/dev/sdX` with the actual SD card device. Write to the raw device, not a partition.

See [bootable-sd-card.md](bootable-sd-card.md) for complete SD card preparation.

### FEL Boot (No SD Card Needed)

U-Boot can be booted directly via FEL mode without writing to any storage:

```sh
sunxi-fel uboot u-boot-sunxi-with-spl.bin
```

This uploads the SPL to SRAM, executes it (initializing DRAM), then uploads U-Boot proper to DRAM and executes it. See [fel.md](fel.md) for details.

## U-Boot Environment

### Environment Storage

U-Boot's environment (variables, boot commands) can be stored in several locations:

1. **FAT partition** — If `CONFIG_ENV_IS_IN_FAT` is enabled, the environment is stored as a file (`uboot.env`) on a FAT partition. This is the default for many sunxi configurations.
2. **Raw SD card** — If `CONFIG_ENV_IS_IN_MMC` is enabled, the environment is stored at a fixed offset on the SD card (typically after the U-Boot image).
3. **Built-in defaults** — If no saved environment is found, U-Boot uses built-in defaults compiled into the binary.

### Key Environment Variables

| Variable        | Description                              | Default (typical)        |
|-----------------|------------------------------------------|--------------------------|
| `bootcmd`       | Default boot command                     | `run distro_bootcmd`     |
| `bootdelay`     | Seconds to wait before auto-boot         | `2`                      |
| `console`       | Serial console device                    | `ttyS0,115200`           |
| `kernel_addr_r` | Address to load kernel                   | `0x42000000`             |
| `fdt_addr_r`    | Address to load device tree              | `0x43000000`             |
| `ramdisk_addr_r`| Address to load initrd/ramdisk           | `0x43300000`             |
| `fdtfile`       | Device tree filename                     | `allwinner/sun4i-a10-cubieboard.dtb` |

### Modifying Environment

From the U-Boot console:

```
# Set a variable
setenv bootdelay 5

# Save environment (to FAT or MMC, depending on config)
saveenv

# Print all variables
printenv

# Print one variable
printenv bootcmd
```

## Boot Scripts

### boot.scr

U-Boot can execute a compiled boot script (`boot.scr`) from the FAT boot partition. This is the standard way to configure the boot process.

#### Creating boot.scr

1. Write a text file `boot.cmd`:

```sh
# boot.cmd — U-Boot boot script for Cubieboard
setenv bootargs console=ttyS0,115200 root=/dev/mmcblk0p2 rootwait

# Load device tree
load mmc 0:1 ${fdt_addr_r} sun4i-a10-cubieboard.dtb

# Load kernel
load mmc 0:1 ${kernel_addr_r} zImage

# Boot
bootz ${kernel_addr_r} - ${fdt_addr_r}
```

2. Compile with `mkimage`:

```sh
mkimage -C none -A arm -T script -d boot.cmd boot.scr
```

3. Copy `boot.scr` to the FAT boot partition on the SD card.

### extlinux.conf

U-Boot also supports the `extlinux.conf` format (syslinux-compatible):

```
# /boot/extlinux/extlinux.conf
label FreeBSD
    kernel /ubldr
    fdt /sun4i-a10-cubieboard.dtb

label Linux
    kernel /zImage
    fdt /sun4i-a10-cubieboard.dtb
    append console=ttyS0,115200 root=/dev/mmcblk0p2 rootwait
```

### Distro Boot

Modern mainline U-Boot uses a "distro boot" mechanism that searches multiple boot sources in sequence:

1. `boot.scr` on MMC partitions
2. `extlinux.conf` on MMC partitions
3. USB storage
4. Network (PXE/TFTP)

This is controlled by the `boot_targets` environment variable.

## FreeBSD Integration

### Boot Chain for FreeBSD

The FreeBSD boot chain on Allwinner platforms is:

```
BROM -> U-Boot SPL -> U-Boot -> ubldr -> FreeBSD kernel
```

Where:
- **ubldr** is the FreeBSD bootloader that understands UFS, ZFS, and the FreeBSD boot environment
- **U-Boot** loads `ubldr` from the FAT boot partition
- **ubldr** loads the FreeBSD kernel from the root filesystem

### boot.scr for FreeBSD

```sh
# boot.cmd for FreeBSD on Cubieboard
setenv bootargs ""

# Load device tree
load mmc 0:1 ${fdt_addr_r} sun4i-a10-cubieboard.dtb
fdt addr ${fdt_addr_r}

# Load ubldr
load mmc 0:1 ${kernel_addr_r} ubldr

# Boot ubldr
bootelf ${kernel_addr_r}
```

Compile:
```sh
mkimage -C none -A arm -T script -d boot.cmd boot.scr
```

### U-Boot API Support

FreeBSD's `ubldr` communicates with U-Boot via the **U-Boot API** (CONFIG_API). This API provides:

- Console I/O
- Storage access (read SD card partitions)
- Network access
- Timer services
- System information

The U-Boot API must be enabled in the U-Boot configuration. The FreeBSD ports collection includes a `u-boot-cubieboard` port that applies patches to ensure API support is enabled:

```sh
# FreeBSD port
cd /usr/ports/sysutils/u-boot-cubieboard
make install
```

The port patches ensure:
- `CONFIG_API=y` is set
- The API signature address is correctly configured
- The combined image is properly built for the Cubieboard

### FreeBSD Boot Partition Layout

```
/boot/                    (FAT partition, partition 1)
  boot.scr               U-Boot boot script
  ubldr                  FreeBSD bootloader
  sun4i-a10-cubieboard.dtb  Device tree blob

/                         (UFS/ZFS partition, partition 2)
  boot/
    kernel/
      kernel             FreeBSD kernel
    loader.conf          FreeBSD loader configuration
```

## U-Boot Console

When connected via serial (UART0), U-Boot provides an interactive console. Press any key during the boot delay to interrupt auto-boot.

### Useful Commands

```
# Show board info
bdinfo

# Show memory map
md 0x40000000 0x40

# List files on FAT partition
fatls mmc 0:1

# Load a file from FAT
fatload mmc 0:1 0x42000000 zImage

# Load from ext4
ext4load mmc 0:2 0x42000000 /boot/kernel

# Boot a zImage
bootz 0x42000000 - 0x43000000

# Boot an ELF binary (ubldr)
bootelf 0x42000000

# Network boot (if Ethernet is configured)
dhcp
tftpboot 0x42000000 zImage

# GPIO control
gpio set 244    # PH20 = green LED on
gpio clear 245  # PH21 = blue LED off

# USB
usb start
usb storage

# SATA
sata init
sata info

# Reset
reset
```

## Debugging U-Boot

### Serial Output

All U-Boot output goes to UART0 (115200 8N1). If the board does not produce any serial output:

1. Verify UART connections (TX/RX not swapped, GND connected)
2. Check power supply (insufficient power can prevent boot)
3. Try FEL mode to verify the board is alive
4. Check that the SPL is correctly written at the 8KB offset

### Common Issues

| Problem                          | Likely Cause                              | Solution                        |
|----------------------------------|-------------------------------------------|---------------------------------|
| No output at all                 | SPL not at correct offset, bad SD card    | Re-write SPL, try different card|
| "DRAM: 0 Bytes" or DRAM error   | Wrong DRAM parameters in SPL              | Use correct defconfig for board |
| SPL prints but U-Boot fails      | U-Boot not found after SPL               | Verify combined image integrity |
| U-Boot prints but no boot.scr   | Missing or corrupt boot.scr              | Re-create and copy boot.scr     |
| "Card did not respond to voltage"| SD card compatibility issue               | Try a different SD card          |
| Kernel panic after boot          | Wrong kernel_addr or device tree          | Check boot.scr addresses         |

### Enabling Verbose Output

In U-Boot configuration:

```
CONFIG_LOGLEVEL=7
CONFIG_SPL_LOGLEVEL=7
```

Or at runtime:
```
setenv loglevel 7
```

## Version History and Mainline Support

Allwinner sunxi support in mainline U-Boot has evolved significantly:

| U-Boot Version | Milestone                                        |
|----------------|--------------------------------------------------|
| 2014.04        | Initial A10/A20 support merged                   |
| 2014.07        | A13 support, improved DRAM driver                |
| 2015.01        | A23/A31 support                                  |
| 2016.01        | H3 support                                       |
| 2017.01        | A64 support (64-bit)                             |
| 2019.01        | H6 support                                       |
| 2020.01        | Improved PSCI support                            |
| 2024.01+       | Ongoing improvements, new SoC support            |

## References

- U-Boot source: https://source.denx.de/u-boot/u-boot
- U-Boot documentation: https://docs.u-boot.org/
- sunxi U-Boot wiki: https://linux-sunxi.org/U-Boot
- FreeBSD U-Boot port: `/usr/ports/sysutils/u-boot-cubieboard`
