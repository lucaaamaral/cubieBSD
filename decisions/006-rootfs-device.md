# ADR-006: Root Filesystem Device

## Status

Accepted

## Context

Early FreeBSD Cubieboard documentation (pre-2015) stated that the SD card controller was NOT supported, requiring a USB stick for the root filesystem. We need to confirm current status and choose the root device.

## Options Considered

### Option A: SD Card (mmcsd0)

- **Pros:**
  - Simplest setup — single storage device for boot and root
  - The `aw_mmc` driver is now listed as "fully supported" on the FreeBSD Allwinner wiki
  - Bug #196081 (SD card support) was filed in 2014 and FIXED in 2015 (revision 283253)
  - Blog posts from 2019+ confirm successful SD card boot on Cubieboard with modern FreeBSD
  - Pre-built GENERICSD images assume SD card root
  - Root device: `/dev/mmcsd0s2a`

- **Cons:**
  - Historical documentation may cause confusion
  - SD cards have limited write endurance (mitigated by using quality cards)
  - If the SD card driver has a regression, boot will fail

### Option B: USB Mass Storage (da0)

- **Pros:**
  - Was the recommended approach before the SD driver was fixed
  - USB storage is well-tested and reliable
  - Some USB sticks have better write endurance than SD cards

- **Cons:**
  - Requires a second storage device (USB stick)
  - Occupies one of only two USB-A ports
  - More complex setup (boot from SD, root from USB)
  - Historical workaround that's no longer necessary

### Option C: NFS Root

- **Pros:**
  - Unlimited storage, easy to modify from the host
  - Good for development iteration

- **Cons:**
  - Requires network infrastructure
  - Depends on Ethernet driver working at boot
  - Not practical for standalone operation
  - Adds complexity

### Option D: SATA Drive

- **Pros:**
  - Fast, reliable storage with good endurance
  - Cubieboard has a SATA port

- **Cons:**
  - Requires external SATA drive and power
  - Increases hardware complexity and power requirements
  - Still need SD card for U-Boot and initial boot

## Decision

**SD Card (mmcsd0)**

The SD card driver has been working since 2015 and is confirmed functional on modern FreeBSD. Using a single SD card for both boot and root is the simplest and most practical approach. If SD card issues are encountered during bringup, we can fall back to USB as a troubleshooting step.

## Consequences

- Root device configured as `/dev/mmcsd0s2a` in `/etc/fstab` and `/boot/loader.conf`
- Single SD card contains: MBR, U-Boot, FAT boot partition, and UFS root partition
- If SD card driver fails at boot, the `mountroot>` prompt will appear — try `ufs:/dev/da0s2a` with a USB stick as fallback
- Document the USB fallback method in troubleshooting guides
