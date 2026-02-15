# Allwinner A10 SoC Summary

## Overview

The Allwinner A10 is an ARM Cortex-A8 based SoC designed for tablets and media players. In the linux-sunxi project, it is identified as **sun4i**.

| Parameter | Value |
| --- | --- |
| **Code name** | sun4i |
| **CPU** | ARM Cortex-A8 (single core) |
| **Architecture** | ARMv7-A |
| **Max frequency** | 1.2 GHz (typical 1.008 GHz) |
| **FPU** | VFPv3, NEON SIMD |
| **GPU** | Mali 400 (single core) |
| **VPU** | CedarX (H.264, MPEG1/2/4, VP8, VC-1 decode; H.264 encode) |
| **Process** | 55 nm |
| **Package** | BGA (441 balls) |
| **RAM** | DDR2/DDR3 up to 2 GB |

## Block Diagram

```
                    +----------------------------+
                    |       Allwinner A10        |
                    |                            |
  DDR3 Bus <------->|  DRAM Controller           |
                    |                            |
                    |  ARM Cortex-A8 @ 1 GHz     |
                    |  + L1 I/D Cache (32KB each)|
                    |  + L2 Cache (256KB)        |
                    |                            |
                    |  Mali 400 GPU              |
                    |  CedarX VPU               |
                    |                            |
                    |  NAND Controller (8-bit)   |----> NAND Flash
                    |  SD/MMC x2                |----> microSD
                    |  SATA (AHCI)              |----> SATA Drive
                    |  USB EHCI x2              |----> USB Host
                    |  USB OTG (MUSB)           |----> micro-USB
                    |  EMAC (10/100)            |----> Ethernet PHY
                    |  HDMI 1.4                 |----> HDMI
                    |  I2C x3                   |----> AXP209 PMIC
                    |  SPI x3                   |
                    |  UART x8                  |----> Serial Console
                    |  GPIO                     |----> LEDs, buttons
                    |  Audio Codec              |----> Headphone jack
                    |  IR Receiver              |
                    |  DES/3DES/AES             |
                    +----------------------------+
```

## Peripherals

### Storage

| Peripheral | Details |
| --- | --- |
| **NAND Controller** | 8-bit, 8 chip selects, 2 R/B signals, DMA support |
| **SD/MMC** | 2 controllers (MMC0 and MMC2), supports SD 3.0 / MMC 4.41 |
| **SATA** | AHCI-compatible controller, SATA 2.0 (3 Gbps) |

### Connectivity

| Peripheral | Details |
| --- | --- |
| **EMAC** | 10/100 Mbps Ethernet MAC (needs external PHY on Cubieboard) |
| **USB Host** | 2x EHCI + 2x OHCI (USB 2.0 high-speed) |
| **USB OTG** | 1x MUSB-compatible (supports host and device mode) |
| **HDMI** | HDMI 1.4, up to 1080p output |

### Serial Interfaces

| Peripheral | Details |
| --- | --- |
| **UART** | 8 controllers (UART0-UART7), 16550-compatible |
| **I2C** | 3 controllers (TWI0-TWI2), standard and fast mode |
| **SPI** | 3 controllers (SPI0-SPI2), master and slave modes |

### Other

| Peripheral | Details |
| --- | --- |
| **GPIO** | Multi-function pins organized in ports (PA-PI) |
| **IR** | Infrared receiver (CIR) |
| **Audio** | Integrated audio codec (DAC + ADC), headphone amp |
| **RTC** | On-chip real-time clock with battery backup domain |
| **Watchdog** | System watchdog timer |
| **Thermal** | On-chip temperature sensor |
| **Crypto** | DES, 3DES, AES hardware accelerator |
| **DMA** | 16-channel DMA controller |

## Clock Tree

The A10 uses a PLL-based clock system managed by the Clock Control Module (CCM):

| PLL | Purpose | Typical Frequency |
| --- | --- | --- |
| PLL1 (Core) | CPU clock | 1.008 GHz |
| PLL2 (Audio) | Audio codec | 24.576 MHz |
| PLL3 (Video) | Display engine | Variable |
| PLL5 (DRAM) | Memory controller | 480 MHz (DDR3-960) |
| PLL6 (Peripheral) | SATA, USB, MMC | 600 MHz |

## Pin Multiplexing

Most A10 pins serve multiple functions. The pin controller (pinctrl) configures each pin's function. For example, port B pins can be configured as:

- PB0-PB1: UART0 (TX/RX) — used for serial console
- PB2-PB3: UART0 (RTS/CTS)
- PB4-PB23: Various functions (I2C, IR, GPIO)

Pin configuration is done through the device tree (`sun4i-a10.dtsi` and `sun4i-a10-cubieboard.dts`).

## FreeBSD Support

See [Driver Support Matrix](../kernel/driver-support-matrix.md) for which A10 peripherals are supported in FreeBSD.

## References

- [Datasheet and User Manual downloads](../reference/datasheets/README.md)
- [linux-sunxi A10 page](../reference/linux-sunxi-wiki/a10.md)
- [A10 Memory Map](a10-memory-map.md)
