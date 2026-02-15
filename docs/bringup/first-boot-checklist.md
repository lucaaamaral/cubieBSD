# First Boot Checklist

Step-by-step guide for booting cubieBSD on the Cubieboard for the first time.

## Prerequisites

Before starting, ensure you have:

- SD card with the cubieBSD image written (see build documentation)
- USB-UART adapter connected (see [Serial Console Setup](serial-console-setup.md))
- Terminal emulator open at **115200 8N1**
- 5V power supply (barrel jack or micro-USB)

## Boot Checklist

Work through each step in order. Check off each item as it succeeds.

### Hardware Setup

- [ ] **1. Insert SD card** into the Cubieboard microSD slot (spring-loaded push-push connector on the underside of the board)
- [ ] **2. Connect USB-UART adapter** -- GND, RX, TX only (do NOT connect VCC)
- [ ] **3. Open terminal emulator** at 115200 8N1

### Power On

- [ ] **4. Connect power** via 5V barrel jack (preferred) or micro-USB

### U-Boot SPL

- [ ] **5. Watch for U-Boot SPL banner**

Expected output:

```
U-Boot SPL 2025.10 (...)
DRAM: 1024 MiB
Trying to boot from MMC1
```

If nothing appears within 2-3 seconds, see
[Troubleshooting: No Serial Output](troubleshooting/no-serial-output.md).

- [ ] **6. Verify DRAM detection: `DRAM: 1024 MiB`**

The Cubieboard has 1 GiB of DDR3 RAM. If DRAM size is wrong or SPL hangs at
DRAM initialization, there may be a hardware issue.

### U-Boot Proper

- [ ] **7. Watch for U-Boot proper banner**

Expected output:

```
U-Boot 2025.10 (...)

CPU:   Allwinner A10 (SUN4I)
Model: Cubietech Cubieboard
DRAM:  1 GiB
```

If U-Boot SPL appears but U-Boot proper does not, see
[Troubleshooting: U-Boot Hangs](troubleshooting/uboot-hangs.md).

- [ ] **8. Watch for autoboot countdown**

Expected output:

```
Hit any key to stop autoboot:  3
```

You can press any key here to enter the U-Boot shell for manual debugging.
If you do nothing, boot continues automatically.

### loader.efi (FreeBSD EFI Loader)

- [ ] **9. Watch for loader.efi loading**

Expected output:

```
Scanning disks on usb, mmc...
Found EFI removable media binary EFI/BOOT/BOOTARM.EFI
```

loader.efi is the FreeBSD EFI boot loader, launched by U-Boot's EFI
subsystem. It reads `/boot/loader.conf` and loads the kernel and modules.

### Kernel Boot

- [ ] **10. Watch for kernel boot messages**

Expected output:

```
FreeBSD 14.2-RELEASE ...
Copyright (c) 1992-2024 The FreeBSD Project.
```

If the kernel panics, see
[Troubleshooting: Kernel Panic](troubleshooting/kernel-panic.md).

- [ ] **11. Watch for device attachment messages**

Look for these key devices:

```
aw_mmc0: <Allwinner Integrated MMC/SD controller> ...
mmcsd0: ...
awg0: <Allwinner Gigabit Ethernet> ...   (or emac0 on older kernels)
ehci0: <Allwinner Integrated USB 2.0 controller> ...
```

### Root Filesystem

- [ ] **12. Watch for login prompt**

Expected output:

```
FreeBSD/arm (cubiebsd) (ttyu0)

login:
```

If you see `mountroot>` instead, see
[Troubleshooting: mountroot Prompt](troubleshooting/mountroot-prompt.md).

### Login and Validate

- [ ] **13. Login as root**

The default root password depends on how the image was built. Check the build
documentation for credentials.

## Basic Validation After Login

Run these commands to verify the system is working correctly:

```sh
# System identification
uname -a
# Expected: FreeBSD cubiebsd 14.2-RELEASE FreeBSD 14.2-RELEASE ... arm

# Boot messages (check for errors)
dmesg | head -50

# Network interfaces
ifconfig
# Look for emac0 or awg0 with an IP address

# Disk usage
df -h
# Verify root filesystem is mounted and has free space

# Hardware model
sysctl hw.model
# Expected: hw.model: Allwinner A10 (SUN4I)

# Thermal sensor (if supported)
sysctl dev.aw_thermal
```

## What to Do If a Stage Fails

| Stage | Failure | See |
|-------|---------|-----|
| Steps 5-6 | No output at all | [No Serial Output](troubleshooting/no-serial-output.md) |
| Steps 7-8 | SPL works, U-Boot hangs | [U-Boot Hangs](troubleshooting/uboot-hangs.md) |
| Step 10 | Kernel panic | [Kernel Panic](troubleshooting/kernel-panic.md) |
| Step 12 | mountroot prompt | [mountroot Prompt](troubleshooting/mountroot-prompt.md) |
| After login | No network | [No Network](troubleshooting/no-network.md) |
| Any stage | Board completely dead | [FEL Recovery](troubleshooting/fel-recovery.md) |
