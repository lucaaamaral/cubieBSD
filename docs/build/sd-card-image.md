# SD Card Image Assembly

## Overview

This document describes the complete process of assembling a bootable SD card image for the Cubieboard. The process involves creating filesystem images, combining them into a partitioned disk image, and writing the U-Boot bootloader at the correct offset.

The SD card layout uses MBR partitioning with the following structure:

```
Offset    Size     Content
0         8 KB     MBR partition table
8 KB      ~400 KB  U-Boot SPL + U-Boot (written with dd, conv=notrunc)
1 MB      32 MB    Partition 1: FAT16 boot partition (/boot/msdos)
33 MB     ~3 GB    Partition 2: FreeBSD slice (UFS root + swap)
```

## Prerequisites

- Completed `buildworld`, `buildkernel`, and `installworld`/`installkernel`/`distribution` (see `docs/build/cross-compilation.md`)
- Root filesystem configured (see `docs/build/rootfs-creation.md`)
- U-Boot built from source with EFI support (see `docs/boot/uboot-for-cubieboard.md`)

## Step-by-Step Image Creation

### Prepare the Directory Layout

Before creating filesystem images, organize the staging area into the two partition contents:

```sh
# UFS root filesystem content is already in $DESTDIR from installworld/installkernel/distribution

# Create FAT boot partition content directory with EFI structure
mkdir -p /path/to/msdos/EFI/BOOT

# Copy loader.efi to the standard EFI removable media path
cp $DESTDIR/boot/loader.efi /path/to/msdos/EFI/BOOT/BOOTARM.EFI
```

### Step 1: Create FAT Boot Partition Image

```sh
makefs -t msdos \
  -o fat_type=16 \
  -o sectors_per_cluster=1 \
  -o volume_label=MSDOSBOOT \
  -s 32m \
  boot.fat /path/to/msdos/
```

Options explained:

- `-t msdos`: Create a FAT filesystem.
- `-o fat_type=16`: Use FAT16. FAT16 is required for compatibility with U-Boot's FAT driver on older SoCs.
- `-o sectors_per_cluster=1`: Minimize wasted space (each cluster = 1 sector = 512 bytes).
- `-o volume_label=MSDOSBOOT`: Set the volume label for easy identification.
- `-s 32m`: Set the partition size to 32 MB. This is more than sufficient for `loader.efi`.

### Step 2: Create UFS Root Filesystem Image

```sh
makefs -B little \
  -o label=rootfs \
  -o version=2 \
  -o softupdates=1 \
  -s 3g \
  rootfs.ufs $DESTDIR/
```

Options explained:

- `-B little`: Little-endian byte order (ARM is little-endian).
- `-o label=rootfs`: Set the UFS volume label.
- `-o version=2`: Use UFS2 (the modern UFS version with large file support and extended attributes).
- `-o softupdates=1`: Enable soft updates for improved filesystem consistency and performance. Soft updates provide crash recovery without the performance cost of full journaling.
- `-s 3g`: Set the filesystem size to 3 GB. This should be large enough for the base system with room for packages. The `growfs` service (enabled in `rc.conf`) will expand this to fill the SD card on first boot.

### Step 3: Create BSD Slice

The BSD slice contains the UFS root partition and a swap partition, using the BSD disklabel partitioning scheme nested inside the MBR partition:

```sh
mkimg -s bsd \
  -p freebsd-ufs:=rootfs.ufs \
  -p freebsd-swap::512m \
  -o freebsd.part
```

Options explained:

- `-s bsd`: Use BSD disklabel partitioning within this slice.
- `-p freebsd-ufs:=rootfs.ufs`: Create a UFS partition using the image file `rootfs.ufs`. This becomes the `a` partition (i.e., `/dev/mmcsd0s2a`).
- `-p freebsd-swap::512m`: Create a 512 MB swap partition. This becomes the `b` partition (i.e., `/dev/mmcsd0s2b`). 512 MB of swap is reasonable for a system with 1 GB RAM.
- `-o freebsd.part`: Output filename.

### Step 4: Create Final MBR Disk Image

