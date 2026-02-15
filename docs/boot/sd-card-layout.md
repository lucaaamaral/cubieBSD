# SD Card Layout for Cubieboard

This document describes the exact SD card layout required to boot
cubieBSD on the Cubieboard (Allwinner A10). The layout is dictated by
the BROM's requirement that the SPL reside at sector 16.

## Layout Diagram

```
Byte Offset    Sector   Size      Contents
-----------    ------   ----      --------
0x00000000     0        512B      MBR (partition table)
0x00000200     1        ...       Unused gap
   ...         ...      ...       (reserved, do not use)
0x00001E00     15       512B      End of unused gap
0x00002000     16       ~24KB     SPL (sunxi-spl.bin)     <-- BROM reads here
   ...         ...      ...       SPL continues...
0x0000A000     ~80      ~400KB    U-Boot proper            <-- SPL reads here
   ...         ...      ...       U-Boot continues...
   ...         ...      ...       U-Boot embedded DTB
0x00100000     2048     varies    Partition 1: FAT16       <-- U-Boot EFI reads here
                                  Contains: EFI/BOOT/BOOTARM.EFI (loader.efi)
varies         varies   varies    Partition 2: FreeBSD     <-- loader.efi reads here
                                  BSD disklabel with:
                                    'a' partition: UFS root
                                    'b' partition: swap
```

## Detailed Sector Map

```
+============+=================+========================================+
| Sectors    | Byte Offset     | Contents                               |
+============+=================+========================================+
| 0          | 0x0000_0000     | MBR partition table                    |
|            |                 | - Partition 1: FAT16 (type 0x06)       |
|            |                 | - Partition 2: FreeBSD (type 0xA5)     |
+------------+-----------------+----------------------------------------+
| 1 -- 15    | 0x0000_0200 --  | Unused gap                             |
|            | 0x0000_1FFF     | Must not be overwritten by partitioning|
+------------+-----------------+----------------------------------------+
| 16 -- ~79  | 0x0000_2000 --  | SPL (Secondary Program Loader)         |
|            | 0x0000_9FFF     | eGON.BT0 header at start of sector 16  |
|            |                 | Part of u-boot-sunxi-with-spl.bin      |
+------------+-----------------+----------------------------------------+
| ~80 -- ~879| 0x0000_A000 --  | U-Boot proper                          |
|            | 0x0006_DFFF     | Also part of u-boot-sunxi-with-spl.bin |
|            |                 | Includes embedded device tree          |
+------------+-----------------+----------------------------------------+
| ~880-2047  | 0x0006_E000 --  | Unused / padding                       |
|            | 0x000F_FFFF     | (gap before first partition)           |
+============+=================+========================================+
| 2048+      | 0x0010_0000+    | Partition 1: FAT16                     |
|            | (1MB)           | EFI/BOOT/BOOTARM.EFI -- loader.efi     |
|            |                 | (standard EFI removable media path)    |
+------------+-----------------+----------------------------------------+
| varies     | varies          | Partition 2: FreeBSD slice             |
|            |                 | BSD disklabel containing:              |
|            |                 |   'a': UFS root filesystem             |
|            |                 |   'b': swap                            |
+============+=================+========================================+
```

## The Combined U-Boot Binary

The file `u-boot-sunxi-with-spl.bin` is a combined binary that contains
both the SPL and U-Boot proper concatenated together:

```
u-boot-sunxi-with-spl.bin
+---------------------------+
| sunxi-spl.bin             |  Starts at offset 0 in the file
| (eGON.BT0 header + SPL)   |  Written to SD sector 16
+---------------------------+
| padding                   |  Alignment to expected offset
+---------------------------+
| u-boot.bin                |  U-Boot proper
| (+ embedded DTB)          |  Written to SD ~sector 80
+---------------------------+
```

## Writing U-Boot to SD Card

Write the combined binary to the SD card at the 8KB offset:

```sh
dd if=u-boot-sunxi-with-spl.bin of=/dev/daX bs=1k seek=8 conv=notrunc
```

- `bs=1k seek=8` -- Start writing at byte offset 8192 (sector 16)
- `conv=notrunc` -- Do not truncate the output device (preserve
  existing partitions and data beyond the written region)

Replace `/dev/daX` with the actual SD card device (e.g., `/dev/da0`).

**Warning**: Double-check the target device. Writing to the wrong device
will destroy its contents.

## Verifying the eGON Header

After writing, verify that the eGON.BT0 magic is present at sector 16:

```sh
hexdump -C -n 16 -s 8192 /dev/daX
```

Expected output (first 16 bytes):

```
00002000  xx xx xx ea 65 47 4f 4e  2e 42 54 30 xx xx xx xx  |....eGON.BT0....|
```

- Bytes 0-3: ARM branch instruction (varies)
- Bytes 4-11: `eGON.BT0` magic (`65 47 4F 4E 2E 42 54 30`)
- Bytes 12-15: Checksum (varies)

## Partitioning the SD Card

### Creating the MBR Layout

Use `gpart` on FreeBSD to create the partition table:

```sh
# Destroy any existing partition scheme
gpart destroy -F da0

# Create MBR scheme
gpart create -s mbr da0

# Partition 1: FAT16, starting at 1MB (sector 2048), 32MB
gpart add -t fat16 -b 2048 -s 65536 da0

# Partition 2: FreeBSD, using remaining space
gpart add -t freebsd da0

# Create BSD disklabel inside the FreeBSD partition
gpart create -s bsd da0s2

# 'a' partition: UFS root
gpart add -t freebsd-ufs -s 1G da0s2

# 'b' partition: swap
gpart add -t freebsd-swap da0s2
```

### Formatting Partitions

```sh
# Format FAT16 partition
newfs_msdos -F 16 /dev/da0s1

# Format UFS root partition
newfs -U /dev/da0s2a
```

### Installing Boot Files to FAT Partition

```sh
mount -t msdosfs /dev/da0s1 /mnt
mkdir -p /mnt/EFI/BOOT
cp /path/to/loader.efi /mnt/EFI/BOOT/BOOTARM.EFI
umount /mnt
```

## Key Constraints

- **Sector 16 is mandatory**: The BROM is hardcoded to read from this
  location. This cannot be changed.
- **Do not partition sectors 1-15**: The MBR is at sector 0, but sectors
  1 through ~879 are used by SPL and U-Boot. The first partition must
  start after U-Boot ends (1MB / sector 2048 is a safe starting point).
- **FAT16 for boot partition**: U-Boot's FAT driver is more reliable
  with FAT16 than FAT32 for small partitions.
- **BSD disklabel required**: FreeBSD uses a BSD disklabel inside the
  MBR partition for its UFS and swap sub-partitions.

## References

- [boot-chain-overview.md](boot-chain-overview.md) -- Full boot chain
- [brom-details.md](brom-details.md) -- BROM boot media probing
- [egon-header-format.md](egon-header-format.md) -- eGON header validation
- [uboot-for-cubieboard.md](uboot-for-cubieboard.md) -- U-Boot binary details
