# Cubieboard Device Tree Source (sun4i-a10-cubieboard.dts)

> Source: `sys/contrib/device-tree/src/arm/allwinner/sun4i-a10-cubieboard.dts` from FreeBSD main branch

## Overview

The Device Tree Source (DTS) file describes all hardware on the Cubieboard to the kernel. At boot, U-Boot passes the compiled Device Tree Blob (DTB) to FreeBSD, which uses it to discover and configure peripherals. This file extends the base A10 SoC description (`sun4i-a10.dtsi`) with board-specific details like pin assignments, enabled peripherals, and regulators.

## Full Device Tree Source

```dts
// SPDX-License-Identifier: GPL-2.0+
/*
 * Copyright 2012 Stefan Roese
 * Stefan Roese <sr@denx.de>
 */

/dts-v1/;
#include "sun4i-a10.dtsi"
#include "sunxi-common-regulators.dtsi"
#include <dt-bindings/gpio/gpio.h>

/ {
	model = "Cubietech Cubieboard";
	compatible = "cubietech,a10-cubieboard", "allwinner,sun4i-a10";

	aliases {
		serial0 = &uart0;
	};

	chosen {
		stdout-path = "serial0:115200n8";
	};

	hdmi-connector {
		compatible = "hdmi-connector";
		type = "a";

		port {
			hdmi_con_in: endpoint {
				remote-endpoint = <&hdmi_out_con>;
			};
		};
	};

	leds {
		compatible = "gpio-leds";

		led-0 {
			label = "cubieboard:blue:usr";
			gpios = <&pio 7 21 GPIO_ACTIVE_HIGH>;
		};

		led-1 {
			label = "cubieboard:green:usr";
			gpios = <&pio 7 20 GPIO_ACTIVE_HIGH>;
		};
	};
};

&ahci {
	target-supply = <&reg_ahci_5v>;
	status = "okay";
};

&codec {
	status = "okay";
};

&cpu0 {
	cpu-supply = <&reg_dcdc2>;
};

&de {
	status = "okay";
};

&ehci0 {
	status = "okay";
};

&ehci1 {
	status = "okay";
};

&emac {
	phy-handle = <&phy1>;
	status = "okay";
};

&hdmi {
	status = "okay";
};

&hdmi_out {
	hdmi_out_con: endpoint {
		remote-endpoint = <&hdmi_con_in>;
	};
};

&i2c0 {
	status = "okay";

	axp209: pmic@34 {
		reg = <0x34>;
		interrupts = <0>;
	};
};

&ir0 {
	pinctrl-names = "default";
	pinctrl-0 = <&ir0_rx_pin>;
	status = "okay";
};

&mdio {
	status = "okay";

	phy1: ethernet-phy@1 {
		reg = <1>;
	};
};

&mmc0 {
	vmmc-supply = <&reg_vcc3v3>;
	bus-width = <4>;
	cd-gpios = <&pio 7 1 GPIO_ACTIVE_LOW>;
	status = "okay";
};

&ohci0 {
	status = "okay";
};

&ohci1 {
	status = "okay";
};

&otg_sram {
	status = "okay";
};

&pio {
	led_pins_cubieboard: led-pins {
		pins = "PH20", "PH21";
		function = "gpio_out";
	};

	usb0_id_detect_pin: usb0-id-detect-pin {
		pins = "PH4";
		function = "gpio_in";
		bias-pull-up;
	};
};

&reg_ahci_5v {
	status = "okay";
};

&reg_usb1_vbus {
	status = "okay";
};

&reg_usb2_vbus {
	status = "okay";
};

&uart0 {
	pinctrl-names = "default";
	pinctrl-0 = <&uart0_pb_pins>;
	status = "okay";
};

&usb_otg {
	dr_mode = "otg";
	status = "okay";
};

&usbphy {
	usb0_id_det-gpios = <&pio 7 4 GPIO_ACTIVE_HIGH>;
	usb1_vbus-supply = <&reg_usb1_vbus>;
	usb2_vbus-supply = <&reg_usb2_vbus>;
	status = "okay";
};

#include "axp209.dtsi"

&ac_power_supply {
	status = "okay";
};

&battery_power_supply {
	status = "okay";
};

&reg_dcdc2 {
	regulator-always-on;
	regulator-min-microvolt = <1000000>;
	regulator-max-microvolt = <1450000>;
	regulator-name = "vdd-cpu";
};

&reg_dcdc3 {
	regulator-always-on;
	regulator-min-microvolt = <1000000>;
	regulator-max-microvolt = <1400000>;
	regulator-name = "vdd-int-dll";
};

&reg_ldo1 {
	regulator-name = "vdd-rtc";
};

&reg_ldo2 {
	regulator-always-on;
	regulator-min-microvolt = <3000000>;
	regulator-max-microvolt = <3000000>;
	regulator-name = "avcc";
};
```

## Node-by-Node Annotations

### Root Node

```dts
/ {
	model = "Cubietech Cubieboard";
	compatible = "cubietech,a10-cubieboard", "allwinner,sun4i-a10";
```