```sh
mkimg -s mbr -f raw \
  -p fat16b:=boot.fat \
  -p freebsd:=freebsd.part \
  -o cubiebsd.img
```

Options explained:

- `-s mbr`: Use MBR (Master Boot Record) partitioning.
- `-f raw`: Output a raw disk image (no container format like VMDK or QCOW2).
- `-p fat16b:=boot.fat`: First MBR partition is FAT16B (LBA), using the boot partition image.
- `-p freebsd:=freebsd.part`: Second MBR partition is a FreeBSD slice, using the BSD slice image.
- `-o cubiebsd.img`: Output filename for the final disk image.

### Step 5: Write U-Boot Bootloader

**CRITICAL**: U-Boot must be written at an 8 KB (sector 16) offset from the beginning of the SD card. This is a fixed requirement of the Allwinner A10's boot ROM, which looks for the boot0 (SPL) header at this exact location.

```sh
dd if=/path/to/u-boot/u-boot-sunxi-with-spl.bin \
   of=cubiebsd.img \
   bs=1k seek=8 conv=notrunc
```

**WARNING**: The `conv=notrunc` flag is essential. Without it, `dd` will truncate the image file to the size of the U-Boot binary, destroying the partition table and all filesystem data. This is the single most common mistake when building SD card images.

Parameters explained:

- `if=...`: Input file: the combined SPL + U-Boot binary built from source (see `docs/boot/uboot-for-cubieboard.md`).
- `of=cubiebsd.img`: Output file: the disk image created in Step 4.
- `bs=1k`: Block size of 1 KB.
- `seek=8`: Skip 8 blocks (8 KB) before writing. This places U-Boot at the 8 KB offset.
- `conv=notrunc`: Do NOT truncate the output file.

## Writing to a Physical SD Card

Insert an SD card into the FreeBSD host (or a card reader). Identify the device:

```sh
# List available devices
camcontrol devlist
# or
geom disk list
```

The SD card will typically appear as `/dev/da0`. Verify by checking the disk size.

Write the image:

```sh
dd if=cubiebsd.img of=/dev/da0 bs=1m
```

**WARNING**: Double-check the device name. Writing to the wrong device will destroy data.

## Verification Steps

After writing the image to the SD card, verify the result:

### Check Partition Table

```sh
gpart show da0
```

Expected output should show:

```
=>      start      count  type
        0          1      - free -
        2048       65536  fat16b  [1]
        67584      ...    freebsd [2]
```

### Verify U-Boot (eGON Header)

The Allwinner boot ROM expects an eGON header at 8 KB offset. Verify:

```sh
hexdump -C -n 16 -s 8192 da0
```

Expected: the first bytes should contain the eGON.BT0 magic string (`65 47 4f 4e 2e 42 54 30`).

### Mount and Verify FAT Partition

```sh
mount -t msdosfs /dev/da0s1 /mnt
ls /mnt/EFI/BOOT/
# Should contain: BOOTARM.EFI
umount /mnt
```

### Mount and Verify UFS Partition

```sh
mount /dev/da0s2a /mnt
cat /mnt/etc/fstab
cat /mnt/etc/rc.conf
ls /mnt/boot/kernel/kernel
ls /mnt/boot/dtb/sun4i-a10-cubieboard.dtb
umount /mnt
```

## Quick-Start Alternative: Pre-built GENERICSD Image

If you do not need a custom-built system, you can use FreeBSD's pre-built GENERICSD image and simply overwrite U-Boot for Cubieboard compatibility:

```sh
# Download the pre-built image
fetch https://download.freebsd.org/releases/arm/armv7/ISO-IMAGES/14.2/FreeBSD-14.2-RELEASE-arm-armv7-GENERICSD.img.xz

# Decompress
xz -d FreeBSD-14.2-RELEASE-arm-armv7-GENERICSD.img.xz

# Write to SD card
dd if=FreeBSD-14.2-RELEASE-arm-armv7-GENERICSD.img of=/dev/da0 bs=1m

# Overwrite U-Boot with Cubieboard-specific bootloader
dd if=/path/to/u-boot/u-boot-sunxi-with-spl.bin \
   of=/dev/da0 bs=1k seek=8 conv=notrunc
```

