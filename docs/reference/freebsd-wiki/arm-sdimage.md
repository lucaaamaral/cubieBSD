# FreeBSD ARM SD Card Image Layout

> Source: https://wiki.freebsd.org/arm/SDImage

## Overview

Most modern ARM boards support at least one SD, Micro SD, or eMMC device for booting. The SoC's on-chip ROM loads U-Boot directly from the SD card at a fixed sector offset.

## Standard Partition Layout

- **Sector 0**: MBR partition table (no boot code)
- **Sectors 1–15**: Unallocated (available for U-Boot on some platforms)
- **8KB–~544KB**: U-Boot SPL + U-Boot proper (platform-specific offset)
- **Partition 1**: FAT16 or FAT32 — boot files (ubldr, DTB, boot.scr)
- **Partition 2**: Type 165 (FreeBSD) — contains BSD disklabel with:
  - Partition `a`: UFS root filesystem
  - Partition `b`: Swap space

### Notes

- U-Boot understands FAT filesystems but NOT FreeBSD UFS
- Boot files must be on the FAT partition
- Some implementations use FAT12/FAT16 in a slice marked as FAT32 type without issues
- Slices 3 and 4 are typically unused

## Allwinner-Specific Layout

For Allwinner A10 (Cubieboard), U-Boot is written at 8KB offset:

```
Offset    Content
------    -------
0         MBR
8KB       u-boot-sunxi-with-spl.bin (SPL + U-Boot)
~1MB      Partition 1: FAT16 (boot files)
~33MB     Partition 2: FreeBSD UFS (root filesystem)
```

## Image Creation

FreeBSD provides `makefs` and `mkimg` tools for creating SD card images programmatically. See [SD Card Image Assembly](../../build/sd-card-image.md) for detailed instructions.
