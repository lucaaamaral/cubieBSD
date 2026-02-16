# cubieBSD

Bringing FreeBSD 14.2-RELEASE to the Cubieboard 1 (Allwinner A10).

This is a learning project with thorough documentation at every stage. It can also serve as a reference for others bringing FreeBSD to Allwinner A10-based boards or similar ARM platforms.

## Hardware Summary

| Spec | Detail |
|---|---|
| **Board** | Cubieboard 1 |
| **SoC** | Allwinner A10 (sun4i) |
| **CPU** | ARM Cortex-A8 @ 1 GHz (ARMv7) |
| **GPU** | Mali 400 (single core) |
| **RAM** | 1 GB DDR3 @ 480 MHz |
| **Storage** | 4 GB NAND Flash + microSD slot |
| **SATA** | 1x SATA 2.0 port |
| **Ethernet** | 10/100 Mbps |
| **USB** | 2x USB 2.0 Host + 1x USB OTG |
| **Serial** | UART0 (4-pin header, 115200 8N1) |
| **GPIO** | 96 extended pins (GPIO/I2C/SPI/LVDS) |
| **Power** | 5V @ 2.5A (barrel jack or micro-USB) |
| **Dimensions** | 100 mm x 60 mm |

## Target

- **FreeBSD 14.2-RELEASE** (armv7, Tier 2 architecture)
- Boot from microSD card
- NAND support is deferred (no FreeBSD driver exists)

## Documentation

### Reference Documentation

- [Master URL Index](docs/reference/sources-and-links.md) — All external resources in one place
- [Datasheet & User Manual Links](docs/reference/datasheets/README.md)
- [Official Cubieboard Docs](docs/reference/cubieboard-official/)
- [linux-sunxi Wiki (converted)](docs/reference/linux-sunxi-wiki/)
- [FreeBSD Wiki (converted)](docs/reference/freebsd-wiki/)
- [FreeBSD Source References](docs/reference/freebsd-source/)
- [U-Boot Documentation](docs/reference/uboot/)

### Hardware

- [Cubieboard 1 Overview](docs/hardware/cubieboard1-overview.md)
- [Allwinner A10 SoC Summary](docs/hardware/allwinner-a10-summary.md)
- [A10 Memory Map](docs/hardware/a10-memory-map.md)
- [UART / Serial Console](docs/hardware/uart-serial-console.md)
- [GPIO Pinout](docs/hardware/gpio-pinout.md)
- [NAND Flash Specs](docs/hardware/nand-flash-specs.md)

### Boot Chain

- [Boot Chain Overview](docs/boot/boot-chain-overview.md) — BROM -> SPL -> U-Boot -> loader.efi -> Kernel
- [BROM Details](docs/boot/brom-details.md)
- [SD Card Layout](docs/boot/sd-card-layout.md)
- [U-Boot for Cubieboard](docs/boot/uboot-for-cubieboard.md)
- [loader.efi / FreeBSD EFI Loader](docs/boot/loader-efi.md)
- [eGON Header Format](docs/boot/egon-header-format.md)
- [FEL Mode Recovery](docs/boot/fel-mode-recovery.md)

### Kernel

- [FreeBSD ARM Overview](docs/kernel/freebsd-arm-overview.md)
- [Kernel Configuration](docs/kernel/kernel-config.md)
- [Device Tree](docs/kernel/device-tree.md)
- [Driver Support Matrix](docs/kernel/driver-support-matrix.md)

### Build

- [Build Environment Setup](docs/build/build-environment-setup.md)
- [Cross-Compilation](docs/build/cross-compilation.md)
- [Root Filesystem Creation](docs/build/rootfs-creation.md)
- [SD Card Image Assembly](docs/build/sd-card-image.md)

### Bringup

- [Serial Console Setup](docs/bringup/serial-console-setup.md)
- [First Boot Checklist](docs/bringup/first-boot-checklist.md)
- [Known Issues](docs/bringup/known-issues.md)
- Troubleshooting procedures:
  - [No Serial Output](docs/bringup/troubleshooting/no-serial-output.md)
  - [U-Boot Hangs](docs/bringup/troubleshooting/uboot-hangs.md)
  - [Kernel Panic](docs/bringup/troubleshooting/kernel-panic.md)
  - [mountroot Prompt](docs/bringup/troubleshooting/mountroot-prompt.md)
  - [No Network](docs/bringup/troubleshooting/no-network.md)
  - [FEL Recovery](docs/bringup/troubleshooting/fel-recovery.md)

### NAND (Future Work)

- [NAND Overview](docs/nand/nand-overview.md)
- [Linux NAND Status](docs/nand/linux-nand-status.md)
- [FreeBSD NAND Gap Analysis](docs/nand/freebsd-nand-gap.md)
- [sunxi-tools for NAND](docs/nand/sunxi-tools-nand.md)

## Roadmap

See [roadmap/README.md](roadmap/README.md) for the full phase-by-phase plan.

| Phase | Topic | Status |
|---|---|---|
| 1 | [Boot Chain](roadmap/phase1-boot-chain.md) | Done |
| 2 | [Cross-Compilation](roadmap/phase2-cross-compilation.md) | Done |
| 3 | [Device Tree](roadmap/phase3-device-tree.md) | Done |
| 4 | [Kernel](roadmap/phase4-kernel.md) | Done |
| 5 | [Root Filesystem](roadmap/phase5-rootfs.md) | Done |
| 6 | [SD Card Image](roadmap/phase6-sd-card-image.md) | Done |
| 7 | [Device Bringup](roadmap/phase7-device-bringup.md) | In progress |
| 8 | [NAND (Research)](roadmap/phase8-nand.md) | Planned |

### Known Issues

- **HDMI output (work in progress)**: U-Boot initializes HDMI at 1024x768 and
  the FreeBSD loader displays on screen via EFI GOP, but the kernel's
  `vt_simplefb` driver crashes during early boot when mapping the framebuffer.
  The `pmap_mapdev_attr()` call fails for DRAM-backed framebuffers before the VM
  system is fully initialized. A workaround using `pmap_preboot_reserve_pages()`
  is being tested. Serial console works reliably throughout.

## Decisions

Key architectural decisions are documented in [decisions/](decisions/README.md):

- [ADR-001: FreeBSD Version](decisions/001-freebsd-version.md) — Why 14.2-RELEASE
- [ADR-002: Bootloader](decisions/002-bootloader.md) — U-Boot (mainline)
- [ADR-003: Boot Method](decisions/003-boot-method.md) — loader.efi (EFI boot path)
- [ADR-004: Build Environment](decisions/004-build-environment.md) — FreeBSD VM (any host OS)
- [ADR-005: Kernel Configuration](decisions/005-kernel-config.md) — GENERIC vs custom
- [ADR-006: Root Filesystem Device](decisions/006-rootfs-device.md) — SD card vs USB
- [ADR-007: NAND Strategy](decisions/007-nand-strategy.md) — Deferred

## Implementation Log

See [log/README.md](log/README.md) for the implementation journal. Results from each completed phase are recorded there.

## License

[BSD 2-Clause](LICENSE)
