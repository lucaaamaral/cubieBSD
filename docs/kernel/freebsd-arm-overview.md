# FreeBSD ARM Architecture Overview

## Platform Tier Status

FreeBSD classifies its supported architectures into tiers that define the level of support and stability guarantees:

- **arm64 (aarch64) is Tier 1**: This is the primary ARM platform. It receives full release engineering support, security advisories, and pre-built packages. It is expected to work reliably and is tested by the release engineering team before every release.
- **armv7 is Tier 2**: The armv7 architecture is functional and supported, but it is not a primary platform. Pre-built releases and packages are provided, but the level of testing and maintenance is lower than Tier 1. Some features or configurations may lag behind.
- **ARMv5 support has been dropped**: Older ARMv5 (armv5te) targets are no longer supported in modern FreeBSD releases.

## Allwinner A10 (sun4i) Support Status

The Allwinner A10 SoC, which powers the Cubieboard, is supported under the `sun4i` platform designation. However, it is important to understand the current maintenance posture:

- The A10 platform has been in **"maintenance only" mode since June 2018**. This means the existing drivers and support code will continue to be maintained and kept functional, but no new features are being actively developed for this SoC.
- The FreeBSD ARM wiki states: **"from time to time certain older devices will be dropped unless new developers volunteer to maintain them"**. This is a standing policy that applies to the Cubieboard and other A10-based boards.
- The A10 uses a Cortex-A8 single-core processor, which is an older design compared to the multi-core Cortex-A7/A53 SoCs that receive more active development attention.

## Implications for cubieBSD

The maintenance-only status of the A10 platform has several practical consequences for this project:

1. **Existing drivers work**: The core drivers for SATA, Ethernet, USB, MMC, GPIO, UART, and other A10 peripherals are functional and will continue to be maintained as part of the GENERIC kernel. There is no immediate risk of these drivers being removed.
2. **New features are unlikely**: Do not expect new driver development (e.g., GPU acceleration, video decoding, NAND flash) from upstream FreeBSD for the A10 platform.
3. **Kernel configuration is stable**: The A10 support is compiled into the GENERIC armv7 kernel, so there is no need to maintain a separate kernel configuration. The `SOC_ALLWINNER_A10` option in GENERIC ensures the necessary drivers are included.
4. **Device Tree files are maintained**: The `sun4i-a10-cubieboard.dts` file remains in the FreeBSD source tree and is compiled as part of the standard build.
5. **Long-term risk**: If no developers volunteer to maintain A10 support, it could eventually be dropped from future FreeBSD releases. For cubieBSD, pinning to a specific FreeBSD release (e.g., 14.2-RELEASE) mitigates this risk.

## Pre-built Images

FreeBSD provides pre-built SD card images for armv7 that work on the Cubieboard:

```
FreeBSD-14.2-RELEASE-arm-armv7-GENERICSD.img.xz
```

This image includes the GENERIC kernel, a base system, and a generic bootloader configuration. It can be written directly to an SD card and will boot on any supported armv7 board, provided the correct U-Boot bootloader is installed at the appropriate offset.

Download location: `https://download.freebsd.org/releases/arm/armv7/ISO-IMAGES/14.2/`

## Cross-Compilation Constraints

A critical constraint for the cubieBSD project:

- **Cross-compilation must be done from a FreeBSD host**. The FreeBSD build system (`make buildworld`, `make buildkernel`) is designed to run on FreeBSD. It cannot be run directly on macOS, Linux, or Windows.
- For development on a Mac, the recommended approach is to run a FreeBSD VM (using UTM on Apple Silicon or VirtualBox/VMware on Intel). The FreeBSD VM can cross-compile armv7 binaries regardless of whether the VM itself is running on amd64 or aarch64.
- See `docs/build/build-environment-setup.md` for detailed instructions on setting up the cross-compilation environment.

## References

- FreeBSD ARM Wiki: https://wiki.freebsd.org/arm
- FreeBSD Supported Platforms: https://www.freebsd.org/platforms/
- FreeBSD 14.2-RELEASE Hardware Notes (ARM): https://www.freebsd.org/releases/14.2R/hardware/
- ADR-001: Target hardware selection
- ADR-004: Build environment decision
