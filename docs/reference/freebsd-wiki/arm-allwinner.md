# FreeBSD on Allwinner (sunxi) Systems

> Source: https://wiki.freebsd.org/arm/Allwinner

## Overview

FreeBSD supports multiple Allwinner System-on-Chip (SoC) platforms. Support operates on a volunteer basis. A10 and A13 support transitioned to "only as needed" maintenance status as of June 2018.

## Supported SoCs

| Chip | Architecture | Cores | Bits | Status |
|------|-------------|-------|------|--------|
| A10 | Cortex-A8 | 1 | 32 | Maintenance mode (since 2018) |
| A13/R8 | Cortex-A8 | 1 | 32 | Maintenance mode (since 2018) |
| A20 | Cortex-A7 | 2 | 32 | Active |
| A31/A31S | Cortex-A7 | 4 | 32 | Deprecation considered |
| A64 | Cortex-A53 | 4 | 64 | Active |
| A83T | Cortex-A7 | 8 | 32 | Active |
| H3/H2+ | Cortex-A7 | 4 | 32 | Active |
| H5 | Cortex-A53 | 4 | 64 | Active |
| H6 | Cortex-A53 | 4 | 64 | Active |

## Supported Boards (A10)

- Cubieboard 1

## Supported Boards (A20 — Actively Maintained)

- Banana Pi
- CubieBoard 2
- Lamobo R1
- Olimex A20 SOM
- PCDuino3

## Device Support Matrix

### Fully Supported

- GPIO, UART, Watchdog, Thermal monitoring
- SD/MMC storage (aw_mmc driver)
- Ethernet (awg/emac drivers)
- USB Host and DRD
- I2C, SPI
- SATA (A10/A20)
- IR receiver (select models)
- RTC (aw_rtc)

### Partially Supported

- Audio (analog codec supported; HDMI audio on H5/H6)
- Framebuffer (basic; efifb on 64-bit)
- HDMI video (A20, H5, H6)

### Not Supported

- Crypto engines
- Display Engine 2.0
- KEYADC
- I2S/TDM audio
- NAND flash
- Smart card readers

## Build Methods

- Official release engineering scripts for 32/64-bit targets
- GENERICSD images requiring U-Boot configuration
- Poudriere image support (ongoing development)
- Crochet tool (deprecated)

## Boot Process

Allwinner systems use U-Boot as the bootloader. FreeBSD's `sysutils/u-boot-cubieboard` port provides the patched U-Boot binary for Cubieboard.

## Xorg Configuration

For boards with HDMI/display output, use the SCFB framebuffer driver:

```conf
Section "Device"
    Identifier "Card0"
    Driver "scfb"
EndSection
```
