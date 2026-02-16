# loader.efi -- FreeBSD EFI Loader

loader.efi is FreeBSD's `loader(8)` compiled as an EFI application. It
serves as the bridge between U-Boot's EFI subsystem and the FreeBSD
kernel, reading configuration, loading the kernel and device tree, and
passing control to the kernel.

See [ADR-003](../../decisions/003-boot-method.md) for the architectural
decision behind using the EFI boot path rather than the legacy ubldr
(U-Boot API) approach.

## Overview

| Property       | Value                                          |
|----------------|------------------------------------------------|
| Full name      | EFI loader                                     |
| Source         | `sys/stand/efi/` in FreeBSD source tree        |
| Loaded by      | U-Boot EFI subsystem                           |
| Location       | `EFI/BOOT/BOOTARM.EFI` on FAT partition        |
| Reads config   | `/boot/loader.conf` on UFS root partition      |
| Loads kernel   | `/boot/kernel/kernel` from UFS root            |
| Loads DTB      | EFI-provided DTB (default); optional `fdt_file` |
| Passes to      | FreeBSD kernel with DTB blob pointer           |

## How loader.efi Works

### 1. Loaded by U-Boot EFI

U-Boot is built from source with `CONFIG_EFI_LOADER=y` and
`CONFIG_EFI_GRUB_ARM32_WORKAROUND=y`, which provides a built-in EFI
environment with proper cache flushing for 32-bit ARM. On boot, U-Boot's EFI subsystem automatically
discovers `EFI/BOOT/BOOTARM.EFI` on the FAT partition and launches it as
an EFI application. No `boot.scr` is needed.

loader.efi uses standard EFI services (not the U-Boot API) for hardware
access:

- **Console I/O**: `EFI_SIMPLE_TEXT_OUTPUT_PROTOCOL` for serial
  input/output
- **Disk I/O**: `EFI_BLOCK_IO_PROTOCOL` for reading sectors from
  MMC/SD devices
- **Memory**: EFI boot services for memory allocation and management

### 2. Reads loader.conf

loader.efi accesses the UFS root partition (the FreeBSD slice on the SD
card) and reads `/boot/loader.conf` for boot configuration:

```
# /boot/loader.conf
boot_multicons="YES"
console="comconsole,vidconsole"
comconsole_speed="115200"
vfs.root.mountfrom="ufs:/dev/mmcsd0s2a"
```

### 3. Loads Kernel and DTB

Based on the configuration, loader.efi loads:

- **Kernel**: `/boot/kernel/kernel` -- the FreeBSD kernel binary
- **DTB**: Usually the **EFI-provided** device tree blob from U-Boot. You can
  optionally load a DTB from disk via `fdt_file`.
- **Modules**: Any kernel modules specified in `loader.conf`

### 4. Boots the Kernel

loader.efi passes the DTB blob address to the kernel and transfers
control. The kernel receives the DTB pointer in ARM register r2 and
uses it to discover the hardware layout.

## Key loader.conf Variables

| Variable                | Example Value                        | Purpose                              |
|-------------------------|--------------------------------------|--------------------------------------|
| `boot_multicons`        | `YES`                                | Keep multiple consoles active         |
| `console`               | `comconsole,vidconsole`              | Console device(s)                    |
| `comconsole_speed`      | `115200`                             | Serial console baud rate             |
| `vfs.root.mountfrom`    | `ufs:/dev/mmcsd0s2a`                 | Root filesystem device               |
| `autoboot_delay`        | `3`                                  | Seconds to wait before autoboot      |
| `kernel`                | `kernel`                             | Kernel filename (under /boot/kernel/)|
| `loader_color`          | `NO`                                 | Disable ANSI colors on serial        |
| `kern.hz`               | `100`                                | Kernel tick rate                     |

## Interactive Loader Prompt

loader.efi can be interrupted during its autoboot countdown to access an
interactive prompt. This is useful for troubleshooting and one-time
configuration changes.

### Accessing the Prompt

When loader.efi starts, it displays:

```
  ______               ____   _____ _____
 |  ____|             |  _ \ / ____|  __ \
 | |__ _ __ ___  ___ | |_) | (___ | |  | |
 |  __| '__/ _ \/ _ \|  _ < \___ \| |  | |
 | |  | | |  __/  __/| |_) |____) | |__| |
 |_|  |_|  \___|\___||____/|_____/|_____/

 Hit [Enter] to boot immediately, or any other key for command prompt.
 Booting [kernel] in 3 seconds...
```

Press any key (other than Enter) to reach the `OK` prompt.

### Useful Commands

