# Creating a Bootable SD Card for Allwinner Devices

Source: https://linux-sunxi.org/Bootable_SD_card

Note: This content was compiled from multiple sources as the original wiki page could not be automatically fetched.

---

## Overview

Allwinner SoCs boot from SD cards by reading the Boot0/SPL image from a fixed byte offset on the raw device (not from a filesystem). This means the bootloader must be written directly to specific sectors of the SD card using `dd`, while the operating system files reside on regular partitions.

## SD Card Sector Layout

The key constraint is that the Allwinner BROM reads from **byte offset 8192 (8KB)**, which is **sector 16** (at 512 bytes per sector). The bootloader must be written to this raw offset, outside of any partition.

### Standard Layout for A10/A13/A20

```
Offset (bytes)  Offset (sectors)  Size       Content
0               0                 512 bytes  MBR (partition table)
512             1                 7.5KB      Unused (must not be modified by partitioning tools)
8192            16                ~32KB      SPL (sunxi-spl.bin, part of u-boot-sunxi-with-spl.bin)
~40KB           ~80               ~512KB     U-Boot proper (remainder of u-boot-sunxi-with-spl.bin)
1MB             2048              variable   First partition (typically FAT for boot files)
```

### Layout for H3 and Later SoCs

Newer SoCs (H3, H5, A64, etc.) additionally support the SPL at **byte offset 128KB (sector 256)**. This avoids conflicts with GPT partition tables, which use sectors 1–33 (and backup at the end of the disk).

```
Offset (bytes)  Offset (sectors)  Size       Content
0               0                 512 bytes  Protective MBR / GPT header
512             1                 16KB       GPT partition entries
131072          256               ~32KB      SPL (for GPT-compatible boot)
1MB             2048              variable   First partition
```

For MBR-based layouts on these newer SoCs, the 8KB offset still works as well.

## Writing the Bootloader

### Using the Combined Image (Recommended)

Mainline U-Boot produces a combined binary `u-boot-sunxi-with-spl.bin` that contains both the SPL and U-Boot proper concatenated together. This is the simplest approach:

```sh
# Write the combined SPL + U-Boot image at 8KB offset
dd if=u-boot-sunxi-with-spl.bin of=/dev/sdX bs=1024 seek=8
```

Where `/dev/sdX` is the SD card device (e.g., `/dev/sdb` on Linux, `/dev/da0` on FreeBSD, `/dev/rdiskN` on macOS).

**Important:** Write to the raw device, not a partition. Do not use `/dev/sdX1`.

### Writing SPL and U-Boot Separately

If you have separate SPL and U-Boot binaries:

```sh
# Write SPL at 8KB (sector 16)
dd if=sunxi-spl.bin of=/dev/sdX bs=1024 seek=8

# Write U-Boot proper at 32KB (sector 64) — adjust based on actual SPL size
dd if=u-boot.bin of=/dev/sdX bs=1024 seek=32
```

The exact offset for U-Boot proper depends on the SPL size. The combined image avoids this issue.

### For Newer SoCs with GPT

```sh
# Write at 128KB offset for GPT compatibility
dd if=u-boot-sunxi-with-spl.bin of=/dev/sdX bs=1024 seek=128
```

## Partitioning the SD Card

The partitions must not overlap with the bootloader area. A safe practice is to start the first partition at **1MB** (sector 2048) or later.

### MBR Partitioning with fdisk

```sh
# On Linux
fdisk /dev/sdX

# Create a new DOS partition table if needed:
# o

# Create partition 1 (FAT, for boot files):
# n -> p -> 1 -> 2048 -> +64M -> t -> c (W95 FAT32 LBA)

# Create partition 2 (root filesystem):
# n -> p -> 2 -> (default) -> (default)

# Write and exit:
# w
```

### GPT Partitioning with sgdisk

```sh
# Clear existing partition table
sgdisk --zap-all /dev/sdX

# Create boot partition (64MB, type EF00 for EFI or 0700 for general)
sgdisk -n 1:2048:+64M -t 1:0700 /dev/sdX

# Create root partition (rest of disk)
sgdisk -n 2:0:0 -t 2:8300 /dev/sdX
```

**Note:** When using GPT, write the bootloader at the 128KB offset (sector 256) on SoCs that support it, to avoid corrupting GPT entries.

