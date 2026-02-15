# U-Boot for Cubieboard

U-Boot is the primary bootloader used by cubieBSD on the Cubieboard
(Allwinner A10, ARM Cortex-A8). For this project, U-Boot is built from
source with EFI support enabled (`CONFIG_EFI_LOADER=y`), allowing it to
boot `loader.efi` (FreeBSD's EFI loader) directly via the standard EFI
removable media path. No boot script is needed.

See [ADR-002](../../decisions/002-bootloader.md) for the bootloader decision
and [ADR-003](../../decisions/003-boot-method.md) for the boot method choice.

## Building from Source

Building U-Boot from source is the primary method for cubieBSD. The
FreeBSD port `sysutils/u-boot-cubieboard` does not enable EFI support,
so a source build with `CONFIG_EFI_LOADER=y` is required.

### Prerequisites

On FreeBSD:

```sh
pkg install arm-none-eabi-gcc arm-none-eabi-binutils dtc swig python3
```

On macOS (via Homebrew):

```sh
brew install arm-none-eabi-gcc dtc swig python3
```

### Clone and Build

```sh
git clone https://source.denx.de/u-boot/u-boot.git
cd u-boot
git checkout v2025.10

make Cubieboard_defconfig
```

### Enable EFI Support

After running defconfig, enable EFI support and the ARM32 cache
workaround:

```sh
./scripts/config --enable CONFIG_EFI_LOADER
./scripts/config --enable CONFIG_EFI_GRUB_ARM32_WORKAROUND
```

Both options are required:

- **`CONFIG_EFI_LOADER`**: Activates U-Boot's built-in EFI subsystem,
  which discovers and launches `EFI/BOOT/BOOTARM.EFI` on the FAT
  partition.

- **`CONFIG_EFI_GRUB_ARM32_WORKAROUND`**: Flushes the CPU data and
  instruction caches before launching an EFI application. On 32-bit ARM,
  U-Boot's EFI subsystem does not properly flush caches by default.
  Without this option, `loader.efi` may execute stale or corrupted
  instructions from cache, causing a hang or crash immediately after
  U-Boot transfers control. This issue does not affect aarch64 or x86.
  The FreeBSD `sysutils/u-boot-cubieboard` port enables this option.

`Cubieboard_defconfig` does not enable either option by default.

### Cross-Compile

```sh
make CROSS_COMPILE=arm-none-eabi- -j$(nproc)
```

The output binary is `u-boot-sunxi-with-spl.bin` in the build directory.

## The Combined Binary

The file `u-boot-sunxi-with-spl.bin` is a single binary containing
multiple components:

```
u-boot-sunxi-with-spl.bin
|
+-- sunxi-spl.bin        SPL (loaded by BROM to SRAM at 0x00000000)
|                         Initializes DRAM, loads U-Boot proper
|
+-- u-boot.bin            U-Boot proper (loaded by SPL to DRAM)
|                         Full bootloader with shell and drivers
|
+-- u-boot.dtb            Embedded device tree for U-Boot's own use
                          (hardware descriptions for U-Boot drivers)
```

## Writing to SD Card

Write the combined binary to the SD card at the 8KB offset required by
the Allwinner BROM:

```sh
dd if=u-boot-sunxi-with-spl.bin of=/dev/da0 bs=1k seek=8 conv=sync
```

- `bs=1k seek=8` -- Write starting at byte offset 8192 (SD sector 16)
- `conv=sync` -- Pad input blocks to the full block size

See [sd-card-layout.md](sd-card-layout.md) for the complete SD card
layout.

## EFI Boot Process

When U-Boot is built with `CONFIG_EFI_LOADER=y`, it provides a built-in
EFI subsystem that implements EFI boot services. The boot process works
as follows:

1. On autoboot, U-Boot's EFI subsystem scans the FAT partition for the
   standard EFI removable media path: `EFI/BOOT/BOOTARM.EFI`
2. It launches this file as an EFI application -- this is `loader.efi`
   (FreeBSD's `loader(8)` compiled as an EFI binary)
3. `loader.efi` reads `/boot/loader.conf` from the UFS root partition,
   loads the kernel and DTB, and hands off to the kernel

No `boot.scr` is needed. This is the standard EFI removable media boot
path, the same mechanism used on x86 and aarch64 EFI systems.

The boot sequence is:

```
U-Boot -> EFI -> loader.efi -> kernel
```

## U-Boot Environment Variables

Key environment variables used in the cubieBSD EFI boot flow:

| Variable    | Value                          | Purpose                        |
|-------------|--------------------------------|--------------------------------|
| `bootcmd`   | (EFI default)                  | Runs EFI boot manager          |
| `fdtfile`   | `sun4i-a10-cubieboard.dtb`     | Device tree blob filename      |
| `console`   | `ttyS0,115200`                 | Serial console configuration   |

### Viewing the Environment

From the U-Boot shell:

```
=> printenv
=> printenv bootcmd
```

### Modifying Variables

```
=> setenv bootargs console=ttyS0,115200
=> saveenv
```

Note: `saveenv` writes to the SD card's U-Boot environment storage area.

## Interrupting Autoboot

When U-Boot starts, it displays:

```
Hit any key to stop autoboot:  3
```

Press any key within 3 seconds to drop to the U-Boot interactive shell.
This is useful for debugging boot problems or manually loading different
kernels.

## Manual Boot Commands

If autoboot fails or you need to boot manually, use the U-Boot shell.

### Boot via EFI Manually

```
=> bootefi bootmgr
```

### Fallback: Load loader.efi Directly

```
=> fatload mmc 0:1 ${loadaddr} EFI/BOOT/BOOTARM.EFI
=> bootefi ${loadaddr}
```

### Check MMC Device

```
=> mmc info
=> mmc part
=> fatls mmc 0:1
```

### Network Boot via TFTP

```
=> setenv serverip 192.168.1.100
=> setenv ipaddr 192.168.1.50
=> tftp ${loadaddr} loader.efi
=> bootefi ${loadaddr}
```

## Troubleshooting

### No Output on Serial Console

- Verify UART TX/RX connections (3.3V TTL, not RS-232)
- Check baud rate: 115200 8N1
- Ensure U-Boot binary is written at the correct offset (sector 16)

### "Bad magic number" Error

- The eGON header is corrupt or U-Boot was written to the wrong offset
- Re-write with `dd` at `bs=1k seek=8`

### U-Boot Hangs During DRAM Init

- This indicates a SPL problem, not U-Boot proper
- Check DRAM timing parameters
- Try a known-good U-Boot binary

### U-Boot Starts but Cannot Find BOOTARM.EFI

- Verify FAT partition exists: `mmc part` in U-Boot shell
- List files: `fatls mmc 0:1` and `fatls mmc 0:1 EFI/BOOT/`
- Ensure `EFI/BOOT/BOOTARM.EFI` is present on the FAT partition
  (not the UFS partition)
- Check that `CONFIG_EFI_LOADER` was enabled at U-Boot build time

## References

- [boot-chain-overview.md](boot-chain-overview.md) -- Full boot chain
- [sd-card-layout.md](sd-card-layout.md) -- SD card sector layout
- [loader-efi.md](loader-efi.md) -- Next stage: loader.efi
- [ADR-003](../../decisions/003-boot-method.md) -- Boot method decision
- [U-Boot documentation](https://docs.u-boot.org/)
- [FreeBSD Wiki: U-Boot](https://wiki.freebsd.org/arm/U-Boot)
