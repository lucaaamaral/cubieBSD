# ADR-008: Persistence Strategy

## Status

Accepted

## Context

The Cubieboard 1 has three storage interfaces:

1. **microSD card (MMC0)** — bootable, fully supported in FreeBSD via `aw_mmc`
2. **4 GB onboard NAND flash** — not accessible from FreeBSD (see ADR-007)
3. **SATA 2.0 port (3 Gbps)** — fully supported in FreeBSD via the `ahci` driver

The A10 BROM probes for bootable media in a hardcoded order:

1. SD card (MMC0 sector 16) — check for eGON header
2. NAND flash (page 0) — check for eGON header
3. FEL mode — USB recovery fallback

If no SD card is inserted and the NAND does not contain a valid boot image, the board enters FEL mode. FreeBSD cannot write to NAND, so under normal circumstances the board **requires an SD card to boot FreeBSD**.

However, it is theoretically possible to flash U-Boot to NAND using Linux tools and have it load FreeBSD from a SATA device, eliminating the SD card requirement. This ADR evaluates that option alongside simpler configurations.

### Related Decisions

- ADR-006: Root filesystem device — chose SD card (`/dev/mmcsd0s2a`)
- ADR-007: NAND strategy — deferred (no FreeBSD NAND driver, framework removed in 13.0)

## Options Considered

### Option A: SD Card Only

Everything on a single SD card: U-Boot SPL, U-Boot proper, loader.efi, kernel, root filesystem, and user data.

- **Pros:**
  - Simplest possible setup — one storage device
  - Well-tested path (FreeBSD GENERICSD images work this way)
  - Easy to reflash — just re-image the SD card
  - No additional hardware required
  - Ideal for learning and development

- **Cons:**
  - SD cards have limited write endurance (typically 10,000-100,000 P/E cycles)
  - Performance limited by SD card speed (UHS-I at best on the Cubieboard)
  - If the SD card fails, the system is completely down
  - No separation between boot media and data

### Option B: SD Boot + SATA Root and Data

SD card holds only the boot chain (U-Boot SPL, U-Boot proper, FAT partition with loader.efi). Root filesystem and all data live on a SATA drive (HDD or SSD).

- **Pros:**
  - Best performance — SATA 2.0 (300 MB/s theoretical, ~150 MB/s practical with a SSD)
  - Best endurance — SSDs have built-in wear leveling; HDDs have no flash wear concern
  - SD card is rarely written (only U-Boot updates), so wear is negligible
  - Large storage capacity (up to 2 TB)
  - Clean separation: boot media (SD) vs. operating system + data (SATA)

- **Cons:**
  - Requires a SATA drive and power — increases cost and physical footprint
  - Still requires an SD card for the initial boot chain
  - Two storage devices to manage
  - SATA drive power draw (0.5-1.0A for 2.5" drives) requires DC barrel jack power, not USB OTG

### Option C: SD Boot/Root + SATA Data

Boot and root filesystem on SD card. SATA drive mounted for data-heavy paths (`/home`, `/var`, `/tmp`, application data).

- **Pros:**
  - Root filesystem remains portable on the SD card
  - Write-heavy paths offloaded to SATA, reducing SD card wear
  - Moderate complexity — system boots without SATA if needed (degraded mode)

- **Cons:**
  - More complex `/etc/fstab` configuration
  - If SATA drive is missing, mounted paths are unavailable (services may fail)
  - SD card still handles root filesystem writes (package installs, config changes)
  - Partial solution to the wear problem

### Option D: NAND U-Boot + SATA Root (No SD Card)

Flash U-Boot SPL and U-Boot proper to the onboard NAND using Linux tools (`sunxi-fel` + a temporary Linux session). U-Boot on NAND loads `loader.efi` from a SATA device. **Eliminates the SD card entirely.**

Boot chain: BROM → NAND (SPL) → NAND (U-Boot) → SATA (loader.efi → kernel → root)

- **Pros:**
  - No SD card required — fully self-contained with SATA drive
  - Most "appliance-like" configuration — no removable boot media
  - SATA provides best performance and endurance

- **Cons:**
  - **Experimental:** Mainline U-Boot NAND SPL support for sunxi is not well-tested on A10
  - **Destroys factory NAND content** — the Allwinner proprietary format is incompatible with mainline U-Boot's NAND layout
  - **Requires Linux tooling to set up** — FreeBSD cannot write to NAND; initial flashing must be done from a Linux host via FEL or a temporary Linux booted from SD
  - **A10 BROM NAND limitations** — the BROM's NAND driver has no bad block support and may not work reliably with all NAND chip revisions found on Cubieboards
  - **Recovery requires FEL** — if the NAND boot image gets corrupted, the only recovery path is USB FEL mode
  - **No confirmed working implementation** — community forums (Armbian, linux-sunxi) show this approach was discussed for the Cubietruck (A20) but not confirmed working with mainline U-Boot on A10
  - Legacy tools exist (cubieboard/u-boot-nand, phelum/CT_NandBoot) but target the old kernel 3.4 era and Allwinner's proprietary boot chain

### Option E: NAND U-Boot + SD Root

Flash U-Boot to NAND (same process as Option D), but root filesystem remains on SD card.

- **Pros:**
  - Separates bootloader from OS media — allows swapping SD cards without reflashing U-Boot
  - Useful if maintaining multiple SD card images for testing

- **Cons:**
  - Same NAND risks and limitations as Option D
  - Still requires an SD card for the root filesystem
  - Marginal benefit over Option A for most use cases

## Decision

**Option A (SD Card Only)** as the default configuration for the cubieBSD project.

For production or long-running deployments, **Option B (SD Boot + SATA Root/Data)** is the recommended upgrade path.

### Rationale

Option A is the pragmatic choice for a learning project:

- It matches the FreeBSD GENERICSD image layout
- It requires no additional hardware
- It is well-tested and understood
- SD card wear is manageable with proper mitigation (see below)

Option B is recommended when the board is used as a persistent server or NAS, where write endurance and storage capacity matter.

Option D (NAND U-Boot → SATA) is an appealing idea — it would create a fully SD-card-free system. However, the experimental state of mainline NAND SPL on A10, the requirement for Linux tooling, and the lack of confirmed working implementations make it unsuitable for this project. It is documented here for anyone who wants to explore it in the future.

### SD Card Wear Mitigation

For Option A and Option C, apply these measures to extend SD card life:

- Mount with `noatime` in `/etc/fstab`
- Use `tmpfs` for `/tmp`
- Configure log rotation and reduce syslog verbosity
- Use high-endurance SD cards (industrial-grade or A2-rated)
- Consider read-only root with a tmpfs overlay for truly write-sensitive deployments

## Consequences

- The system boots and runs entirely from the SD card (consistent with ADR-006)
- SATA support is available and documented as an upgrade path — users can configure `/etc/fstab` to mount a SATA drive for data at any time
- The NAND flash remains untouched (consistent with ADR-007)
- If no SD card is inserted, the board enters FEL mode — this is expected behavior, not a failure
- The NAND U-Boot approach (Option D) is documented for future exploration but is not part of the project scope
- For headless or long-running deployments, users should follow the Option B guide: SD card for boot, SATA drive for root and data
