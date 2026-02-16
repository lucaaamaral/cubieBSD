# Device Tree

## What is a Device Tree?

A Device Tree is a data structure that describes the hardware of a system in a machine-readable format. It tells the operating system kernel what hardware is present, how it is connected, and how it should be configured -- without requiring that information to be hard-coded into the kernel source.

Before Device Trees, ARM platforms used **board support packages (BSPs)** with hard-coded hardware descriptions compiled directly into the kernel. This approach did not scale: every new board required kernel changes, and a kernel built for one board could not run on another. Device Trees solve this by externalizing the hardware description into a separate binary file that the bootloader passes to the kernel at boot time.

## Source and Compilation

Device Tree files follow a hierarchy:

- **`.dts` (Device Tree Source)**: Board-specific top-level source files. These are human-readable text files that describe a specific board's hardware.
- **`.dtsi` (Device Tree Source Include)**: Shared include files for SoCs and common hardware blocks. These are included by `.dts` files.
- **`.dtb` (Device Tree Blob)**: The compiled binary form of a `.dts` file. This is what the bootloader loads and passes to the kernel.

The compilation tool is `dtc` (Device Tree Compiler), but in the FreeBSD source tree, the compilation is done through a wrapper script because the `.dts` files use C preprocessor `#include` directives that `dtc` alone cannot handle.

### Compilation in FreeBSD

**CRITICAL**: You must use the FreeBSD build system's DTS compilation script, not raw `dtc`:

```sh
# Correct: uses cpp for #include processing before dtc
/usr/src/sys/tools/fdt/make_dtb.sh /usr/src/sys /usr/src/sys/dts/arm sun4i-a10-cubieboard.dts /output/dir

# WRONG: will fail on #include directives
dtc -I dts -O dtb -o sun4i-a10-cubieboard.dtb sun4i-a10-cubieboard.dts
```

The `make_dtb.sh` script runs the C preprocessor first to resolve `#include` directives and macro definitions, then pipes the result to `dtc`.

## Cubieboard Device Tree Structure

The Cubieboard's Device Tree source is:

```
sys/dts/arm/sun4i-a10-cubieboard.dts
```

It includes the following files:

```
sun4i-a10.dtsi                  # Base Allwinner A10 SoC description
sunxi-common-regulators.dtsi    # Common voltage regulator definitions
axp209.dtsi                     # AXP209 PMIC (Power Management IC) description
```

## Key Nodes in the Cubieboard DTS

### Root Node

```dts
/ {
    model = "Cubietech Cubieboard";
    compatible = "cubietech,a10-cubieboard", "allwinner,sun4i-a10";
};
```

The `compatible` property is a list of strings used for driver matching. The kernel tries each string in order: first `cubietech,a10-cubieboard` (board-specific), then `allwinner,sun4i-a10` (SoC-generic). This allows both board-specific and SoC-wide drivers to match.

### Chosen Node (Console Configuration)

```dts
chosen {
    stdout-path = "serial0:115200n8";
};
```

This tells the kernel to use `serial0` (UART0) as the console at 115200 baud, 8 data bits, no parity. This is essential for serial console access during development.

### LEDs

```dts
leds {
    compatible = "gpio-leds";
    blue {
        label = "cubieboard:blue:usr";
        gpios = <&pio 7 21 GPIO_ACTIVE_HIGH>;  /* PH21 */
    };
    green {
        label = "cubieboard:green:usr";
        gpios = <&pio 7 20 GPIO_ACTIVE_HIGH>;  /* PH20 */
    };
};
```

The Cubieboard has two user-controllable LEDs connected to GPIO port H, pins 20 (green) and 21 (blue). These are managed by the `gpioled` driver and can be controlled via `/dev/led/` in FreeBSD.

### SATA (AHCI)

```dts
&ahci {
    status = "okay";
};
```

Enables the SATA controller. The A10's SATA port supports SATA 2.0 (3 Gbps). The base address and interrupt configuration are defined in `sun4i-a10.dtsi`.

### Ethernet (EMAC)

```dts
&emac {
    phy-handle = <&phy1>;
    status = "okay";
};

&mdio {
    status = "okay";
    phy1: ethernet-phy@1 {
        reg = <1>;
    };
};
```

