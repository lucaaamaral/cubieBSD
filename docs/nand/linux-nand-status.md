# Linux NAND Support Reference

This document describes the state of NAND flash support in mainline Linux for
the Allwinner A10, as a reference for anyone considering a FreeBSD port.

## Mainline Linux Driver

Linux mainline includes the `sun4i-a10-nand` driver, which provides access to
the Allwinner A10 NAND controller through the Linux MTD (Memory Technology
Devices) subsystem.

### Key Details

| Property | Value |
|----------|-------|
| Driver | `sun4i-a10-nand` (drivers/mtd/nand/raw/sunxi_nand.c) |
| Subsystem | MTD / raw NAND |
| Device tree compatible | `allwinner,sun4i-a10-nand` |
| ECC support | Hardware BCH via the NAND controller |
| DMA support | Yes |
| Status | Maintained (but A10 is low priority) |

### Device Tree Binding

The NAND controller is described in the device tree with the compatible string
`allwinner,sun4i-a10-nand`. The binding specifies:

- Controller register address and size
- Clock references (AHB gate, module clock)
- DMA channel
- Child nodes for each NAND chip (with partition definitions)

## CRITICAL: Format Incompatibility

**The mainline Linux NAND format is INCOMPATIBLE with the Allwinner proprietary
format.**

This is the single most important fact about NAND on sunxi platforms:

1. **Allwinner SDK format** -- used by the factory Android/Linux installation,
   PhoenixSuit/LiveSuit tools, and the BROM's NAND boot path. Uses a
   proprietary partition table, proprietary ECC layout, and proprietary bad
   block management.

2. **Mainline Linux format** -- uses standard MTD partition layout, standard
   Linux ECC placement (per the NAND chip's requirements), and standard Linux
   bad block table (BBT) format.

**These two formats are mutually exclusive.** Writing to NAND with the mainline
Linux driver will:

- Overwrite the Allwinner proprietary partition table
- Reformat the ECC layout
- Make all factory NAND data **permanently unreadable**
- Make the NAND **unbootable by the Allwinner BROM** (no more NAND boot)

There is no way to convert between formats without a full erase and rewrite.

## Large-Page NAND Compatibility Issues

Modern large-page NAND devices (8 KiB pages or larger) have known
compatibility issues with the A10 BROM's NAND boot path:

- The BROM expects a specific page size and ECC layout when booting from NAND.
- Some NAND chips shipped on later Cubieboards have page sizes that the BROM
  cannot reliably read.
- This means that even if you wanted to restore factory NAND boot, it may not
  work reliably on all board revisions.

## Relevance to FreeBSD

If someone were to write a FreeBSD NAND driver for the Allwinner A10, the
Linux `sunxi_nand.c` driver would be the natural starting point for
understanding:

- Register-level programming of the NAND controller
- Clock and DMA configuration
- Hardware ECC engine usage
- Timing parameter setup for various NAND chips

However, a FreeBSD port would also require:

- A new FreeBSD-native NAND/MTD framework — the previous one (`sys/dev/nand/`
  and `nandfs`) was removed in FreeBSD 13.0 as broken and unused
- A decision on which format to support (mainline-compatible or proprietary)
- Extensive testing with the specific NAND chips found on Cubieboards

See [FreeBSD NAND Gap Analysis](freebsd-nand-gap.md) for what would be needed
on the FreeBSD side.
