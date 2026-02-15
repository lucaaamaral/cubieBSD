# NAND Flash Specifications

## Overview

The Cubieboard 1 includes 4 GB of on-board NAND flash connected to the Allwinner A10's NAND controller. **FreeBSD does not support NAND on the A10**, so this storage is currently inaccessible.

## Hardware Specifications

| Parameter | Value |
| --- | --- |
| **Capacity** | 4 GB |
| **Interface** | 8-bit parallel |
| **Controller** | Allwinner A10 on-chip NAND controller |
| **Chip selects** | 8 available (1 used on Cubieboard) |
| **R/B signals** | 2 available |
| **ECC** | Hardware ECC engine in NAND controller |
| **Base address** | `0x01C0_3000` (NAND controller registers) |

## Allwinner NAND Controller

The A10 NAND controller supports:

- 8-bit NAND interface
- Hardware BCH ECC (configurable strength)
- DMA transfers
- Multiple chip selects for NAND arrays
- Interleaved operation for performance

## Partition Format

Allwinner uses a **proprietary partition table format** that is NOT compatible with standard partition schemes (GPT/MBR). The factory NAND layout typically contains:

| Partition | Content |
| --- | --- |
| bootloader | Boot0 (SPL) and Boot1 (U-Boot) |
| env | U-Boot environment |
| boot | Kernel and ramdisk |
| system | Android system or Linux rootfs |
| data | User data |
| UDISK | Remaining space |

This partition table is managed by the `nand-part` tool from sunxi-tools.

## FreeBSD Support Status

**Not supported.** There is no FreeBSD driver for the Allwinner NAND controller. See [ADR-007: NAND Strategy](../../decisions/007-nand-strategy.md) for the rationale behind deferring NAND support.

## Linux NAND Support (Reference)

Linux has mainline NAND support for the A10 via the `sun4i-a10-nand` driver, but with important caveats:

- Mainline Linux NAND uses the MTD subsystem with standard partition formats
- This is **incompatible** with Allwinner's proprietary NAND format
- Writing with the mainline driver makes existing Allwinner NAND content **permanently unreadable**
- Modern large-page NAND devices have compatibility issues with the A10 BROM boot configuration

## Practical Impact

For the cubieBSD project:

- The 4 GB NAND is effectively unused
- The system boots and runs entirely from the microSD card
- The factory Android/Linux installation on NAND is preserved
- For storage needs beyond the SD card, use the SATA port

## References

- [ADR-007: NAND Strategy](../../decisions/007-nand-strategy.md)
- [NAND Overview](../nand/nand-overview.md)
- [sunxi-tools for NAND](../nand/sunxi-tools-nand.md)
- [linux-sunxi NAND page](../reference/linux-sunxi-wiki/nand.md)
