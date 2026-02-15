# Cubieboard 1 Overview

## Board Summary

The Cubieboard 1 is a single-board computer designed by CubieTech, based on the Allwinner A10 SoC. Released in 2012, it was one of the first affordable ARM development boards with SATA support.

## Specifications

| Spec | Detail |
| --- | --- |
| **SoC** | Allwinner A10 (sun4i) |
| **CPU** | ARM Cortex-A8 @ 1 GHz (ARMv7-A) |
| **GPU** | Mali 400 (single core, OpenGL ES 2.0/1.1) |
| **VPU** | CedarX (hardware video decode/encode) |
| **RAM** | 1 GB DDR3 @ 480 MHz (960 MT/s) |
| **NAND Flash** | 4 GB on-board (not supported in FreeBSD) |
| **Storage** | microSD slot (boot and root filesystem) |
| **SATA** | 1x SATA 2.0 port (3 Gbps) |
| **Ethernet** | 10/100 Mbps (EMAC controller) |
| **USB** | 2x USB 2.0 Type-A Host |
| **USB OTG** | 1x micro-USB (OTG / device mode / power input) |
| **HDMI** | 1x HDMI 1.4 (Type-A connector) |
| **Audio** | 3.5 mm stereo headphone jack, line-in |
| **IR** | Infrared receiver |
| **Serial** | UART0 via 4-pin header (115200 8N1) |
| **GPIO** | 2x 48-pin expansion headers (active GPIO, I2C, SPI, LVDS) |
| **Power** | 5V DC via barrel jack or micro-USB (2.5A recommended) |
| **Dimensions** | 100 mm x 60 mm x 18 mm |
| **Weight** | ~35 g |
| **Temperature** | -20°C to 70°C operating range |

## Board Layout

```
  +-----------------------------------------------+
  |  [microSD]                              [SATA] |
  |                                                |
  |  [micro-USB    [UART]     [IR]                 |
  |   OTG/Power]   4-pin                           |
  |                                                |
  |        +------------------+                    |
  |        |   Allwinner A10  |                    |
  |        |                  |                    |
  |        +------------------+                    |
  |                                                |
  |  [USB-A #1]                                    |
  |  [USB-A #2]   [NAND]                           |
  |                                                |
  |  [Ethernet]   [HDMI]  [Audio] [GPIO Headers]   |
  +-----------------------------------------------+
```

> Note: This is a simplified diagram. See the official schematic for exact layout.

## Connectors

### Power Input

- **Barrel jack**: 5V DC center-positive (recommended method)
- **micro-USB**: Can power the board but may not supply enough current for SATA + USB peripherals
- **Recommended supply**: 5V @ 2.5A minimum

### UART0 (Serial Console)

4-pin header near the micro-USB connector:

| Pin | Signal | Notes |
| --- | --- | --- |
| 1 | GND | Ground |
| 2 | RX | Board receives (connect to adapter TX) |
| 3 | TX | Board transmits (connect to adapter RX) |
| 4 | VCC | **DO NOT CONNECT** — 3.3V output, can damage USB-UART adapter |

Settings: 115200 baud, 8 data bits, no parity, 1 stop bit (8N1).

See [UART / Serial Console](uart-serial-console.md) for detailed setup instructions.

### FEL Button

Small button near the micro-USB connector. Hold during power-on to force FEL (USB recovery) mode. See [FEL Mode Recovery](../boot/fel-mode-recovery.md).

### LEDs

| LED | Color | GPIO | Default Function |
| --- | --- | --- | --- |
| LED1 | Blue | PH21 | User-controllable |
| LED2 | Green | PH20 | Heartbeat (when running Linux/FreeBSD) |

## Power Management

The board uses an AXP209 PMIC (Power Management IC) connected via I2C:

- **DCDC2**: CPU core voltage (1.0-1.45V)
- **DCDC3**: Internal/DLL voltage (1.0-1.4V)
- **LDO1**: RTC domain
- **LDO2**: Analog supply (3.0V)

## Related Documents

- [Allwinner A10 SoC Summary](allwinner-a10-summary.md)
- [A10 Memory Map](a10-memory-map.md)
- [GPIO Pinout](gpio-pinout.md)
- [NAND Flash Specs](nand-flash-specs.md)
- [Official Cubieboard Documentation](../reference/cubieboard-official/README.md)