This approach is faster and produces a working system, but uses the default GENERICSD configuration rather than a customized cubieBSD configuration.

## Troubleshooting

### System Does Not Boot (No Serial Output)

- Verify U-Boot is written at the correct offset (8 KB). Check the eGON header.
- Ensure the SD card is inserted fully and the Cubieboard is set to boot from SD.
- Try a different SD card. Some cards have compatibility issues with the A10 boot ROM.

### U-Boot Starts But Kernel Does Not Load

- Verify `EFI/BOOT/BOOTARM.EFI` exists on the FAT partition.
- Check that the DTB file path in `/boot/loader.conf` matches the actual file location.
- Connect a serial console (115200 baud) to see U-Boot and loader output.

### Kernel Panics During Boot

- Verify `/etc/fstab` has the correct device names (`/dev/mmcsd0s2a`).
- Ensure the root filesystem is UFS2 (not UFS1) with little-endian byte order.
- Check that `distribution` was run (missing `/etc` files cause early boot failures).

### Filesystem Is Read-Only After Boot

- Check that `/etc/fstab` specifies `rw` for the root filesystem.
- Run `fsck` manually if the filesystem was not cleanly unmounted.

## Complete Build Script

For reference, here is the complete sequence from build to image:

```sh
#!/bin/sh
set -e

SRCDIR=/usr/src
DESTDIR=/tmp/cubiebsd-rootfs
MSDOSDIR=/tmp/cubiebsd-msdos
IMGDIR=/tmp/cubiebsd-img
UBOOT=/path/to/u-boot/u-boot-sunxi-with-spl.bin

# Build
cd $SRCDIR
make -j$(sysctl -n hw.ncpu) TARGET=arm TARGET_ARCH=armv7 buildworld
make -j$(sysctl -n hw.ncpu) TARGET=arm TARGET_ARCH=armv7 KERNCONF=GENERIC buildkernel

# Install to staging
mkdir -p $DESTDIR $MSDOSDIR $IMGDIR
make TARGET=arm TARGET_ARCH=armv7 DESTDIR=$DESTDIR installworld
make TARGET=arm TARGET_ARCH=armv7 DESTDIR=$DESTDIR KERNCONF=GENERIC installkernel
make TARGET=arm TARGET_ARCH=armv7 DESTDIR=$DESTDIR distribution

# Configure rootfs (see docs/build/rootfs-creation.md for details)
# ... edit $DESTDIR/etc/fstab, rc.conf, ttys, boot/loader.conf ...

# Prepare FAT partition (EFI boot path)
mkdir -p $MSDOSDIR/EFI/BOOT
cp $DESTDIR/boot/loader.efi $MSDOSDIR/EFI/BOOT/BOOTARM.EFI

# Create images
cd $IMGDIR
makefs -t msdos -o fat_type=16 -o sectors_per_cluster=1 -o volume_label=MSDOSBOOT -s 32m boot.fat $MSDOSDIR/
makefs -B little -o label=rootfs -o version=2 -o softupdates=1 -s 3g rootfs.ufs $DESTDIR/
mkimg -s bsd -p freebsd-ufs:=rootfs.ufs -p freebsd-swap::512m -o freebsd.part
mkimg -s mbr -f raw -p fat16b:=boot.fat -p freebsd:=freebsd.part -o cubiebsd.img
dd if=$UBOOT of=cubiebsd.img bs=1k seek=8 conv=notrunc

echo "Image created: $IMGDIR/cubiebsd.img"
```

## References

- FreeBSD `makefs(8)` manual page
- FreeBSD `mkimg(1)` manual page
- U-Boot documentation for Allwinner platforms
- ADR-006: Root filesystem device decision
- `docs/build/rootfs-creation.md`: Root filesystem configuration
- `docs/build/cross-compilation.md`: Build commands
- `docs/build/build-environment-setup.md`: Build environment setup
