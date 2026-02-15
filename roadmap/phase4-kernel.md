# Phase 4: Kernel Configuration

## Goal

Review the FreeBSD GENERIC kernel configuration, understand which drivers are relevant to the Cubieboard, and verify driver support for A10 peripherals.

## Prerequisites

- Phase 1 completed (understand boot chain)
- Phase 3 completed (understand device tree and driver matching)
- FreeBSD source tree available (Phase 2)

## Steps

### 4.1 Review GENERIC Configuration

Study the annotated kernel config:
- [Annotated GENERIC Config](../docs/reference/freebsd-source/GENERIC-arm-conf.md)
- [Kernel Configuration](../docs/kernel/kernel-config.md)

Key options for Cubieboard:

```
cpu         CPU_CORTEXA          # ARM Cortex-A8
options     SOC_ALLWINNER_A10    # Allwinner A10 support
options     FDT                  # Flattened Device Tree
options     PLATFORM             # Platform bus
options     SMP                  # Symmetric Multi-Processing (for multi-core SoCs)
```

### 4.2 Review Driver Support Matrix

Study the [Driver Support Matrix](../docs/kernel/driver-support-matrix.md) and cross-reference with the device tree:

For each enabled DTS node, verify:
1. The `compatible` string has a matching FreeBSD driver
2. The driver is included in GENERIC
3. The driver is known to work on A10

### 4.3 Identify Critical Drivers

These drivers MUST work for a functional system:

| Driver | Purpose | Criticality |
| --- | --- | --- |
| `uart` | Serial console | Essential — only way to see output |
| `aw_mmc` / `mmcsd` | SD card boot and root | Essential — boot and root device |
| `emac` | Ethernet | Important — network access |
| `ehci` / `ohci` | USB host | Important — peripheral access |
| `axp209` | PMIC | Important — power management |
| `aw_wdog` | Watchdog | Nice to have — system recovery |

### 4.4 Review Source Files for A10

In the FreeBSD source tree:

```
sys/arm/allwinner/           # Allwinner common drivers
sys/arm/allwinner/a10/       # A10-specific files
sys/arm/allwinner/aw_mmc.c   # SD/MMC driver
sys/arm/allwinner/aw_usbphy.c # USB PHY
sys/arm/allwinner/aw_wdog.c  # Watchdog
sys/arm/allwinner/aw_rtc.c   # RTC
sys/arm/allwinner/aw_thermal.c # Thermal sensor
sys/arm/allwinner/aw_gpio.c  # GPIO controller
```

### 4.5 Consider Custom Configuration (Optional)

If GENERIC is too large, create a custom config:

```sh
cd /usr/src/sys/arm/conf
cp GENERIC CUBIEBOARD_CUSTOM
```

Edit to strip unnecessary SoCs:

```
include GENERIC
ident CUBIEBOARD_CUSTOM

# Remove non-Allwinner SoCs
nooptions  SOC_BCM2836
nooptions  SOC_BRCM_BCM2837
nooptions  SOC_MV_ARMADA38X
nooptions  SOC_MV_ARMADAXP
nooptions  SOC_TI_AM335X
nooptions  SOC_OMAP4

# Remove non-Allwinner file sets
nofiles    "../broadcom/bcm2835/files.bcm2836"
nofiles    "../broadcom/bcm2835/files.bcm283x"
nofiles    "../freescale/imx/files.imx6"
nofiles    "../mv/files.arm7"
nofiles    "../nvidia/tegra124/files.tegra124"
nofiles    "../rockchip/files.rk32xx"
nofiles    "../xilinx/files.zynq7"
```

**Note**: This is optional. See [ADR-005](../decisions/005-kernel-config.md) — GENERIC is recommended for initial bringup.

## Options & Decisions

- Kernel config: GENERIC — see [ADR-005](../decisions/005-kernel-config.md)

## Expected Outcomes

- Understanding of which kernel options and drivers are relevant to the Cubieboard
- Confidence that GENERIC includes everything needed for A10
- Knowledge of where to find driver source code for debugging

## Known Risks

- Some drivers may have regressions in 14.2 that are fixed in newer versions
- A10 is in maintenance mode — driver issues may take longer to get upstream fixes

## Verification

- Can you list all Allwinner-specific drivers included in GENERIC?
- Can you identify which driver handles each DTS node?
- Can you trace from a DTS compatible string to the C source file?

## Log Template

Copy to `log/phase4-results.md` when implementing:

```markdown
# Phase 4 Results: Kernel Configuration

## Date

## What Was Done

## What Worked

## What Didn't Work

## Deviations from Roadmap

## Lessons Learned

## Artifacts Produced

## Time Spent
```
