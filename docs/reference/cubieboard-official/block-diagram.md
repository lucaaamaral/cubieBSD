# Cubieboard 1 System Block Diagram

> **Original source:** https://shop.boxtec.ch/pub/iteadstudio/cubieboard_block_diagram.pdf
>
> **Note:** This is a text reconstruction of the Cubieboard 1 block diagram. The original
> PDF should be downloaded from the source URL above for the actual visual diagram. If that
> URL is unavailable, equivalent diagrams can be found in the linux-sunxi wiki and community
> resources. This reconstruction was assembled from information in:
> - GitHub: [devdotnetorg/Cubieboard README](https://github.com/devdotnetorg/Cubieboard)
> - [linux-sunxi wiki: Cubietech Cubieboard](https://linux-sunxi.org/Cubietech_Cubieboard)
> - [linux-sunxi wiki: Allwinner A10](https://linux-sunxi.org/A10)

## Block Diagram Overview

The Cubieboard 1 is built around the **Allwinner A10 SoC**, which integrates the CPU, GPU,
display controllers, storage controllers, and peripheral interfaces. The A10 connects to
external components via dedicated buses and interfaces.

## ASCII Block Diagram

```
                          +-------------+
                          | 24 MHz XTAL |
                          +------+------+
                                 |
    +------------+        +------+------+        +----------------+
    | 32.768 kHz |------->|             |------->| DDR3 DRAM      |
    | RTC XTAL   |        |             |        | 1 GB @ 480 MHz |
    +------------+        |             |        +----------------+
                          |             |
    +------------+        |             |        +----------------+
    | AXP209     |<-I2C0->|             |------->| NAND Flash     |
    | PMIC       |        |             |  NAND  | 4 GB           |
    +-----+------+        |             |        +----------------+
          |               |             |
          |  +----+       | ALLWINNER   |        +----------------+
    5V -->+->|LDOs|------>|    A10      |------->| microSD Slot   |
    DC in    +----+       |    SoC      |  MMC0  | (up to 32 GB)  |
                          |             |        +----------------+
                          | ARM Cortex- |
                          |   A8 @1GHz  |        +----------------+
                          |             |------->| SATA Connector |
                          | Mali-400    |  AHCI  | (up to 2 TB)   |
                          |   MP1 GPU   |        +----------------+
                          |             |
                          |             |  EHCI/ +------------------+
                          |             |--OHCI->| 2x USB-A Host   |
                          |             |        +------------------+
                          |             |
                          |             |  MUSB  +------------------+
                          |             |------->| Mini-USB OTG     |
                          |             |        | (also power in)  |
                          |             |        +------------------+
                          |             |
                          |             |  HDMI  +------------------+
                          |             |------->| HDMI Connector   |
                          |             |        | (1080p, Type-A)  |
                          |             |        +------------------+
                          |             |
                          |             |  EMAC  +------------------+
                          |             |------->| Ethernet PHY     |
                          |             |  MII   | 10/100 + RJ45    |
                          |             |        +------------------+
                          |             |
                          |             |  IR0   +------------------+
                          |             |------->| IR Receiver      |
                          |             |        +------------------+
                          |             |
                          |             | Codec  +------------------+
                          |             |------->| Audio Jack       |
                          |             |        | Line-in/Line-out |
                          |             |        +------------------+
                          |             |
                          |             |  UART0 +------------------+
                          |             |------->| Debug Header     |
                          |             |        | (4-pin TTL)      |
                          |             |        +------------------+
                          |             |
                          |             |  GPIO  +------------------+
                          |             |------->| 96-Pin Expansion |
                          |             |  I2C   | Headers (U14,U15)|
                          |             |  SPI   | I2C, SPI, UART,  |
                          |             |  UART  | GPIO, LCD, CSI,  |
                          |             |        | ADC, VGA, etc.   |
                          +------+------+        +------------------+
                                 |
                          +------+------+
                          | Status LEDs |
                          | Blue (PWR)  |
                          | Green (ACT) |
                          +-------------+
```

## Component Details

### Central SoC: Allwinner A10

The Allwinner A10 (sun4i family) is the heart of the Cubieboard 1. It integrates:

- **CPU:** Single-core ARM Cortex-A8 at 1 GHz (capable of up to 1.2 GHz)
- **GPU:** ARM Mali-400 MP1 with OpenGL ES 2.0/1.1 support
- **Video Engine (VE):** Hardware video decode (H.264, MPEG-4, etc.)
- **Display controllers:** HDMI, LCD/LVDS, composite (CVBS)
- **Storage controllers:** NAND, MMC/SD, AHCI (SATA)
- **USB controllers:** 2x EHCI + 2x OHCI (host), 1x MUSB (OTG)
- **Network:** EMAC (MII interface to external PHY)
- **Audio:** Internal codec (ADC + DAC)
- **Other:** IR decoder, SPI, I2C, UART, GPIO, ADC, CSI (camera)

### DDR3 DRAM (1 GB)

Connected to the A10 via a dedicated memory bus running at 480 MHz. The DRAM provides the
system's main working memory.

### NAND Flash (4 GB)

Onboard NAND flash memory connected via the A10's NAND controller. Can store a bootable
OS image (typically Android). When an SD card is present, the SD card takes boot priority.

### microSD Card Slot

Connected via the A10's MMC0 interface (pins PF0-PF5). Supports microSD cards up to 32 GB.
This is the primary boot medium for Linux and FreeBSD installations.

### SATA Connector

Connected via the A10's AHCI (SATA 2.0) controller. Supports standard 2.5" or 3.5" SATA
drives up to 2 TB. Both data and power connectors are present on the board. This makes the
Cubieboard useful as a low-power NAS.

### USB Host Ports (2x USB-A)

Two USB 2.0 Type-A host ports, each connected through separate EHCI and OHCI controllers
on the A10. Used for keyboards, mice, storage devices, Wi-Fi adapters, and other USB
peripherals.

### Mini-USB OTG Port

Connected via the A10's MUSB (Mentor USB) OTG controller. Serves dual purpose:
1. **Power input:** Can supply 5V to power the board
2. **USB device/host:** Used for FEL mode (USB recovery), ADB (Android Debug Bridge), and
   other USB device functions

### HDMI Connector

Type-A HDMI connector with ESD protection. Connected to the A10's HDMI transmitter.
Supports resolutions up to 1920x1080 (1080p). Used as the primary display output.

### Ethernet (10/100 Mbps)

The A10's EMAC (Ethernet Media Access Controller) connects to an external Ethernet PHY
chip via an MII (Media Independent Interface) bus on pins PA0-PA16. The PHY connects to
a standard RJ45 jack with integrated magnetics and LEDs.

### IR Receiver

An infrared receiver module connected to the A10's IR0 input. Allows the Cubieboard to be
controlled by standard IR remote controls (NEC protocol and others).

### Audio Codec

The A10's internal audio codec provides:
- **Line-in:** Input via 3.5 mm jack
- **Line-out:** Output via 3.5 mm jack
- **S/PDIF:** Digital audio output available on the expansion header

### UART0 Debug Header

A 4-pin header (2.54 mm pitch) located near the SATA connector. Provides serial console
access at 3.3V TTL levels:
- Pin 1: GND
- Pin 2: VCC-3V3 (do NOT connect for most adapters)
- Pin 3: TX (PB22)
- Pin 4: RX (PB23)

Default UART settings: **115200 baud, 8N1**.

### Power: AXP209 PMIC

The AXP209 Power Management IC communicates with the A10 via I2C bus 0. It takes 5V input
(from either the DC barrel jack or USB OTG) and generates the multiple voltage rails needed
by the system:
- DVDD (CPU core voltage)
- AVCC (analog supply)
- VCC-3V3 (3.3V I/O)
- VCC-DRAM (DDR3 memory voltage, 1.5V)
- VCC-IO (general I/O)

### Clock Sources

- **24 MHz crystal oscillator:** Main system clock for the A10 SoC
- **32.768 kHz RTC crystal:** Real-time clock timebase

### Status LEDs

- **Blue LED (PH20):** Power indicator (active-low)
- **Green LED (PH21):** Activity indicator (active-low, typically heartbeat or disk activity)

### 96-Pin Expansion Headers (U14, U15)

Two 48-pin headers (2 mm pitch) expose a wide range of A10 signals:
- GPIO (general-purpose I/O)
- I2C (Inter-Integrated Circuit bus)
- SPI (Serial Peripheral Interface)
- UART (additional serial ports)
- RGB/LVDS (LCD display interface)
- CSI/TS (camera serial interface / transport stream)
- ADC (analog-to-digital converter input)
- CVBS (composite video out)
- VGA (active VGA output via expansion board)
- FM-IN (FM radio input)
- SPDIF-OUT (digital audio output)
- R-TP (resistive touch panel interface)