```
OK show                        # Show all variables
OK set vfs.root.mountfrom="ufs:/dev/mmcsd0s2a"
OK set fdt_file="/boot/dtb/sun4i-a10-cubieboard.dtb"
OK load kernel                 # Load the kernel
OK load /boot/dtb/sun4i-a10-cubieboard.dtb  # Load DTB
OK boot                        # Boot with current settings
OK lsdev                       # List available devices
OK ls disk0s2a:/boot/          # List files on UFS partition
OK unload                      # Unload everything, start over
```

## EFI vs U-Boot API

| Feature              | loader.efi                         | ubldr                              |
|----------------------|------------------------------------|------------------------------------|
| Hardware API         | EFI services (standard)            | U-Boot API (FreeBSD-specific)      |
| Source path          | `sys/stand/efi/`                   | `sys/stand/uboot/`                 |
| Loaded by            | U-Boot EFI subsystem               | boot.scr + go command              |
| Boot script needed   | No (EFI auto-discovery)            | Yes (boot.scr)                     |
| Linux equivalent     | GRUB/systemd-boot via EFI          | N/A (Linux doesn't use U-Boot API) |
| Transferable skills  | EFI boot flow used by Linux on ARM | FreeBSD-specific only              |

Note: The Allwinner A10 has no native UEFI firmware, but U-Boot's
`CONFIG_EFI_LOADER` provides the EFI services. This is the same
mechanism used by modern ARM Linux distributions (e.g., Fedora, Debian,
Ubuntu on ARM boards).

## FAT Partition Layout

The FAT partition must contain loader.efi at the standard EFI removable
media path for 32-bit ARM:

```
/EFI/
  BOOT/
    BOOTARM.EFI    <- loader.efi renamed to standard EFI path
```

`BOOTARM.EFI` is the standard EFI removable media path for 32-bit ARM
(`arm`), as defined by the UEFI specification. U-Boot's EFI subsystem
looks for this file automatically when no other EFI boot variables are
set. This is the ARM equivalent of `BOOTX64.EFI` on x86-64 and
`BOOTAA64.EFI` on aarch64.

## Building loader.efi from Source

loader.efi is built as part of the FreeBSD `buildworld` process:

```sh
cd /usr/src
make TARGET=arm TARGET_ARCH=armv7 buildworld
```

The resulting EFI binary can be found at:

```
/usr/obj/usr/src/arm.armv7/stand/efi/loader_lua/loader_lua.efi
```

Copy it to the FAT partition under the standard EFI path:

```sh
mkdir -p /mnt/fat/EFI/BOOT
cp /usr/obj/usr/src/arm.armv7/stand/efi/loader_lua/loader_lua.efi \
   /mnt/fat/EFI/BOOT/BOOTARM.EFI
```

## Troubleshooting

### loader.efi Not Found by U-Boot

U-Boot drops to its interactive shell instead of launching the loader.

- Verify the file exists at `EFI/BOOT/BOOTARM.EFI` on the FAT partition
  (note: directory names are case-insensitive on FAT)
- Check that the FAT partition exists and is properly formatted:
  `mmc part` and `fatls mmc 0:1` in the U-Boot shell
- Ensure U-Boot was built with `CONFIG_EFI_LOADER=y` -- this is required
  for U-Boot to provide EFI services

### Cannot Find Root Partition

```
mountroot: waiting for device /dev/mmcsd0s2a ...
```

- Ensure the FreeBSD partition is correctly created with `gpart`
- Verify `vfs.root.mountfrom` in `/boot/loader.conf` matches the
  actual device name
- Try `lsdev` at the loader prompt to see available devices

### Cannot Read UFS Partition

- Check that the UFS filesystem was created with `newfs`
- Verify the BSD disklabel is intact: `gpart show da0s2`
- The UFS partition must be the `a` sub-partition

### DTB Not Found

```
Can't find '/boot/dtb/sun4i-a10-cubieboard.dtb'
```

- Verify the DTB file exists on the UFS root partition
- Check the path in `loader.conf` matches the actual file location
- DTB files are typically installed by `make installkernel`

### loader.efi Crashes or Hangs

- Ensure U-Boot was built with `CONFIG_EFI_LOADER=y` and EFI support is
  functioning (test with `bootefi selftest` at the U-Boot shell)
- Check for memory conflicts between U-Boot and the EFI load address
- Verify the `loader_lua.efi` binary was cross-compiled for ARM
  (`TARGET=arm TARGET_ARCH=armv7`), not for the host architecture

## References

- [boot-chain-overview.md](boot-chain-overview.md) -- Full boot chain
- [uboot-for-cubieboard.md](uboot-for-cubieboard.md) -- U-Boot build and configuration
- [ADR-003](../../decisions/003-boot-method.md) -- Boot method decision (EFI path)
- FreeBSD Handbook: [The Boot Process](https://docs.freebsd.org/en/books/handbook/boot/)
- `loader(8)` man page
