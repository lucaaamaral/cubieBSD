# ADR-007: NAND Strategy

## Status

Accepted

## Context

The Cubieboard 1 has 4 GB of on-board NAND flash. The NAND hardware works and has been used successfully by multiple operating systems:

- **Factory Android** (4.0/4.2) booted and ran entirely from NAND using Allwinner's proprietary NAND driver and partition format
- **Cubian** (a Debian derivative for Cubieboard) supported NAND installation via the `cubian-nandinstall` tool, using the legacy sunxi NAND driver
- **Linux mainline** includes the `sun4i-a10-nand` MTD driver for the A10 NAND controller (though it uses a different, incompatible format from Allwinner's proprietary one)

The limitation is FreeBSD-specific: there is no FreeBSD driver for the Allwinner A10 NAND controller. Furthermore, FreeBSD's generic NAND framework (`sys/dev/nand/` and `nandfs`) was removed in FreeBSD 13.0 (commit rS349352, July 2019) as it was described as "broken for years" with "a vanishingly small user base." Since cubieBSD targets FreeBSD 14.2, there is no NAND subsystem to build on.

## Options Considered

### Option A: Defer NAND (SD Card Only)

- **Pros:**
  - No driver development required — can focus on getting FreeBSD running
  - SD cards are cheap, easy to replace, and well-supported
  - FreeBSD community has no NAND support for any Allwinner SoC
  - Practical for both learning and production use

- **Cons:**
  - 4GB of on-board storage goes unused
  - SD cards have limited write endurance
  - SD card slot is more vulnerable to physical damage than soldered NAND

### Option B: Port Linux MTD NAND Driver to FreeBSD

- **Pros:**
  - Would enable on-board storage
  - Linux has a working mainline NAND driver for A10 (`sun4i-a10-nand`)
  - Would benefit the broader FreeBSD ARM community

- **Cons:**
  - Estimated effort: multiple months of kernel development
  - FreeBSD's NAND framework (`sys/dev/nand/` and `nandfs`) was **removed in FreeBSD 13.0** — a port would need to write a NAND subsystem from scratch, not just a controller driver
  - Would need: NAND subsystem/framework, controller driver, ECC engine, bad block management, wear leveling (or use UFS on raw NAND)
  - Linux mainline NAND format is INCOMPATIBLE with Allwinner's proprietary format — writing with mainline makes existing NAND data unreadable
  - A10 BROM has limitations with modern large-page NAND devices
  - Far beyond the scope of a learning project

### Option C: Raw Block Device Approach

- **Pros:**
  - Simpler than a full MTD port
  - Could provide basic read/write access

- **Cons:**
  - No bad block management — risks data loss
  - No wear leveling — NAND cells will wear unevenly
  - Not production-worthy
  - Still significant development effort

## Decision

**Defer NAND (SD Card Only)**

NAND support from FreeBSD is not feasible for this project. The NAND hardware itself works fine — Android, Cubian, and mainline Linux all used it successfully. However, FreeBSD has no Allwinner NAND driver, and the generic NAND framework was removed in 13.0, so a port would require building both a subsystem and a controller driver from scratch. The 4 GB NAND will remain unused by FreeBSD (retaining its factory Android/Linux installation).

This is documented as Phase 8 (research-only) in the roadmap.

## Consequences

- The system boots and runs entirely from the SD card
- NAND flash retains its factory content (can be useful as reference)
- To access NAND contents if needed, boot a temporary Linux system via FEL or SD card and use the `sun4i-a10-nand` MTD driver from there
- Phase 8 of the roadmap documents the NAND gap for future contributors
- If FreeBSD develops NAND support for Allwinner in the future, this decision can be revisited
- For production use cases requiring better storage reliability, consider SATA instead of NAND
