# Phase 6: SD Card Image Assembly

## Goal

Assemble a complete, bootable SD card image and write it to physical media.

## Prerequisites

- Phase 2 completed (world and kernel built)
- Phase 5 completed (root filesystem prepared)
- U-Boot built from source with EFI support (see [docs/boot/uboot-for-cubieboard.md](../docs/boot/uboot-for-cubieboard.md))

## Steps

### 6.1 Review the SD Card Layout

Study [SD Card Layout](../docs/boot/sd-card-layout.md). The final image structure:

```
Offset      Size          Content
------      ----          -------
0           512 B         MBR partition table
8 KB        ~500 KB       u-boot-sunxi-with-spl.bin (SPL + U-Boot)
~1 MB       32 MB         Partition 1: FAT16 (EFI/BOOT/BOOTARM.EFI)
~33 MB      Remainder     Partition 2: FreeBSD UFS (root filesystem)
```

### 6.2 Create Filesystem Images

```sh
# Step 1: Create FAT boot partition (32 MB)
makefs -t msdos \
    -o fat_type=16 \
    -o sectors_per_cluster=1 \
    -o volume_label=MSDOSBOOT \
    -s 32m \
    /tmp/cubiebsd/boot.fat \
    /tmp/cubiebsd/msdos/

# Step 2: Create UFS root filesystem (adjust size for your SD card)
# For 8 GB SD card: use 7g
# For 16 GB SD card: use 15g
makefs -B little \
    -o label=rootfs \
    -o version=2 \
    -o softupdates=1 \
    -s 7g \
    /tmp/cubiebsd/rootfs.ufs \
    /tmp/cubiebsd/ufs/
```

### 6.3 Assemble the Disk Image

```sh
# Step 3: Create FreeBSD BSD slice (root + swap)
mkimg -s bsd \
    -p freebsd-ufs:=rootfs.ufs \
    -p freebsd-swap::512m \
    -o /tmp/cubiebsd/freebsd.part

# Step 4: Create final MBR disk image
mkimg -s mbr -f raw \
    -p fat16b:=boot.fat \
    -p freebsd:=freebsd.part \
    -o /tmp/cubiebsd/cubiebsd.img
```

### 6.4 Write U-Boot to the Image

This is critical. U-Boot must be at the 8KB offset, and the `conv=notrunc` flag must be used to avoid truncating the image:

```sh
dd if=/path/to/u-boot/u-boot-sunxi-with-spl.bin \
   of=/tmp/cubiebsd/cubiebsd.img \
   bs=1k seek=8 conv=notrunc
```

### 6.5 Verify the Image

```sh
# Check for eGON header at 8KB offset
hexdump -C -n 16 -s 8192 /tmp/cubiebsd/cubiebsd.img
# Should show: 65 47 4F 4E 2E 42 54 30 (eGON.BT0)

# Check image size
ls -lh /tmp/cubiebsd/cubiebsd.img

# Mount and inspect (from FreeBSD)
mdconfig -a -t vnode -f /tmp/cubiebsd/cubiebsd.img -u 0
gpart show md0
mount_msdosfs /dev/md0s1 /mnt
ls /mnt/EFI/BOOT/   # Should show BOOTARM.EFI
umount /mnt
mdconfig -d -u 0
```

### 6.6 Write to Physical SD Card

Insert SD card into the build VM (or transfer image to macOS):

```sh
# From FreeBSD VM
dd if=/tmp/cubiebsd/cubiebsd.img of=/dev/da0 bs=1m status=progress

# From macOS (after transferring the image)
diskutil list                      # Find SD card device
diskutil unmountDisk /dev/diskN    # Unmount all partitions
sudo dd if=cubiebsd.img of=/dev/rdiskN bs=1m
```

### 6.7 Quick-Start Alternative

Skip the build entirely and use a pre-built image:

```sh
# Download pre-built FreeBSD armv7 image
fetch https://download.freebsd.org/releases/arm/armv7/ISO-IMAGES/14.2/FreeBSD-14.2-RELEASE-arm-armv7-GENERICSD.img.xz

# Decompress and write to SD card
xz -d FreeBSD-14.2-RELEASE-arm-armv7-GENERICSD.img.xz
dd if=FreeBSD-14.2-RELEASE-arm-armv7-GENERICSD.img of=/dev/da0 bs=1m

# Overwrite U-Boot with Cubieboard-specific version (built from source with EFI)
dd if=/path/to/u-boot/u-boot-sunxi-with-spl.bin \
   of=/dev/da0 bs=1k seek=8 conv=notrunc
```

## Options & Decisions

- Boot method: loader.efi via U-Boot EFI — see [ADR-003](../decisions/003-boot-method.md)
- Root device: SD card (mmcsd0) — see [ADR-006](../decisions/006-rootfs-device.md)
- Image size depends on SD card capacity
- FAT partition at 32 MB is sufficient for boot files
- Swap at 512 MB is a reasonable default for 1 GB RAM

## Expected Outcomes

- A complete `.img` file that can be written to an SD card
- The image contains: MBR, U-Boot at 8KB, FAT boot partition, FreeBSD UFS root
- The SD card boots the Cubieboard to a FreeBSD login prompt

## Known Risks

- Forgetting `conv=notrunc` when writing U-Boot will truncate the image
- Wrong SD card device path can overwrite the wrong disk — triple-check before `dd`
- Image size must not exceed SD card capacity
- Some SD cards have slightly different sizes — leave a small margin

## Verification

After writing to SD card:

```sh
# Verify partition table
gpart show da0

# Verify eGON header
hexdump -C -n 16 -s 8192 /dev/da0
# Expected: 65 47 4F 4E 2E 42 54 30

# Mount FAT partition
mount_msdosfs /dev/da0s1 /mnt
ls /mnt/EFI/BOOT/   # BOOTARM.EFI
umount /mnt
```

## Log Template

Copy to `log/phase6-results.md` when implementing:

```markdown
# Phase 6 Results: SD Card Image

## Date

## What Was Done

## What Worked

## What Didn't Work

## Deviations from Roadmap

## Lessons Learned

## Artifacts Produced

## Time Spent
```
