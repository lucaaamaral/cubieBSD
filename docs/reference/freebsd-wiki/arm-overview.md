# FreeBSD ARM Architecture Support

> Source: https://wiki.freebsd.org/arm

## Overview

FreeBSD supports both 32-bit and 64-bit ARM chips:

- **32-bit**: ARMv6 and ARMv7 (termed `arm`, `armv6`, `armv7`)
- **64-bit**: ARMv8 (termed `arm64` or `aarch64`)
- **ARMv5**: Support was dropped as it was slowing down other development

## Architecture Tier Status

- **armv7**: Tier 2 — supported but not a primary platform
- **arm64**: Tier 1 — fully supported primary platform

Tier 2 means the architecture is functional but may not receive the same level of testing and release engineering as Tier 1 platforms.

## Supported SoC Families

- Allwinner (32-bit and 64-bit)
- Broadcom BCM2835/2836/2837 (Raspberry Pi)
- NXP i.MX6 (32-bit)
- Texas Instruments OMAP / AM335x
- Rockchip (64-bit)
- Marvell (various, some deprecated)

## Well-Supported Platforms

The following SoCs have good overall support:

- Allwinner A64, H2+, H3, H5, H6
- Broadcom BCM2837 (Raspberry Pi 3)
- NXP i.MX6
- Rockchip RK3328, RK3399, RK3566

## Building FreeBSD for ARM

### Cross-compilation from amd64

```sh
cd /usr/src
make TARGET=arm TARGET_ARCH=armv7 buildworld
make TARGET=arm TARGET_ARCH=armv7 KERNCONF=GENERIC buildkernel
```

### Pre-built Images

Official GENERICSD images are available from FreeBSD release mirrors:

```
FreeBSD-14.2-RELEASE-arm-armv7-GENERICSD.img.xz
```

These images require board-specific U-Boot to be written to the SD card.
