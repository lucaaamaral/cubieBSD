# Phase 3: Device Tree

## Goal

Understand the Cubieboard device tree, how it describes hardware to the kernel, and how to compile and customize it.

## Prerequisites

- Phase 1 completed (understand the boot chain — DTB is loaded by loader.efi)
- FreeBSD source tree available (Phase 2)

## Steps

### 3.1 Read the Device Tree Documentation

- [Device Tree](../docs/kernel/device-tree.md) — cubieBSD project documentation
- [Annotated Board DTS](../docs/reference/freebsd-source/sun4i-a10-cubieboard-dts.md) — line-by-line explanation of the Cubieboard overlay
- [Annotated SoC DTSI](../docs/reference/freebsd-source/sun4i-a10-dtsi.md) — base A10 SoC device tree with FreeBSD support status per peripheral

### 3.2 Study the DTS File Hierarchy

The Cubieboard device tree is built from multiple files:

```
sun4i-a10-cubieboard.dts          ← Board-specific (LEDs, connectors, enabled peripherals)
├── sun4i-a10.dtsi                ← SoC definition (all A10 peripherals, addresses, IRQs)
├── sunxi-common-regulators.dtsi  ← Common voltage regulators
└── axp209.dtsi                   ← AXP209 PMIC regulator definitions
```

In the FreeBSD source tree:
```
sys/contrib/device-tree/src/arm/allwinner/sun4i-a10-cubieboard.dts
sys/contrib/device-tree/src/arm/allwinner/sun4i-a10.dtsi
```

### 3.3 Understand Key DTS Nodes

For each node in `sun4i-a10-cubieboard.dts`, understand:

| Node | What It Does | Driver |
| --- | --- | --- |
| `/chosen` | Sets console to serial0 at 115200 | — |
| `/leds` | Defines blue (PH21) and green (PH20) LEDs | `gpioled` |
| `&ahci` | Enables SATA controller | `ahci` |
| `&emac` | Enables 10/100 Ethernet with PHY at address 1 | `emac` |
| `&mmc0` | Enables SD card slot with card-detect on PH1 | `aw_mmc` |
| `&i2c0` | Enables I2C bus 0 with AXP209 PMIC at 0x34 | `twsi`, `axp209` |
| `&uart0` | Enables serial console on PB pins | `uart` |
| `&ehci0/1, &ohci0/1` | Enables USB host controllers | `ehci`, `ohci` |
| `&usb_otg` | Enables USB OTG in dual-role mode | `musb` |
| `&usbphy` | Configures USB PHY with ID detect on PH4 | `aw_usbphy` |

### 3.4 Understand the `compatible` Property

Each DTS node has a `compatible` string that the kernel uses to find the right driver:

```dts
compatible = "cubietech,a10-cubieboard", "allwinner,sun4i-a10";
```

FreeBSD drivers register their compatible strings in `ofw_compat_data` structures. The kernel walks the device tree, matching each node's compatible string to a driver.

### 3.5 Compile the DTB

The DTS files use C preprocessor `#include` directives, so raw `dtc` will NOT work. Use the FreeBSD build infrastructure:

```sh
# From the FreeBSD source tree in the build VM:
cd /usr/src
make TARGET=arm TARGET_ARCH=armv7 KERNCONF=GENERIC buildkernel

# DTB is built as part of the kernel build and placed in:
# /usr/obj/usr/src/arm.armv7/sys/GENERIC/modules/.../sun4i-a10-cubieboard.dtb
```

Or use the make_dtb.sh script directly:

```sh
/usr/src/sys/tools/fdt/make_dtb.sh /usr/src/sys \
    sun4i-a10-cubieboard.dts \
    /tmp/dtb_output/
```

### 3.6 Customization (Optional)

If you need to modify the device tree:
- Disable a peripheral: change `status = "okay"` to `status = "disabled"`
- Change console baud rate: modify `stdout-path` in `/chosen`
- Add a device tree overlay for non-destructive changes

## Options & Decisions

- Using the upstream DTS from FreeBSD source without modifications for initial bringup
- Customization can be done later if needed

## Expected Outcomes

- Understand what each DTS node does
- Know how the kernel matches DTS nodes to drivers
- Ability to compile a DTB from source
- Understanding of the include hierarchy

## Known Risks

- DTS files in FreeBSD may lag behind Linux upstream — some features may be missing
- Incorrect DTS modifications can prevent boot entirely (no console output)
- Always keep a known-working DTB as backup

## Verification

- Can you explain what each enabled peripheral in the DTS does?
- Can you compile a DTB using `make_dtb.sh`?
- Can you identify which compatible string maps to which FreeBSD driver?

## Log Template

Copy to `log/phase3-results.md` when implementing:

```markdown
# Phase 3 Results: Device Tree

## Date

## What Was Done

## What Worked

## What Didn't Work

## Deviations from Roadmap

## Lessons Learned

## Artifacts Produced

## Time Spent
```