- **model**: Human-readable board name, shown in `dmesg` and `/proc/device-tree/model`.
- **compatible**: The kernel matches drivers to this string list. The first string is the board-specific match; the second is the SoC-level fallback. FreeBSD uses this to select the correct platform support code.

### chosen

```dts
chosen {
    stdout-path = "serial0:115200n8";
};
```

The `chosen` node is not hardware — it carries boot-time parameters. `stdout-path` tells the kernel to use UART0 at 115200 baud, 8N1 as the early console. This is critical for Cubieboard since it has no built-in display for boot messages. The serial console is exposed on the board's 4-pin UART header.

### hdmi-connector

```dts
hdmi-connector {
    compatible = "hdmi-connector";
    type = "a";
```

Describes the physical HDMI Type-A connector on the Cubieboard. The `port` sub-node links this connector to the A10's HDMI transmitter output (`hdmi_out_con`), forming a display pipeline graph. FreeBSD's framebuffer driver follows these links to initialize video output.

### leds

```dts
leds {
    compatible = "gpio-leds";

    led-0 {
        label = "cubieboard:blue:usr";
        gpios = <&pio 7 21 GPIO_ACTIVE_HIGH>;
    };

    led-1 {
        label = "cubieboard:green:usr";
        gpios = <&pio 7 20 GPIO_ACTIVE_HIGH>;
    };
};
```

Two user-controllable LEDs on the Cubieboard PCB:

| LED | Color | GPIO Port | Pin | Absolute Pin |
|-----|-------|-----------|-----|-------------|
| led-0 | Blue | Port H (7) | 21 | PH21 |
| led-1 | Green | Port H (7) | 20 | PH20 |

`GPIO_ACTIVE_HIGH` means driving the pin high turns the LED on. The `gpioled` driver in FreeBSD exposes these as `/dev/led/` entries. These LEDs are commonly used as activity or heartbeat indicators.

### ahci (SATA)

```dts
&ahci {
    target-supply = <&reg_ahci_5v>;
    status = "okay";
};
```

Enables the A10's built-in AHCI SATA controller. The `target-supply` references the 5V regulator that powers the SATA port. The Cubieboard exposes SATA via a standard data+power connector. This is one of the Cubieboard's key differentiators — most competing ARM boards lack native SATA. Performance reaches approximately 100-120 MB/s read throughput.

### codec (Audio)

```dts
&codec {
    status = "okay";
};
```

Enables the A10's built-in analog audio codec. This drives the 3.5mm headphone jack and line-in on the Cubieboard. The FreeBSD driver is `a10_codec`. Audio output works for basic playback; recording support may be limited.

### ehci0 / ehci1 (USB 2.0 Host)

```dts
&ehci0 {
    status = "okay";
};

&ehci1 {
    status = "okay";
};
```

Enables both USB 2.0 EHCI host controllers. The A10 has two independent USB host ports:

- **ehci0**: Connected to the first USB-A port on the Cubieboard
- **ehci1**: Connected to the second USB-A port

Each supports USB 2.0 High Speed (480 Mbps).

### ohci0 / ohci1 (USB 1.1 Host)

```dts
&ohci0 {
    status = "okay";
};

&ohci1 {
    status = "okay";
};
```

Companion OHCI controllers for USB 1.1 Full/Low Speed devices. These pair with the EHCI controllers — the EHCI controller hands off low-speed devices (keyboards, mice) to OHCI automatically. Both must be enabled for full USB compatibility.

### emac (Ethernet)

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

Enables the A10's built-in EMAC 10/100 Ethernet controller. Key details:

- **phy-handle**: Points to `phy1`, the external Ethernet PHY chip on the Cubieboard
- **phy1**: Located at MDIO address 1 on the Management Data bus
- The EMAC driver in FreeBSD is `if_emac`
- Maximum speed: 100 Mbps Full Duplex
- The PHY is a Realtek RTL8201CP on the original Cubieboard

### i2c0 / AXP209 PMIC

```dts
&i2c0 {
    status = "okay";

    axp209: pmic@34 {
        reg = <0x34>;
        interrupts = <0>;
    };
};
```

Enables I2C bus 0 and declares the AXP209 Power Management IC:

- **I2C address**: 0x34 (7-bit)
- **Interrupt**: Connected to NMI line (interrupt 0)
- The AXP209 manages all power rails on the Cubieboard, including CPU voltage scaling, battery charging (if connected), and power button handling
- FreeBSD driver: `axp209`

### ir0 (Infrared Receiver)

```dts
&ir0 {
    pinctrl-names = "default";
    pinctrl-0 = <&ir0_rx_pin>;
    status = "okay";
};
```

Enables the infrared receiver. The Cubieboard has an IR receiver header (active but requires an external IR sensor module). Pin configuration is handled by the `ir0_rx_pin` pinctrl state defined in the SoC DTSI. The FreeBSD driver is `aw_ir`.

### mmc0 (SD Card)

