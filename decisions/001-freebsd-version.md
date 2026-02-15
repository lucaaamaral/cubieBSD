# ADR-001: FreeBSD Version

## Status

Accepted

## Context

We need to choose which FreeBSD version to target for the Cubieboard 1 bringup. The choice affects kernel driver availability, build toolchain, pre-built image availability, and long-term support.

## Options Considered

### Option A: FreeBSD 14.2-RELEASE

- **Pros:**
  - Stable release with well-tested armv7 support
  - Pre-built GENERICSD image available for quick-start testing (`FreeBSD-14.2-RELEASE-arm-armv7-GENERICSD.img.xz`)
  - Long-term support from the FreeBSD project
  - `sysutils/u-boot-cubieboard` port available and tested
  - Known driver status: `aw_mmc`, `emac`, `ahci`, `ehci/ohci` all confirmed working
  - Community guides and blog posts reference 14.x

- **Cons:**
  - May not have the very latest driver fixes
  - A10 is in "maintenance only" mode since 2018 — unlikely to receive new features

### Option B: FreeBSD 15-CURRENT

- **Pros:**
  - Latest drivers, fixes, and improvements
  - Access to any recent ARM improvements

- **Cons:**
  - Development branch — unstable, may break
  - No pre-built ARM images available
  - Port compatibility not guaranteed
  - Harder to reproduce issues or get community help

### Option C: FreeBSD 13.x

- **Pros:**
  - Proven on Cubieboard in older blog posts

- **Cons:**
  - Older, approaching end of life
  - Missing improvements from 14.x
  - No reason to prefer over 14.2

## Decision

**FreeBSD 14.2-RELEASE**

This is a learning project where stability and reproducibility matter more than having the absolute latest code. The pre-built GENERICSD image provides a fast path to initial testing, and the stable release ensures consistent behavior.

## Consequences

- Build from `releng/14.2` branch of freebsd-src
- Use pre-built `FreeBSD-14.2-RELEASE-arm-armv7-GENERICSD.img.xz` for quick-start testing
- U-Boot port version 2025.10 is compatible
- If critical bugs are found in 14.2 that are fixed in 15-CURRENT, we can selectively backport or upgrade later
