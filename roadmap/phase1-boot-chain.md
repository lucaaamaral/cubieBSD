# Phase 1: Boot Chain

## Goal

Understand the complete boot chain from power-on to FreeBSD kernel entry on the Cubieboard 1.

## Prerequisites

- None (this is the first phase)
- Read the [boot chain overview](../docs/boot/boot-chain-overview.md) documentation

## Steps

### 1.1 Study the BROM Stage

Read and understand:
- [BROM Details](../docs/boot/brom-details.md)
- How the A10 BROM at `0xFFFF0000` detects boot media
- The eGON header format and validation ([eGON Header](../docs/boot/egon-header-format.md))
- FEL mode as a fallback ([FEL Mode](../docs/boot/fel-mode-recovery.md))

Key questions to answer:
- What happens at the ARM reset vector?
- How does the BROM decide where to boot from?
- What does a valid eGON header look like?

### 1.2 Study the SPL Stage

Understand:
- SPL is loaded from 8KB offset on SD card to SRAM A1
- Its primary job: initialize DRAM (board-specific timing parameters)
- After DRAM is up, it loads U-Boot to DRAM
- SPL is part of the combined `u-boot-sunxi-with-spl.bin`

### 1.3 Study U-Boot

Read and understand:
- [U-Boot for Cubieboard](../docs/boot/uboot-for-cubieboard.md)
- How U-Boot is built from source with `CONFIG_EFI_LOADER=y`
- How U-Boot's EFI subsystem discovers `EFI/BOOT/BOOTARM.EFI`
- U-Boot environment variables and their role

### 1.4 Study loader.efi

Read and understand:
- [loader.efi / FreeBSD EFI Loader](../docs/boot/loader-efi.md)
- How loader.efi uses EFI services (provided by U-Boot)
- What `/boot/loader.conf` controls
- How kernel and DTB are loaded

### 1.5 Study the SD Card Layout

Read and understand:
- [SD Card Layout](../docs/boot/sd-card-layout.md)
- Exact byte offsets for each boot stage
- Partition structure (FAT + FreeBSD/UFS)

## Options & Decisions

- Boot method: loader.efi via U-Boot EFI — see [ADR-003](../decisions/003-boot-method.md)

## Expected Outcomes

After completing this phase, you should be able to:
- Draw the complete boot chain from memory
- Explain what each stage does and what triggers the next
- Identify the exact SD card offsets where each component lives
- Understand what would happen if any stage fails

## Known Risks

- Some documentation may be outdated (the A10 is from 2012)
- EFI boot on 32-bit armv7 is less tested than on aarch64; verify U-Boot EFI support works on the Cubieboard

## Verification

- Can you explain the boot chain to someone unfamiliar with it?
- Can you identify where U-Boot looks for the eGON header?
- Can you describe what happens if no valid boot media is found?

## Log Template

Copy to `log/phase1-results.md` when implementing:

```markdown
# Phase 1 Results: Boot Chain

## Date

## What Was Done

## What Worked

## What Didn't Work

## Deviations from Roadmap

## Lessons Learned

## Artifacts Produced

## Time Spent
```
