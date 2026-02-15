# Phase 5: Root Filesystem

## Goal

Create and configure a FreeBSD root filesystem ready for the Cubieboard.

## Prerequisites

- Phase 2 completed (successful buildworld and buildkernel)

## Steps

### 5.1 Create Staging Directories

```sh
# Create directories for FAT boot partition and UFS root
mkdir -p /tmp/cubiebsd/msdos
mkdir -p /tmp/cubiebsd/ufs
```

### 5.2 Install World and Kernel

```sh
cd /usr/src
export DESTDIR=/tmp/cubiebsd/ufs

# Install userland
make TARGET=arm TARGET_ARCH=armv7 DESTDIR=$DESTDIR installworld

# Install kernel
make TARGET=arm TARGET_ARCH=armv7 DESTDIR=$DESTDIR KERNCONF=GENERIC installkernel

# Install system configuration files
make TARGET=arm TARGET_ARCH=armv7 DESTDIR=$DESTDIR distribution
```

### 5.3 Configure the System

See [Root Filesystem Creation](../docs/build/rootfs-creation.md) for full details.

#### /etc/fstab

```sh
cat > $DESTDIR/etc/fstab << 'EOF'
# Device        Mountpoint      FStype  Options Dump    Pass
/dev/mmcsd0s2a  /               ufs     rw      1       1
/dev/mmcsd0s1   /boot/msdos     msdosfs rw      0       0
EOF
```

#### /etc/rc.conf

```sh
cat > $DESTDIR/etc/rc.conf << 'EOF'
hostname="cubiebsd"
ifconfig_emac0="DHCP"
sshd_enable="YES"
sendmail_enable="NONE"
growfs_enable="YES"
EOF
```

#### /etc/ttys (enable serial console)

Edit `/etc/ttys` to ensure `ttyu0` line reads:

```
ttyu0   "/usr/libexec/getty 3wire"   vt100   on  secure
```

#### /boot/loader.conf

```sh
cat > $DESTDIR/boot/loader.conf << 'EOF'
fdt_file="/boot/dtb/sun4i-a10-cubieboard.dtb"
console="comconsole"
comconsole_speed="115200"
EOF
```

#### Root Password

```sh
# Set root password (will prompt)
chroot $DESTDIR passwd root
```

Or for a passwordless root (less secure, for development only):

```sh
chroot $DESTDIR pw usermod root -w none
```

### 5.4 Prepare FAT Boot Partition Contents

Copy boot files to the FAT staging directory using the standard EFI path:

```sh
# Create EFI directory structure
mkdir -p /tmp/cubiebsd/msdos/EFI/BOOT

# Copy loader.efi to the standard EFI removable media path
cp $DESTDIR/boot/loader.efi /tmp/cubiebsd/msdos/EFI/BOOT/BOOTARM.EFI
```

### 5.5 Verify Directory Contents

```sh
# UFS root should have standard FreeBSD directory layout
ls $DESTDIR/
# bin boot dev etc lib libexec media mnt proc rescue root sbin sys tmp usr var

# FAT partition should have EFI loader
ls /tmp/cubiebsd/msdos/EFI/BOOT/
# BOOTARM.EFI
```

## Options & Decisions

- Root device: SD card (mmcsd0) — see [ADR-006](../decisions/006-rootfs-device.md)

## Expected Outcomes

- A complete FreeBSD root filesystem in the staging directory
- Correct `/etc/fstab`, `/etc/rc.conf`, `/etc/ttys`, `/boot/loader.conf`
- FAT boot partition contents ready (`EFI/BOOT/BOOTARM.EFI`)

## Known Risks

- Wrong serial console configuration means no output after kernel boot
- Wrong interface name in rc.conf (emac0 vs awg0) means no network — check dmesg after first boot
- Incorrect fstab entries cause boot failure at mountroot

## Verification

```sh
# Check fstab references correct device
grep mmcsd0 $DESTDIR/etc/fstab

# Check loader.conf has DTB
grep fdt_file $DESTDIR/boot/loader.conf

# Check serial console is configured
grep comconsole $DESTDIR/boot/loader.conf
grep ttyu0 $DESTDIR/etc/ttys

# Check loader.efi exists for FAT partition
ls -la /tmp/cubiebsd/msdos/EFI/BOOT/BOOTARM.EFI
```

## Log Template

Copy to `log/phase5-results.md` when implementing:

```markdown
# Phase 5 Results: Root Filesystem

## Date

## What Was Done

## What Worked

## What Didn't Work

## Deviations from Roadmap

## Lessons Learned

## Artifacts Produced

## Time Spent
```