### Using parted

```sh
parted /dev/sdX --script mklabel msdos
parted /dev/sdX --script mkpart primary fat32 1MiB 65MiB
parted /dev/sdX --script mkpart primary ext4 65MiB 100%
```

## Formatting Partitions

### FAT Boot Partition

```sh
# Linux
mkfs.vfat -F 32 -n BOOT /dev/sdX1

# FreeBSD
newfs_msdos -F 32 -L BOOT /dev/da0s1
```

### Root Filesystem Partition

For Linux:
```sh
mkfs.ext4 -L rootfs /dev/sdX2
```

For FreeBSD:
```sh
newfs -U -L rootfs /dev/da0s2
```

## Installing Boot Files

### Boot Partition Contents (FAT)

The FAT boot partition typically contains:

- **boot.scr** — U-Boot boot script (compiled from boot.cmd using mkimage)
- **Kernel image** — `zImage` (Linux) or `ubldr` (FreeBSD)
- **Device tree blob** — e.g., `sun4i-a10-cubieboard.dtb`
- **Optional:** initramfs/ramdisk

### Creating boot.scr

```sh
# Write a boot.cmd text file, then compile:
mkimage -C none -A arm -T script -d boot.cmd boot.scr
```

### Root Filesystem

Extract or install the root filesystem to the second partition:

```sh
mount /dev/sdX2 /mnt
# Extract rootfs tarball or install from packages
tar xf rootfs.tar.gz -C /mnt
umount /mnt
```

## Complete Example: A10 Cubieboard SD Card

```sh
#!/bin/sh
# Full example for creating a bootable SD card for Cubieboard (A10)
DEVICE=/dev/sdX  # CHANGE THIS to your SD card device

# Step 1: Zero out the bootloader area
dd if=/dev/zero of=${DEVICE} bs=1024 count=1024

# Step 2: Write the bootloader at 8KB offset
dd if=u-boot-sunxi-with-spl.bin of=${DEVICE} bs=1024 seek=8

# Step 3: Create partitions (first partition at 1MB)
parted ${DEVICE} --script mklabel msdos
parted ${DEVICE} --script mkpart primary fat32 1MiB 65MiB
parted ${DEVICE} --script mkpart primary ext4 65MiB 100%

# Step 4: Format partitions
mkfs.vfat -F 32 -n BOOT ${DEVICE}1
mkfs.ext4 -L rootfs ${DEVICE}2

# Step 5: Mount and populate boot partition
mount ${DEVICE}1 /mnt
cp boot.scr /mnt/
cp zImage /mnt/          # or ubldr for FreeBSD
cp sun4i-a10-cubieboard.dtb /mnt/
umount /mnt

# Step 6: Mount and populate root filesystem
mount ${DEVICE}2 /mnt
tar xf rootfs.tar.gz -C /mnt
umount /mnt

sync
echo "SD card is ready."
```

## Troubleshooting

- **Board does not boot from SD card:** Verify the bootloader is at the correct offset. Use `hexdump -C -s 8192 -n 16 /dev/sdX` to check for the `eGON.BT0` magic at offset 8192.
- **Partition table is corrupted after writing bootloader:** Ensure the first partition starts at or after 1MB (sector 2048). The bootloader area (8KB–~600KB) must not overlap with partition data.
- **Board enters FEL mode:** The BROM did not find a valid image. Check that the eGON checksum is correct (use `sunxi-fel` or `sunxi-tools` to verify).
- **U-Boot starts but cannot find boot files:** Ensure the FAT partition contains the expected files and that `boot.scr` is properly compiled.

## Platform-Specific Notes

| Platform   | SPL Offset (MBR) | SPL Offset (GPT) | Notes                    |
|------------|-------------------|-------------------|--------------------------|
| A10 (sun4i)| 8KB (sector 16)   | N/A               | GPT not commonly used    |
| A13 (sun5i)| 8KB (sector 16)   | N/A               |                          |
| A20 (sun7i)| 8KB (sector 16)   | N/A               |                          |
| H3 (sun8i) | 8KB (sector 16)   | 128KB (sector 256)| Both offsets work        |
| A64 (sun50i)| 8KB (sector 16)  | 128KB (sector 256)| GPT recommended for 64-bit |
