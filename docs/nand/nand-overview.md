# NAND Flash Overview

## Hardware

The Cubieboard includes **4 GB of on-board NAND flash** memory. This is raw
NAND (not eMMC), connected directly to the Allwinner A10's NAND flash
controller.

### NAND Controller

| Property | Value |
|----------|-------|
| Controller base address | 0x01C03000 |
| Interface width | 8-bit |
| Hardware ECC | BCH (built into controller) |
| DMA support | Yes |
| Chip selects | Multiple (typically CE0 only on Cubieboard) |
| Interrupt | GIC SPI 37 |
| Clock source | AHB bus clock, module clock |

The NAND controller is part of the A10 SoC and handles low-level flash
operations: command issue, address cycles, data transfer, and hardware ECC
computation.

### Flash Chip

The specific NAND chip varies by manufacturing batch but is typically:

- 4 GB capacity (organized as multiple 2 Gb dies)
- MLC (Multi-Level Cell) or TLC technology
- Large page size (4 KiB or 8 KiB pages)
- 128 or 256 pages per block
- OOB (Out-of-Band) area for ECC and metadata

## Factory Contents

The NAND flash ships with factory-installed software:

- **Allwinner proprietary partition table** -- not a standard MBR/GPT layout.
  Allwinner uses a custom partition format (sometimes called "sunxi MBR" or
  "nand partition table") that is specific to their SDK.
- **Factory Android or Linux installation** -- depending on the batch and
  era of manufacture, the NAND may contain Android 4.x (ICS/JB) or a
  Cubieboard-specific Linux distribution.

The Allwinner BROM can boot from NAND using this proprietary format, but only
with bootloaders built using the Allwinner SDK tooling (livesuit/PhoenixSuit).

## Usage by Other Operating Systems

The NAND hardware works and has been used successfully:

- **Factory Android** (4.0/4.2) booted and ran from NAND using Allwinner's
  proprietary NAND driver and partition format
- **Cubian** (a Debian derivative for Cubieboard) supported NAND installation
  via the `cubian-nandinstall` tool
- **Linux mainline** includes the `sun4i-a10-nand` MTD driver (uses a different,
  incompatible format from Allwinner's proprietary one)

## FreeBSD Support Status

**NAND flash is NOT supported in FreeBSD on the Cubieboard.**

There is no FreeBSD driver for the Allwinner A10 NAND controller. Additionally,
FreeBSD's generic NAND framework (`sys/dev/nand/` and `nandfs`) was removed in
FreeBSD 13.0 (July 2019). The on-board NAND flash is completely inaccessible
from FreeBSD — it is neither detected during boot nor available as a block
device.

This is a deliberate project decision, not just a gap. Writing NAND support
would require building both a new NAND subsystem and a controller driver from
scratch, which is disproportionate to the benefit given that SD cards and SATA
drives provide adequate storage for this platform.

See [FreeBSD NAND Gap Analysis](freebsd-nand-gap.md) for technical details on
what would be required.

See ADR-007 for the architectural decision record on this topic.

## Impact on cubieBSD

Since NAND is not available:

- **Boot storage:** SD card (microSD slot)
- **Root filesystem:** SD card or SATA drive
- **Persistent storage:** SATA drive recommended for write-intensive workloads
- **Factory NAND contents** are preserved and untouched by cubieBSD

The NAND flash can be considered inert hardware from FreeBSD's perspective. It
draws minimal power and does not interfere with normal operation.
