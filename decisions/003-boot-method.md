# ADR-003: Boot Method

## Status

Accepted (revised)

## Context

U-Boot is the bootloader for this project (see [ADR-002](002-bootloader.md)). FreeBSD on ARM supports two loader paths from U-Boot to the kernel. We need to choose which one to use for the Cubieboard. A key project goal is learning hardware bringup in a way that transfers to Linux later.

## Options Considered

### Option A: ubldr (U-Boot API Loader)

- **Pros:**
  - `ubldr` is FreeBSD's `loader(8)` compiled to use the U-Boot API
  - The `sysutils/u-boot-cubieboard` port (v2025.10) explicitly patches U-Boot to enable the API and includes a `boot.scr` that loads `ubldr.bin`
  - Well-documented path for older ARM boards
  - Proven to work on Cubieboard and similar Allwinner boards

- **Cons:**
  - Legacy approach; FreeBSD is gradually moving toward EFI on ARM
  - Depends on U-Boot API support being compiled in
  - U-Boot API is FreeBSD-specific; not used by Linux
  - Using a pre-built port hides the U-Boot build process, reducing learning value

### Option B: loader.efi (EFI Path)

- **Pros:**
  - Modern approach used on newer ARM and ARM64 platforms
  - Consistent with how FreeBSD boots on x86 and aarch64
  - EFI is the standard boot interface for Linux on ARM — skills transfer directly
  - Requires building U-Boot from source, which teaches U-Boot configuration, defconfig, cross-compilation — all directly applicable to Linux bringup
  - No boot.scr needed; U-Boot's EFI subsystem discovers `EFI/BOOT/BOOTARM.EFI` automatically
  - Standard EFI boot path is well-understood across operating systems

- **Cons:**
  - The `u-boot-cubieboard` FreeBSD port does NOT enable EFI — must build U-Boot from source
  - More steps than installing a pre-built port
  - Less tested on 32-bit armv7 than on aarch64 (but supported in modern U-Boot)

## Decision

**loader.efi (EFI Path)**

The primary goal of this project is learning hardware bringup in a way that transfers to Linux. The EFI boot path is the standard for modern ARM Linux and FreeBSD alike. Building U-Boot from source with `CONFIG_EFI_LOADER=y` teaches the U-Boot build system (defconfig, Kconfig, cross-compilation with `arm-none-eabi-gcc`) — skills that apply directly to Linux board bringup.

While the FreeBSD port provides a simpler ubldr path, it hides the U-Boot build process and uses a FreeBSD-specific API that does not exist in the Linux boot flow.

## Consequences

- Build U-Boot from source with `Cubieboard_defconfig` + `CONFIG_EFI_LOADER=y`
- Cross-compile using `arm-none-eabi-gcc` (available via Homebrew on macOS or pkg on FreeBSD)
- Install `u-boot-sunxi-with-spl.bin` at 8KB offset on SD card (same as before)
- Place `loader.efi` at `EFI/BOOT/BOOTARM.EFI` on the FAT partition
- No `boot.scr` is needed — U-Boot's EFI subsystem finds and runs the EFI binary automatically
- `loader.efi` reads `/boot/loader.conf` and loads the kernel + DTB (identical to ubldr on the kernel side)
- The boot sequence is: U-Boot → EFI → loader.efi → kernel
- U-Boot build instructions are documented in [docs/boot/uboot-for-cubieboard.md](../docs/boot/uboot-for-cubieboard.md)