```dts
&mmc0 {
    vmmc-supply = <&reg_vcc3v3>;
    bus-width = <4>;
    cd-gpios = <&pio 7 1 GPIO_ACTIVE_LOW>;
    status = "okay";
};
```

Configures the primary SD card slot:

| Property | Value | Meaning |
|----------|-------|---------|
| `vmmc-supply` | `reg_vcc3v3` | Card power from 3.3V rail |
| `bus-width` | 4 | 4-bit SD bus (not 1-bit) for higher throughput |
| `cd-gpios` | PH1, active low | Card detect pin — low when card is inserted |

This is the boot device for cubieBSD. The FreeBSD driver is `aw_mmc` with `mmcsd` on top. The 4-bit bus width enables practical throughput of approximately 20 MB/s with a Class 10 SD card.

### uart0 (Serial Console)

```dts
&uart0 {
    pinctrl-names = "default";
    pinctrl-0 = <&uart0_pb_pins>;
    status = "okay";
};
```

Enables UART0 as the serial console:

- **Pins**: PB22 (TX) and PB23 (RX), configured via `uart0_pb_pins` pinctrl
- **Baud rate**: Set to 115200 in the `chosen` node
- The Cubieboard exposes these pins on a 4-pin header next to the IR receiver
- This is the primary debugging interface — connect a 3.3V USB-to-serial adapter to access the FreeBSD console

### usb_otg (USB OTG)

```dts
&usb_otg {
    dr_mode = "otg";
    status = "okay";
};
```

Enables the USB OTG (On-The-Go) port — the micro-USB connector on the Cubieboard:

- **dr_mode = "otg"**: Dual-role mode — can act as either host or device
- In host mode: powers connected USB devices
- In device mode: the Cubieboard appears as a USB device to a connected computer
- Mode is determined by the ID pin (PH4) — see usbphy below

### usbphy (USB PHY)

```dts
&usbphy {
    usb0_id_det-gpios = <&pio 7 4 GPIO_ACTIVE_HIGH>;
    usb1_vbus-supply = <&reg_usb1_vbus>;
    usb2_vbus-supply = <&reg_usb2_vbus>;
    status = "okay";
};
```

Configures the USB physical layer:

| Property | Value | Purpose |
|----------|-------|---------|
| `usb0_id_det-gpios` | PH4 | Detects OTG cable type (host vs device) |
| `usb1_vbus-supply` | `reg_usb1_vbus` | 5V supply enable for USB host port 1 |
| `usb2_vbus-supply` | `reg_usb2_vbus` | 5V supply enable for USB host port 2 |

The ID detect pin (PH4) reads the USB OTG cable: grounded = host mode (Type-A adapter), floating = device mode (standard micro-USB cable).

### AXP209 Regulator Tree

The AXP209 PMIC provides multiple regulated power outputs. The DTS configures four key rails:

#### DCDC2 — CPU Core Voltage

```dts
&reg_dcdc2 {
    regulator-always-on;
    regulator-min-microvolt = <1000000>;
    regulator-max-microvolt = <1450000>;
    regulator-name = "vdd-cpu";
};
```

- **Range**: 1.0V to 1.45V
- **Purpose**: Powers the Cortex-A8 CPU core
- **always-on**: Must never be disabled (system would crash)
- FreeBSD's `cpufreq` driver adjusts this voltage when changing CPU frequency (DVFS)

#### DCDC3 — Internal/DLL Voltage

```dts
&reg_dcdc3 {
    regulator-always-on;
    regulator-min-microvolt = <1000000>;
    regulator-max-microvolt = <1400000>;
    regulator-name = "vdd-int-dll";
};
```

- **Range**: 1.0V to 1.4V
- **Purpose**: Powers the SoC's internal logic and DDR memory DLL
- **always-on**: Required for system operation

#### LDO1 — RTC

```dts
&reg_ldo1 {
    regulator-name = "vdd-rtc";
};
```

- **Purpose**: Powers the real-time clock
- Fixed at 1.3V (not adjustable on AXP209)
- Can maintain RTC time if external battery is connected

#### LDO2 — AVCC (Analog Supply)

```dts
&reg_ldo2 {
    regulator-always-on;
    regulator-min-microvolt = <3000000>;
    regulator-max-microvolt = <3000000>;
    regulator-name = "avcc";
};
```

- **Fixed at**: 3.0V (min = max)
- **Purpose**: Analog power supply for the audio codec, ADCs, and other analog circuits
- **always-on**: Required for analog subsystems

### Pin Configuration

```dts
&pio {
    led_pins_cubieboard: led-pins {
        pins = "PH20", "PH21";
        function = "gpio_out";
    };

    usb0_id_detect_pin: usb0-id-detect-pin {
        pins = "PH4";
        function = "gpio_in";
        bias-pull-up;
    };
};
```

Configures GPIO pin multiplexing:

- **LED pins** (PH20, PH21): Set to GPIO output mode for driving the board LEDs
- **USB ID pin** (PH4): Set to GPIO input with internal pull-up. The pull-up ensures the pin reads high (device mode) when no OTG adapter is connected. An OTG host adapter grounds this pin to signal host mode.