The EMAC (Ethernet Media Access Controller) is a 10/100 Mbps controller. The PHY is connected at MDIO address 1.

### SD/MMC (Card Slot)

```dts
&mmc0 {
    vmmc-supply = <&reg_vcc3v3>;
    bus-width = <4>;
    cd-gpios = <&pio 7 1 GPIO_ACTIVE_LOW>;  /* PH1 */
    status = "okay";
};
```

The primary SD card slot uses MMC controller 0 with 4-bit bus width. Card detection is handled by GPIO pin PH1 (active low: pin is low when a card is inserted).

### I2C and PMIC (AXP209)

```dts
&i2c0 {
    status = "okay";
    axp209: pmic@34 {
        reg = <0x34>;
        /* ... AXP209 configuration ... */
    };
};
```

The AXP209 Power Management IC is connected to I2C bus 0 at address 0x34. It manages all voltage regulators on the board.

### UART (Serial Console)

```dts
&uart0 {
    pinctrl-names = "default";
    pinctrl-0 = <&uart0_pb_pins>;
    status = "okay";
};
```

UART0 is routed to Port B pins and serves as the serial console. It is configured for 115200 baud in the `chosen` node.

### USB OTG

```dts
&usbphy {
    usb0_id_det-gpios = <&pio 7 4 GPIO_ACTIVE_HIGH>;  /* PH4 */
    usb0_vbus_det-gpios = <&pio 7 5 GPIO_ACTIVE_HIGH>; /* PH5 */
    usb1_vbus-supply = <&reg_usb1_vbus>;
    usb2_vbus-supply = <&reg_usb2_vbus>;
    status = "okay";
};

&usb_otg {
    dr_mode = "otg";
    status = "okay";
};
```

The USB OTG port operates in dual-role mode (`dr_mode = "otg"`), meaning it can function as either a host or a device. The ID and VBUS detection pins are on GPIO port H.

### AXP209 Regulators

The AXP209 PMIC provides several voltage regulators:

| Regulator | Purpose | Voltage Range |
|-----------|---------|---------------|
| DCDC2 | CPU core voltage | 1.0V - 1.45V |
| DCDC3 | Internal (INT) voltage | 1.0V - 1.4V |
| LDO1 | RTC always-on supply | Fixed (typically 1.3V) |
| LDO2 | Analog VCC (AVCC) | 3.0V |

These regulators are defined in `axp209.dtsi` and can be monitored through the `axp209` driver in FreeBSD.

## Driver Matching

When the FreeBSD kernel boots and processes the Device Tree, it uses the `compatible` property of each node to find a matching driver. FreeBSD ARM drivers declare their compatibility using the `ofw_compat_data` structure:

```c
static struct ofw_compat_data compat_data[] = {
    {"allwinner,sun4i-a10-mmc", 1},
    {"allwinner,sun5i-a13-mmc", 1},
    {NULL, 0}
};
```

When the kernel encounters a Device Tree node with `compatible = "allwinner,sun4i-a10-mmc"`, it matches against the driver's `compat_data` and attaches the driver to that device.

## DTB Location in Installed System

After building and installing the kernel, the compiled Device Tree Blob is placed at:

```
/boot/dtb/sun4i-a10-cubieboard.dtb
```

The bootloader (`loader.efi`) can load a DTB from disk, but when booting via
U-Boot EFI it will typically use the EFI-provided DTB. This matters for HDMI:
U-Boot can inject a `simple-framebuffer` node into the DTB it hands to EFI, and
the kernel can consume that via `vt_simplefb`.

If you *do* want to force the on-disk DTB, set:

```
fdt_file="/boot/dtb/sun4i-a10-cubieboard.dtb"
```

## References

- Device Tree Specification: https://www.devicetree.org/specifications/
- FreeBSD FDT (Flattened Device Tree) Wiki: https://wiki.freebsd.org/FlattenedDeviceTree
- `sys/dts/arm/sun4i-a10-cubieboard.dts`: Cubieboard DTS source
- `sys/dts/arm/sun4i-a10.dtsi`: A10 SoC base include
- `sys/tools/fdt/make_dtb.sh`: DTS compilation wrapper script
