# Introduction to Cubieboard

> **Original source:** https://www.sigmaelectronica.net/manuals/introduction_to_cubieboard.pdf
>
> **Note:** The official cubieboard.org and cubietech.com sites are up; dl.cubieboard.org is
> dead. This document was reconstructed from the original PDF and the following sources:
> - GitHub: [devdotnetorg/Cubieboard README](https://github.com/devdotnetorg/Cubieboard)
> - [CNX Software Cubieboard article](https://www.cnx-software.com/2012/09/13/cubieboard-allwinner-a10-development-board/)
> - [HackerBoards database](https://hackerboards.com)
> - [linux-sunxi wiki: Cubietech Cubieboard](https://linux-sunxi.org/Cubietech_Cubieboard)

## Overview

The Cubieboard 1 (CB1) is a small, open-source ARM development board designed and
manufactured by CubieTech. It was released in **October 2012** at a price point of
approximately **$49 USD**. Measuring just **10 cm x 6 cm**, the Cubieboard was created
as a hacker-friendly, extensible single-board computer suitable for embedded development,
media playback, network-attached storage, and general-purpose computing.

The board is an **open hardware** design -- full schematics and PCB layout files have been
published by CubieTech, making it possible for the community to study, modify, and
manufacture derivative boards.

## Hardware Specifications

### System-on-Chip (SoC)

- **SoC:** Allwinner A10 (sun4i)
- **CPU:** ARM Cortex-A8 @ 1 GHz
- **GPU:** Mali-400 MP1 (supports OpenGL ES 2.0 and OpenGL ES 1.1)

### Memory

- **RAM:** 1 GB DDR3 @ 480 MHz

### Storage

- **NAND Flash:** 4 GB onboard
- **microSD:** Slot supporting cards up to 32 GB (bootable)
- **SATA:** 1x SATA 2.0 connector (supports drives up to 2 TB)

### Connectivity

- **Ethernet:** 10/100 Mbps (via external PHY connected to EMAC)
- **USB Host:** 2x USB 2.0 Type-A ports
- **USB OTG:** 1x mini-USB 2.0 (also used for power input)

### Display

- **HDMI:** 1x HDMI output supporting up to 1080p resolution

### Audio

- **Line-in:** 3.5 mm jack
- **Line-out:** 3.5 mm jack
- **S/PDIF:** Digital audio output (via expansion header)

### Other Peripherals

- **IR receiver:** 1x infrared receiver for remote control input
- **96-pin expansion header:** Provides access to:
  - I2C bus
  - SPI bus
  - RGB/LVDS display interface
  - CSI/TS camera/transport stream interface
  - FM-IN (FM radio input)
  - ADC (analog-to-digital converter)
  - CVBS (composite video output)
  - VGA (active conversion via expansion board)
  - SPDIF-OUT
  - Resistive touch panel interface (R-TP)
  - General-purpose I/O (GPIO)
  - UART

### Power

- **Input:** 5V / 2A via DC barrel jack **or** mini-USB OTG port
- **PMIC:** AXP209 power management IC

### Physical

- **Dimensions:** 100 mm x 60 mm
- **Weight:** approximately 36 g

## Supported Software

The Cubieboard 1 supports a variety of operating systems:

- **Android** 4.0 (Ice Cream Sandwich) and 4.2 (Jelly Bean)
- **Ubuntu** (various versions, including Linaro builds)
- **Fedora**, **Arch Linux**, and other Linux distributions
- **FreeBSD** (community-supported; see this project)

## Getting Started

### Basic Setup

1. **Connect display:** Plug an HDMI cable from the Cubieboard to a monitor or TV.
2. **Prepare an SD card:** Write a bootable OS image to a microSD card (4 GB or larger recommended).
3. **Insert the SD card:** Push the microSD card into the spring-loaded slot on the bottom of the board.
4. **Connect power:** Supply 5V via either:
   - The DC barrel jack (recommended for stable power), or
   - The mini-USB OTG port (convenient but may not supply enough current for all peripherals).
5. **Boot:** The board will boot from the SD card if one is present; otherwise it falls back to NAND flash.

### Default Credentials

For most official Linux images distributed by CubieTech:

- **User:** `cubie` / **Password:** `cubieboard`
- **Root:** `root` / **Password:** `cubieboard`

> **Security note:** Change these default passwords immediately after first boot if the
> board will be connected to a network.

### Serial Console

For headless operation or debugging, a serial console is available via the UART0 header
(4-pin, 3.3V TTL). Use a USB-to-serial adapter at **115200 baud, 8N1**. See
[schematic-notes.md](schematic-notes.md) for pinout details.

## Cross-References

- [linux-sunxi wiki: Cubieboard](../linux-sunxi-wiki/cubieboard.md) -- Community wiki page with detailed technical information
- [Hardware overview](../../hardware/cubieboard1-overview.md) -- Project-specific hardware notes for cubieBSD
