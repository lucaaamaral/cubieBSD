# FreeBSD NAND Gap Analysis

This document describes what is missing in FreeBSD to support the Allwinner A10
NAND flash controller, and estimates the effort required.

## Current State in FreeBSD

FreeBSD once had a NAND framework at `sys/dev/nand/` with an associated
`nandfs` filesystem. This framework was introduced in FreeBSD 10.0 but never
reached production quality. It was **removed entirely in FreeBSD 13.0**
(commit rS349352, July 2019, [review D20745](https://reviews.freebsd.org/D20745)),
described by the removal author as "broken for years" with "a vanishingly
small user base."

Since cubieBSD targets FreeBSD 14.2, there is no NAND subsystem at all:

- No NAND framework or bus abstraction
- No NAND-aware filesystem
- No controller driver scaffolding
- No Allwinner-specific support

**Bottom line:** A FreeBSD NAND solution for the Allwinner A10 would need to
be written from scratch — both the subsystem and the controller driver.

## What Would Need to Be Written

A complete NAND solution for the Cubieboard would require the following
components:

### 1. Allwinner NAND Controller Driver

A kernel driver for the A10 NAND flash controller at 0x01C03000:

- Register-level interface for command, address, and data cycles
- NAND chip detection and identification (ONFI parameter page reading)
- Timing configuration for the specific NAND chip
- DMA transfer setup and interrupt handling
- Clock gate and module clock configuration
- Integration with the FDT (device tree) for configuration

**Reference:** Linux `drivers/mtd/nand/raw/sunxi_nand.c`

### 2. ECC Engine Integration

The A10 NAND controller includes a hardware BCH ECC engine:

- Configure ECC strength and step size based on NAND chip requirements
- Integrate ECC computation into read/write paths
- Handle ECC error correction (correctable) and detection (uncorrectable)
- OOB (spare area) layout management

### 3. Bad Block Management Layer

Raw NAND requires bad block management:

- Bad block table (BBT) creation and maintenance
- Factory bad block marker preservation
- Runtime bad block detection (when ECC fails beyond correction capability)
- Block replacement strategy

### 4. Wear Leveling

Without wear leveling, frequently written blocks will wear out prematurely:

- Static and dynamic wear leveling algorithms
- Write counters per erase block
- Block recycling and garbage collection

Alternatively, this could be skipped if using a NAND-aware filesystem that
handles wear leveling itself (e.g., UBIFS via UBI in Linux, but no equivalent
exists in FreeBSD).

### 5. NAND-Aware Filesystem or Block Translation Layer

To present the NAND as a usable storage device, one of these is needed:

**Option A: Flash Translation Layer (FTL)**
- Presents raw NAND as a block device
- Handles wear leveling, bad block management, and garbage collection
- Allows standard filesystems (UFS, ZFS) to be used on top
- Complex to implement correctly and efficiently

**Option B: NAND-Aware Filesystem**
- A filesystem designed for raw NAND (like JFFS2 or UBIFS in Linux)
- No equivalent exists in FreeBSD
- Would need to be written from scratch or ported from Linux

**Option C: Raw Block Access**
- Expose NAND as raw blocks with minimal abstraction
- Use UFS or FFS directly on the blocks
- Simple but risks premature wear-out of frequently written areas
- Not recommended for production use

## Estimated Effort

| Component | Effort |
|-----------|--------|
| NAND subsystem/framework (removed in 13.0) | 4-8 weeks |
| NAND controller driver | 2-4 weeks |
| ECC engine integration | 1-2 weeks |
| Bad block management | 2-3 weeks |
| Wear leveling | 4-8 weeks |
| FTL or filesystem | 8-16 weeks |
| Testing and stabilization | 4-8 weeks |
| **Total** | **5-10 months** |

This assumes a developer experienced in FreeBSD kernel development and
familiar with NAND flash technology. The estimates are for a single developer
working full-time.

## Alternatives

Given the effort required, practical alternatives exist:

### Use SATA for Persistent Storage

The Cubieboard has a SATA connector that works well with FreeBSD. A 2.5" SATA
SSD or HDD provides:

- Fully supported block device in FreeBSD
- Built-in wear leveling (in SSDs)
- Much higher capacity and performance than NAND
- Standard filesystem support (UFS, ZFS)

### Use SD Card

The microSD slot is the primary boot device and works well for light workloads.
For write-intensive applications, mitigate SD card wear with:

- `noatime` mount option
- `tmpfs` for `/tmp`
- Log rotation and reduced syslog verbosity

### Use USB Storage

USB flash drives or USB HDDs/SSDs are fully supported and provide additional
storage without any kernel development.

## Recommendation

NAND flash support is not recommended for the cubieBSD project. The
development effort is disproportionate to the benefit, especially given that:

- The A10 SoC is in maintenance-only mode
- SD card and SATA provide adequate storage
- The NAND is only 4 GB
- No other FreeBSD/ARM platform actively uses raw NAND

See ADR-007 for the formal architectural decision on this topic.
