# GPIO Pinout

## Overview

The Cubieboard 1 has two 48-pin expansion headers (U14 and U15) providing access to GPIO, I2C, SPI, UART, and other signals. Additionally, two on-board LEDs are connected to GPIO pins.

## On-Board LEDs

| LED | Color | GPIO Pin | Port/Bit | Active |
| --- | --- | --- | --- | --- |
| LED1 | Blue | PH21 | Port H, bit 21 | Active HIGH |
| LED2 | Green | PH20 | Port H, bit 20 | Active HIGH |

### Controlling LEDs from FreeBSD

Using `gpioctl`:

```sh
# List available GPIO pins
gpioctl -l

# Turn on blue LED (PH21)
gpioctl -f /dev/gpioc0 PH21 1

# Turn off blue LED
gpioctl -f /dev/gpioc0 PH21 0

# Toggle green LED (PH20)
gpioctl -f /dev/gpioc0 PH20 1
```

The green LED is typically configured as "heartbeat" in the device tree, meaning the kernel toggles it periodically to indicate the system is alive.

## Expansion Header U14 (Active Side)

48-pin header with active-side GPIO:

| Pin | Function | Alt 1 | Alt 2 |
| --- | --- | --- | --- |
| 1 | VCC-3V3 | | |
| 2 | VCC-5V | | |
| 3 | PB20 (TWI2-SDA) | I2C2 Data | GPIO |
| 4 | PB21 (TWI2-SCK) | I2C2 Clock | GPIO |
| 5 | PB00 (UART0-TX) | UART0 TX | GPIO |
| 6 | PB01 (UART0-RX) | UART0 RX | GPIO |
| 7-48 | Various | GPIO/SPI/UART/I2C | |

> Note: Exact pinout varies by board revision. Consult the schematic for definitive pin assignments.

## Expansion Header U15 (GPIO/LVDS Side)

48-pin header with LVDS and additional GPIO:

| Pin | Function | Notes |
| --- | --- | --- |
| 1-8 | LVDS signals | LCD display interface |
| 9-48 | Various GPIO | General-purpose I/O |

## Pin Multiplexing

All GPIO pins on the A10 are multiplexed — each physical pin can serve multiple functions. The active function is configured through the device tree:

```dts
&pio {
    led_pins_cubieboard: led-pins {
        pins = "PH20", "PH21";
        function = "gpio_out";
        drive-strength = <20>;
    };
};
```

Common pin functions:
- `gpio_in` — GPIO input
- `gpio_out` — GPIO output
- UART, I2C, SPI peripheral functions
- Special functions (IR, PWM, etc.)

## GPIO Port Summary

The A10 organizes GPIO into ports:

| Port | Pins | Common Uses on Cubieboard |
| --- | --- | --- |
| PA | PA0-PA17 | EMAC (Ethernet) |
| PB | PB0-PB23 | UART0 (console), I2C, IR |
| PC | PC0-PC24 | NAND flash, SPI |
| PD | PD0-PD27 | LCD/LVDS |
| PE | PE0-PE11 | Various |
| PF | PF0-PF5 | SD/MMC (card detect, data) |
| PG | PG0-PG11 | UART3/4, additional GPIO |
| PH | PH0-PH27 | USB, SATA, LEDs, card detect |
| PI | PI0-PI21 | SPI, additional GPIO |

## Important GPIO Functions

| GPIO | Function on Cubieboard |
| --- | --- |
| PH1 | SD card detect (MMC0, active LOW) |
| PH4 | USB OTG ID detect |
| PH20 | Green LED (LED2) |
| PH21 | Blue LED (LED1) |
| PB22 | UART0 TX (console) |
| PB23 | UART0 RX (console) |

## Voltage Levels

All GPIO pins operate at **3.3V** logic levels. Do not connect 5V signals directly to GPIO pins.

## References

- [Cubieboard 1 Overview](cubieboard1-overview.md)
- [Device Tree](../kernel/device-tree.md) — Pin configuration in DTS
- [Allwinner A10 SoC Summary](allwinner-a10-summary.md) — Full peripheral list
