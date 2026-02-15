# cubieBSD Roadmap

This roadmap describes the phase-by-phase plan for bringing FreeBSD 14.2-RELEASE to the Cubieboard 1 (Allwinner A10).

Each phase builds on the previous one. Phases 1-4 are preparation and understanding; Phases 5-7 are building and testing; Phase 8 is research for future work.

## Phase Overview

| Phase | Topic | Goal | Depends On |
| --- | --- | --- | --- |
| [1](phase1-boot-chain.md) | Boot Chain | Understand the full boot sequence from BROM to kernel | — |
| [2](phase2-cross-compilation.md) | Cross-Compilation | Set up build environment and compile FreeBSD for armv7 | Phase 1 |
| [3](phase3-device-tree.md) | Device Tree | Understand and compile the Cubieboard device tree | Phase 1 |
| [4](phase4-kernel.md) | Kernel | Review kernel configuration and driver support | Phase 1 |
| [5](phase5-rootfs.md) | Root Filesystem | Create and configure the FreeBSD root filesystem | Phase 2 |
| [6](phase6-sd-card-image.md) | SD Card Image | Assemble a complete bootable SD card image | Phases 2-5 |
| [7](phase7-device-bringup.md) | Device Bringup | Boot the Cubieboard and validate hardware | Phase 6 |
| [8](phase8-nand.md) | NAND (Research) | Document the NAND gap and what porting would require | Phase 7 |

## Quick-Start Path

For those who want to test quickly before doing a full custom build:

1. Download `FreeBSD-14.2-RELEASE-arm-armv7-GENERICSD.img.xz` from FreeBSD mirrors
2. Write to SD card: `xz -d < FreeBSD-14.2-RELEASE-arm-armv7-GENERICSD.img.xz | dd of=/dev/daX bs=1m`
3. Write Cubieboard U-Boot: `dd if=u-boot-sunxi-with-spl.bin of=/dev/daX bs=1k seek=8 conv=notrunc`
4. Insert SD card, connect serial console, power on

This bypasses Phases 2-6 and goes directly to Phase 7 (bringup).

## Key Decisions

Architectural decisions that affect the roadmap:

- [ADR-001](../decisions/001-freebsd-version.md): FreeBSD 14.2-RELEASE
- [ADR-002](../decisions/002-bootloader.md): U-Boot (mainline)
- [ADR-003](../decisions/003-boot-method.md): loader.efi (EFI boot path)
- [ADR-004](../decisions/004-build-environment.md): FreeBSD VM (any host OS)
- [ADR-005](../decisions/005-kernel-config.md): GENERIC kernel config
- [ADR-006](../decisions/006-rootfs-device.md): SD card root filesystem
- [ADR-007](../decisions/007-nand-strategy.md): NAND deferred

## Implementation Log

After completing each phase, record results in the [implementation log](../log/README.md).
