# Cubieboard 1 Schematic Notes

> **Original source:** `cubieboard_schematic_2012-08-08.pdf` (276 KB)
>
> **Local copy:** [docs/reference/datasheets/cubieboard_schematic_2012-08-08.pdf](../datasheets/cubieboard_schematic_2012-08-08.pdf)
>
> This file documents key circuit details extracted from the schematic and community
> references including:
> - [linux-sunxi wiki: Cubietech Cubieboard](https://linux-sunxi.org/Cubietech_Cubieboard)
> - [linux-sunxi wiki: UART](https://linux-sunxi.org/UART)
> - GitHub: [devdotnetorg/Cubieboard](https://github.com/devdotnetorg/Cubieboard)
> - Various community forum posts and reverse-engineering notes

## Important Disclaimer

This document captures key details from the Cubieboard 1 schematic for quick reference.
It is **not** a replacement for the full schematic. For hardware modification, repair, or
detailed analysis, obtain and consult the original `cubieboard_schematic_2012-08-08.pdf`.

## Power Circuit

### AXP209 PMIC

The Cubieboard 1 uses the **AXP209** Power Management IC, which communicates with the
Allwinner A10 via **I2C bus 0** (TWI0):

- **I2C0 SDA:** PB0
- **I2C0 SCL:** PB1

The AXP209 accepts 5V input from either the DC barrel jack or the USB OTG port and
generates the following voltage rails:

| Rail | Voltage | Purpose |
|------|---------|---------|
| DVDD | ~1.2V (adjustable) | CPU core voltage |
| AVCC | 3.0V | Analog supply for A10 |
| VCC-3V3 | 3.3V | General 3.3V I/O supply |
| VCC-DRAM | 1.5V | DDR3 memory supply |
| VCC-IO | 3.3V | I/O buffer supply |
| VCC-5V | 5.0V | USB host port power |

The AXP209 also provides:
- Battery charging support (Li-ion/Li-poly) via dedicated pins
- Power button input (directly connected to the PMIC)
- Interrupt output to the A10 for power events (NMI)
- ADC channels for battery voltage and temperature monitoring

### Power Input Options

1. **DC barrel jack:** Center-positive, 5V/2A recommended. This is the most reliable
   power source, especially when USB peripherals or a SATA drive are connected.
2. **Mini-USB OTG port:** 5V via USB cable. Suitable for basic operation without
   power-hungry peripherals.

> **Warning:** Do not connect both power sources simultaneously unless you are certain
> they provide the same voltage. The board does not include active power-path management
> between the two inputs.

## UART0 Debug Header

The UART0 serial console header is a **4-pin header** located near the SATA connector.
It provides 3.3V TTL-level serial I/O for console access and boot debugging.

### Pinout

```
Pin 1: GND
Pin 2: VCC-3V3    *** DO NOT CONNECT ***
Pin 3: TX (PB22)  --> Connect to RX on USB-serial adapter
Pin 4: RX (PB23)  --> Connect to TX on USB-serial adapter
```

> **Critical warning:** Pin 2 provides 3.3V output. Do NOT connect this pin to a
> USB-to-serial adapter that also provides its own voltage. Only connect GND, TX, and RX.
> Connecting VCC from both the adapter and the board can damage either device.

### Serial Settings

- **Baud rate:** 115200
- **Data bits:** 8
- **Parity:** None
- **Stop bits:** 1
- **Flow control:** None

### Recommended Adapters

Any 3.3V USB-to-TTL serial adapter will work. Common options:
- CP2102-based adapters
- FTDI FT232RL-based adapters
- PL2303-based adapters (ensure genuine chip for driver compatibility)

## Ethernet

The A10's **EMAC** (Ethernet Media Access Controller) connects to an external Ethernet PHY
chip via the **MII** (Media Independent Interface) bus.

### MII Bus Pin Mapping

The MII bus uses port A pins:

| Signal | Pin | Direction |
|--------|-----|-----------|
| MII_TXD0-TXD3 | PA0-PA3 | A10 -> PHY |
| MII_TXCLK | PA4 | PHY -> A10 |
| MII_TXEN | PA5 | A10 -> PHY |
| MII_RXD0-RXD3 | PA6-PA9 | PHY -> A10 |
| MII_RXCLK | PA10 | PHY -> A10 |
| MII_RXDV | PA11 | PHY -> A10 |
| MII_CRS | PA12 | PHY -> A10 |
| MII_COL | PA13 | PHY -> A10 |
| MII_RXERR | PA14 | PHY -> A10 |
| MII_MDC | PA15 | A10 -> PHY |
| MII_MDIO | PA16 | Bidirectional |

The PHY is a 10/100 Mbps Ethernet transceiver with integrated magnetics in the RJ45 jack.

## USB

### USB Host Ports

Two USB 2.0 Type-A host ports are provided:

- **USB Host 0:** EHCI0 + OHCI0 controllers
- **USB Host 1:** EHCI1 + OHCI1 controllers

Each port includes overcurrent protection and a power switch to control 5V VBUS output.

### USB OTG (Mini-USB)

The mini-USB OTG port is connected to the A10's **MUSB** (Mentor USB) OTG controller.
It can operate in both device mode and host mode. The ID pin determines the mode:
- **ID pin floating (no cable or mini-B cable):** Device mode
- **ID pin grounded (mini-A cable or OTG adapter):** Host mode

The FEL button, when pressed during power-on, forces the A10 into USB FEL (recovery) mode
via this port.

## HDMI

The HDMI output uses a **Type-A connector** with ESD protection diodes on the data lines
(TMDS signals). The HDMI transmitter is integrated into the A10 SoC and supports:

- Resolutions up to 1920x1080 @ 60Hz (1080p)
- Audio output via HDMI (I2S to HDMI audio)
- HDCP is supported by the hardware but may not be enabled in all software

The DDC (I2C) lines are used for EDID reading to auto-detect monitor capabilities.

## SD Card Slot

The microSD card slot is a **spring-loaded push-push** type connector on the bottom of the
board. It is connected to the A10's **MMC0** controller.

### MMC0 Pin Mapping

| Signal | Pin |
|--------|-----|
| MMC0_D0 | PF0 |
| MMC0_D1 | PF1 |
| MMC0_D2 | PF2 |
| MMC0_D3 | PF3 |
| MMC0_CLK | PF4 |
| MMC0_CMD | PF5 |

Card detect is active-low (card inserted = signal low).

## SATA

A standard SATA connector provides both:
- **SATA data:** Connected to the A10's AHCI controller (SATA 2.0, 3 Gbps)
- **SATA power:** 5V and 3.3V provided from the board's power rails

> **Note:** When using a SATA drive, use the DC barrel jack for power input (not USB OTG)
> to ensure sufficient current delivery. A 2.5" laptop drive typically draws 0.5-1.0A.

## NAND Flash

The onboard 4 GB NAND flash chip is connected to the A10's **NAND controller**. The NAND
is typically partitioned for:
- Boot0 / Boot1 (SPL and U-Boot)
- System partition (Android or Linux root filesystem)
- Data partition

When both NAND and microSD are available, the boot priority is:
1. SD card (MMC0) -- if a valid boot image is present
2. NAND flash -- fallback
3. USB FEL mode -- if no bootable media is found (or FEL button is held)

## LEDs

Two status LEDs are active-low (cathode to GPIO, anode to VCC-3V3 via resistor):

| LED | Color | GPIO Pin | Function |
|-----|-------|----------|----------|
| LED1 | Blue | PH20 | Power indicator |
| LED2 | Green | PH21 | Activity indicator (heartbeat/disk) |

To turn on an LED, drive the corresponding GPIO pin **low**. To turn it off, drive it
**high** or configure it as an input.

## FEL Button

The FEL button is a tactile switch located near the mini-USB OTG connector. When pressed
and held during power-on (or reset):

1. The A10 enters **FEL mode** via its built-in USB boot ROM
2. The mini-USB OTG port enumerates as a custom USB device
3. The `sunxi-fel` tool can then communicate with the board to:
   - Upload and execute code
   - Write to NAND flash
   - Read/write memory
   - Boot a kernel directly over USB

This is the primary recovery mechanism if the board's NAND and SD card are both
non-bootable.

## Expansion Headers (U14, U15)

The 96-pin expansion interface is split across two connectors:

- **U14:** 48-pin header (2x24, 2 mm pitch)
- **U15:** 48-pin header (2x24, 2 mm pitch)

These headers expose a wide variety of A10 peripheral signals. The pin assignments are
documented in the full schematic and in the DVK521 expansion board documentation.

Key signals available on the expansion headers include:
- Additional UART ports (UART2-UART7)
- I2C buses (TWI1, TWI2)
- SPI buses (SPI0, SPI1)
- LCD/LVDS display interface
- CSI (camera) interface
- ADC input
- CVBS (composite video) output
- VGA signals (active conversion required)
- S/PDIF digital audio output
- Resistive touch panel interface
- General-purpose GPIO

## Reset Button

A reset button is present on the board. When pressed, it performs a hardware reset of the
A10 SoC and all connected peripherals. This is equivalent to a power cycle without
disconnecting the power supply.

## Download Links

- **Full schematic PDF:** [Local copy](../datasheets/cubieboard_schematic_2012-08-08.pdf)
- **AXP209 datasheet (EN):** [Local copy](../datasheets/AXP209_Datasheet_v1.0_en.pdf)
- **Allwinner A10 datasheet:** https://dl.linux-sunxi.org/A10/
