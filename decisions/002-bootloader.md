# ADR-002: Bootloader

## Status

Accepted

## Context

The Cubieboard (Allwinner A10) needs a bootloader to initialize hardware and load the FreeBSD kernel. The A10's Boot ROM (BROM) loads a Secondary Program Loader (SPL) from the SD card at 8KB offset, which must initialize DRAM before loading the main bootloader. The choice of bootloader determines the entire build and boot workflow, and is foundational to the project's goal of learning hardware bringup transferable to Linux.

## Options Considered

### Option A: Mainline U-Boot (Das U-Boot)

- **Pros:**
  - Community standard for Allwinner sunxi platforms since ~2013
  - Comprehensive A10/sun4i support: `Cubieboard_defconfig` exists upstream with working DRAM init, MMC, USB, SATA, Ethernet, UART, I2C, and GPIO drivers
  - EFI support via `CONFIG_EFI_LOADER` — enables modern EFI boot flow
  - FreeBSD integration: `sysutils/u-boot-cubieboard` port exists; both `loader.efi` and `ubldr` work with it
  - Massive community: linux-sunxi wiki, hundreds of board configs, active maintenance
  - Skills transfer directly to Linux board bringup — the same U-Boot is used for both Linux and FreeBSD on ARM
  - Well-documented build process: defconfig, Kconfig, cross-compilation with `arm-none-eabi-gcc`
  - Interactive shell for debugging boot problems

- **Cons:**
  - Large and complex codebase (~2M lines)
  - Configuration can be overwhelming for beginners (Kconfig with thousands of options)

### Option B: Barebox

- **Pros:**
  - Open-source bootloader with Linux-like internals (kbuild, device tree native, POSIX-like shell)
  - Cleaner codebase than U-Boot (derived from U-Boot but modernized)
  - Educational value: understanding barebox teaches Linux kernel internals

- **Cons:**
  - Allwinner sunxi support only added in barebox 2025.02.0 — for A64 (sun50i/aarch64), **not A10 (sun4i/armv7)**
  - No `Cubieboard_defconfig`, no A10 DRAM initialization code
  - **No FreeBSD support** — a 2016 FreeBSD-ARM mailing list thread found zero users who had booted FreeBSD via barebox
  - Would require writing SPL, DRAM init, and board support from scratch — months of effort for a single board
  - Tiny community compared to U-Boot for sunxi

### Option C: Allwinner Proprietary Boot Chain (boot0/boot1)

- **Pros:**
  - Provided by the SoC vendor in the Board Support Package (BSP)
  - Known to work with the vendor's Android/Linux SDK

- **Cons:**
  - **Closed-source**: boot0.bin and boot1.bin are proprietary binaries
  - Designed for Android on Allwinner's proprietary NAND partition scheme
  - **Completely incompatible with FreeBSD** — no loader.efi or ubldr integration possible
  - No learning value: cannot study, modify, or debug the code
  - The linux-sunxi community explicitly moved away from this to mainline U-Boot
  - Unmaintained: Allwinner has not updated the BSP for the A10 in years

## Decision

**Mainline U-Boot**

U-Boot is effectively the only viable option for FreeBSD on the Allwinner A10. It has mature A10 support with a working defconfig, FreeBSD integration (both loader.efi and ubldr), and a massive community. Barebox lacks A10 support entirely, and the proprietary boot chain is closed-source and incompatible with FreeBSD.

Beyond viability, U-Boot is the best choice for the project's learning goals. Building U-Boot from source teaches the defconfig/Kconfig build system, cross-compilation, and bootloader debugging — skills that apply directly to Linux board bringup, since the same U-Boot is used there.

## Consequences

- Build U-Boot from source using `Cubieboard_defconfig` (see [ADR-003](003-boot-method.md) for EFI configuration)
- Cross-compile with `arm-none-eabi-gcc`
- Install `u-boot-sunxi-with-spl.bin` at 8KB offset on SD card
- U-Boot build instructions are documented in [docs/boot/uboot-for-cubieboard.md](../docs/boot/uboot-for-cubieboard.md)
- The boot chain is: BROM → SPL → U-Boot → loader.efi → kernel
