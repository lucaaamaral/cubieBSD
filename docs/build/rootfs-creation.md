# Root Filesystem Configuration

## Overview

After running `installworld`, `installkernel`, and `distribution` into the staging directory (`$DESTDIR`), the root filesystem contains all the binaries, libraries, and default configuration files for a FreeBSD system. However, several configuration files must be customized for the Cubieboard to boot and operate correctly.

This document describes the required configuration changes.

## Prerequisites

The staging directory must already be populated. See `docs/build/cross-compilation.md` for the installation commands:

```sh
export DESTDIR=/path/to/staging
make TARGET=arm TARGET_ARCH=armv7 DESTDIR=$DESTDIR installworld
make TARGET=arm TARGET_ARCH=armv7 DESTDIR=$DESTDIR KERNCONF=GENERIC installkernel
make TARGET=arm TARGET_ARCH=armv7 DESTDIR=$DESTDIR distribution
```

All file paths below are relative to `$DESTDIR`.

## /etc/fstab

The filesystem table tells the kernel which filesystems to mount at boot. For the Cubieboard's SD card layout:

```
# Device          Mountpoint    FStype    Options    Dump    Pass
/dev/mmcsd0s2a    /             ufs       rw         1       1
/dev/mmcsd0s1     /boot/msdos   msdosfs   rw         0       0
```

Explanation:

- **`/dev/mmcsd0s2a`**: The UFS root filesystem on the second MBR partition (the FreeBSD slice), first BSD sub-partition. `mmcsd0` is the SD card device, `s2` is the second MBR slice, and `a` is the first BSD partition within that slice.
- **`/dev/mmcsd0s1`**: The FAT16 boot partition on the first MBR partition. This is mounted at `/boot/msdos` to provide access to the EFI boot files (`loader.efi`).
- **Dump and Pass**: `1 1` for the root filesystem enables dump backups and fsck at boot. `0 0` for the FAT partition disables both.

Write this file:

```sh
cat > $DESTDIR/etc/fstab << 'EOF'
# Device          Mountpoint    FStype    Options    Dump    Pass
/dev/mmcsd0s2a    /             ufs       rw         1       1
/dev/mmcsd0s1     /boot/msdos   msdosfs   rw         0       0
EOF
```

## /etc/rc.conf

The system configuration file controls services and basic system settings:

```sh
cat > $DESTDIR/etc/rc.conf << 'EOF'
hostname="cubiebsd"
ifconfig_emac0="DHCP"
sshd_enable="YES"
sendmail_enable="NONE"
growfs_enable="YES"
EOF
```

Explanation:

- **`hostname="cubiebsd"`**: Sets the system hostname.
- **`ifconfig_emac0="DHCP"`**: Configures the Ethernet interface (`emac0`) to obtain an IP address via DHCP. The A10's integrated Ethernet controller appears as `emac0` in FreeBSD.
- **`sshd_enable="YES"`**: Enables the SSH daemon at boot. This is essential for remote access, especially if you do not have a serial console connected.
- **`sendmail_enable="NONE"`**: Disables sendmail. This eliminates boot delays caused by DNS lookups and is appropriate for an embedded system.
- **`growfs_enable="YES"`**: Enables automatic filesystem growth on first boot. If the SD card is larger than the image, `growfs` will expand the root filesystem to fill the available space. This is a one-time operation.

## /etc/ttys

The terminal configuration file must be edited to enable the serial console on UART0. Find the line for `ttyu0` and ensure it is configured as follows:

```
ttyu0   "/usr/libexec/getty 3wire"   vt100   on   secure
```

Key settings:

- **`ttyu0`**: The first serial port (UART0), which is the Cubieboard's debug UART on the pin header.
- **`3wire`**: A getty configuration that works with simple 3-wire serial connections (TX, RX, GND) without hardware flow control.
- **`vt100`**: Terminal type. The `vt100` type is widely compatible with terminal emulators.
- **`on`**: Enables login on this terminal.
- **`secure`**: Allows root login directly on this terminal. This is appropriate for a serial console that requires physical access.

To edit this file:

```sh
# Use sed or manually edit $DESTDIR/etc/ttys
# Find the ttyu0 line and ensure it reads:
# ttyu0  "/usr/libexec/getty 3wire"  vt100  on  secure
```

If the `ttyu0` line has `off` instead of `on`, change it to `on`.

## /boot/loader.conf

The bootloader configuration file tells the FreeBSD loader which device tree and console to use:

```sh
cat > $DESTDIR/boot/loader.conf << 'EOF'
fdt_file="/boot/dtb/sun4i-a10-cubieboard.dtb"
console="comconsole"
comconsole_speed="115200"
EOF
```

Explanation:

- **`fdt_file`**: Specifies the Device Tree Blob to load. This file is installed by `installkernel` to `/boot/dtb/sun4i-a10-cubieboard.dtb`. The DTB describes the Cubieboard's hardware to the kernel.
- **`console="comconsole"`**: Directs console output to the serial port (COM console) instead of a video display. This is necessary because HDMI output is not fully functional on the A10.
- **`comconsole_speed="115200"`**: Sets the serial console baud rate to 115200, matching the `chosen/stdout-path` setting in the Device Tree.

## User Accounts

### Setting the Root Password

By default, the root account has no password, which means root login is only possible on the console (serial terminal). To set a root password for the target system:

```sh
# Chroot into the staging directory (works only if host and target are same arch)
# For cross-architecture, use a different approach:

# Option 1: Pre-generate a password hash and write it directly
HASH=$(openssl passwd -6 "your-password-here")
sed -i '' "s|^root:[^:]*:|root:${HASH}:|" $DESTDIR/etc/master.passwd
pwd_mkdb -p -d $DESTDIR/etc $DESTDIR/etc/master.passwd

# Option 2: Boot the system and set the password on first login
# (login as root with no password on the serial console, then run passwd)
```

### Creating a Regular User (Optional)

For security, create a regular user account and add it to the `wheel` group for `su` access:

```sh
# This is easier to do on first boot via the serial console:
# pw useradd -n cubie -m -G wheel -s /bin/sh
# passwd cubie
```

## /boot/msdos Directory

The FAT boot partition must contain the FreeBSD EFI loader at `EFI/BOOT/BOOTARM.EFI`. The contents of this partition are assembled separately during the SD card image creation process. See `docs/build/sd-card-image.md` for details.

Ensure the mount point directory exists:

```sh
mkdir -p $DESTDIR/boot/msdos
```

## Verification Checklist

Before proceeding to SD card image creation, verify that the following files exist and are correctly configured:

```sh
# Check fstab
cat $DESTDIR/etc/fstab

# Check rc.conf
cat $DESTDIR/etc/rc.conf

# Check loader.conf
cat $DESTDIR/boot/loader.conf

# Check that the DTB exists
ls $DESTDIR/boot/dtb/sun4i-a10-cubieboard.dtb

# Check that the kernel exists
ls $DESTDIR/boot/kernel/kernel

# Check that ttyu0 is enabled
grep ttyu0 $DESTDIR/etc/ttys
```

## Decision Reference

The decision to use `/dev/mmcsd0s2a` as the root device (MBR partition layout with a BSD slice containing UFS) is documented in **ADR-006**.

## Next Steps

Proceed to `docs/build/sd-card-image.md` to assemble the configured root filesystem into a bootable SD card image.
