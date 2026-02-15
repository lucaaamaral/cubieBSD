# ADR-005: Kernel Configuration

## Status

Accepted

## Context

FreeBSD's GENERIC ARM kernel configuration includes support for many SoCs beyond just the Allwinner A10. We need to decide whether to use GENERIC as-is or create a custom stripped-down configuration.

## Options Considered

### Option A: GENERIC (Unmodified)

- **Pros:**
  - Maintained by the FreeBSD project — receives updates automatically
  - Includes `SOC_ALLWINNER_A10` and all necessary drivers
  - Pre-built GENERICSD images use this config, so behavior matches exactly
  - No maintenance burden on our side
  - Easier to get community support (everyone uses GENERIC)
  - DTB modules for all Allwinner boards are built automatically

- **Cons:**
  - Includes drivers for many SoCs we don't need (Broadcom, Freescale, Marvell, NVIDIA, Rockchip, Xilinx)
  - Slightly larger kernel image
  - Slightly longer boot time (probing unused drivers)

### Option B: Custom CUBIEBOARD Config

- **Pros:**
  - Smaller kernel focused only on Allwinner A10 hardware
  - Faster boot (fewer drivers to probe)
  - Clearer understanding of exactly which drivers are in use

- **Cons:**
  - Must be maintained separately — FreeBSD source updates may add new required options
  - Risk of missing a driver dependency and having mysterious boot failures
  - Harder to get community support if using non-standard config
  - The old standalone `CUBIEBOARD` config was already merged into GENERIC for a reason

### Option C: GENERIC with Additions

- **Pros:**
  - Inherits all GENERIC functionality
  - Can add custom options (e.g., debug flags, extra modules)

- **Cons:**
  - Minor complexity of maintaining an include-based config
  - May not be needed for initial bringup

## Decision

**GENERIC (Unmodified)**

For initial bringup and for this learning project, GENERIC is the right choice. It is well-tested, matches the pre-built images, and eliminates a class of configuration errors. The marginal cost of extra drivers in the kernel (a few hundred KB, a few seconds of boot time) is not worth the maintenance burden of a custom config.

If, after successful bringup, we want to optimize, we can create a custom config later.

## Consequences

- Build with `KERNCONF=GENERIC` (or omit KERNCONF, as GENERIC is the default)
- The kernel will include drivers for Broadcom, Freescale, and other SoCs we don't use
- All Allwinner DTB modules will be built, including `sun4i-a10-cubieboard.dtb`
- No custom kernel config file to maintain
