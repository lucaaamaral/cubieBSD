# U-Boot for Allwinner sunxi Boards

> Source: https://docs.u-boot.org/en/stable/board/allwinner/sunxi.html

## Overview

For Allwinner ARM-based SoCs (sunxi), U-Boot generates a unified image file: `u-boot-sunxi-with-spl.bin`. This file works for SD cards, eMMC, SPI flash, and USB-OTG FEL mode.

## Build Prerequisites

### 32-bit SoCs (A10, A13, A20, A31, A33, A83T, H3)

No additional firmware required. Just build U-Boot directly.

### 64-bit SoCs (A64, H5, H6, H616, R329)

Require Arm Trusted Firmware (TF-A) BL31 stage:

```sh
git clone https://git.trustedfirmware.org/TF-A/trusted-firmware-a.git
cd trusted-firmware-a
make CROSS_COMPILE=aarch64-linux-gnu- PLAT=sun50i_a64 DEBUG=1
export BL31=$(pwd)/build/sun50i_a64/debug/bl31.bin
```

## Building U-Boot

Find the board defconfig:

```sh
ls configs/ | grep -i cubieboard
# Output: Cubieboard_defconfig
```

Build:

```sh
make Cubieboard_defconfig
make CROSS_COMPILE=arm-none-eabi-
```

The output is `u-boot-sunxi-with-spl.bin` containing SPL, U-Boot proper, and device tree.

## Installing to SD Card

All Allwinner SoCs check sector 16 (8KB offset) on the first MMC controller:

```sh
sudo dd if=u-boot-sunxi-with-spl.bin of=/dev/sdX bs=1k seek=8
```

Newer SoCs (H3+) also support sector 256 (128KB) to avoid GPT conflicts:

```sh
sudo dd if=u-boot-sunxi-with-spl.bin of=/dev/sdX bs=1k seek=128
```

### From U-Boot shell

```
=> fatload mmc 0:1 $kernel_addr_r u-boot-sunxi-with-spl.bin
=> mmc dev 0
=> mmc write $kernel_addr_r 0x10 0x7f0
```

## Installing to eMMC

### From Linux (user data partition)

```sh
sudo dd if=u-boot-sunxi-with-spl.bin of=/dev/mmcblkX bs=1k seek=8
```

### From Linux (boot partition)

```sh
mmc bootbus set single_hs x1 x4 /dev/mmcblkX
mmc bootpart enable 1 1 /dev/mmcblkX
echo 0 > /sys/block/mmcblkXboot0/force_ro
dd if=u-boot-sunxi-with-spl.bin of=/dev/mmcblkXboot0 bs=1k
```

## Installing to SPI Flash

```sh
# From Linux
flashcp -v u-boot-sunxi-with-spl.bin /dev/mtdX

# From U-Boot
=> sf probe
=> sf erase 0 +0xf0000
=> sf write $kernel_addr_r 0 $filesize

# Via FEL mode
sunxi-fel spiflash-write 0 u-boot-sunxi-with-spl.bin
```

## USB FEL Mode

FEL mode activates when BROM finds no valid boot media. The device appears as USB VID:PID `1f3a:efe8`.

Bootstrap U-Boot via USB:

```sh
sudo apt-get install sunxi-tools
sunxi-fel uboot u-boot-sunxi-with-spl.bin
```

Additional components (kernel, ramdisk, boot scripts) can also be uploaded through FEL mode.

## FreeBSD Integration

The FreeBSD port `sysutils/u-boot-cubieboard` (version 2025.10):

- Patches U-Boot to enable the U-Boot API
- Includes a `boot.scr` that loads `ubldr.bin` and executes it
- Installs `u-boot-sunxi-with-spl.bin` to `/usr/local/share/u-boot/u-boot-cubieboard/`

Install on FreeBSD:

```sh
pkg install u-boot-cubieboard
dd if=/usr/local/share/u-boot/u-boot-cubieboard/u-boot-sunxi-with-spl.bin \
   of=/dev/da0 bs=1k seek=8 conv=sync
```
