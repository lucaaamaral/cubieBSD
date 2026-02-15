# Cubietech Cubieboard

Source: https://linux-sunxi.org/Cubieboard

Note: This content was compiled from multiple sources as the original wiki page could not be automatically fetched.

---

## Overview

The Cubieboard is a single-board computer designed by Cubietech, based on the Allwinner A10 SoC. It was one of the first affordable ARM development boards to gain widespread community support and is well-documented in the sunxi ecosystem.

## Hardware Specifications

| Feature          | Specification                              |
|------------------|--------------------------------------------|
| SoC              | Allwinner A10 (sun4i), ARM Cortex-A8       |
| CPU Clock        | 1.008 GHz (default)                        |
| RAM              | 1GB DDR3 (some early versions: 512MB)      |
| NAND Flash       | 4GB (on-board, Allwinner proprietary controller) |
| GPU              | Mali 400 MP1                               |
| Board Dimensions | 100mm x 60mm                               |

## Connectors and Interfaces

### Storage

| Connector    | Details                                              |
|--------------|------------------------------------------------------|
| microSD      | SD card slot (primary boot medium)                   |
| SATA         | Standard SATA data connector (with separate power)   |
| NAND         | 4GB on-board (Allwinner proprietary controller)      |

### USB

| Connector       | Details                                        |
|-----------------|------------------------------------------------|
| USB-A (x2)      | USB 2.0 Host ports                             |
| micro-USB (x1)  | USB 2.0 OTG (also used for FEL mode and power)|

### Video / Audio

| Connector    | Details                                      |
|--------------|----------------------------------------------|
| HDMI         | Full-size HDMI 1.4, up to 1080p60            |
| 3.5mm audio  | Stereo audio output jack                     |

### Network

| Connector    | Details                                      |
|--------------|----------------------------------------------|
| Ethernet RJ45| 10/100 Mbps (via A10 EMAC + external PHY)    |

### Other

| Connector    | Details                                      |
|--------------|----------------------------------------------|
| IR receiver  | On-board infrared receiver                   |
| Power barrel | 5V DC barrel jack input                      |

## Serial Console (UART0)

The Cubieboard exposes **UART0** on a 4-pin header near the edge of the board. This is the primary serial console for bootloader and kernel output.

### Pinout

```
Pin 1: GND
Pin 2: RX (input to board)
Pin 3: TX (output from board)
Pin 4: VCC (3.3V output — do NOT connect)
```

**WARNING:** Do **NOT** connect the VCC pin to your USB-serial adapter. It outputs 3.3V from the board and connecting it to another power source may damage the board or the adapter. Only connect **GND**, **RX**, and **TX**.

### Serial Settings

| Parameter  | Value   |
|------------|---------|
| Baud Rate  | 115200  |
| Data Bits  | 8       |
| Parity     | None    |
| Stop Bits  | 1       |
| Flow Ctrl  | None    |

### Connection Example

Using a 3.3V USB-to-serial adapter (FTDI, CP2102, CH340, etc.):

```
Adapter GND  <-->  Board Pin 1 (GND)
Adapter TX   <-->  Board Pin 2 (RX)
Adapter RX   <-->  Board Pin 3 (TX)
Adapter VCC  <-->  NOT CONNECTED
```

On the host:
```sh
# Linux
screen /dev/ttyUSB0 115200

# FreeBSD
cu -l /dev/cuaU0 -s 115200

# macOS
screen /dev/tty.usbserial-* 115200
```

## Power Supply

| Method       | Details                                         |
|--------------|-------------------------------------------------|
| Barrel jack  | 5V DC (center positive), recommended power input|
| micro-USB    | 5V via USB (may be insufficient under load)     |
| Recommended  | 5V, 2.5A power supply                           |

**Notes:**
- When using SATA and USB peripherals, the micro-USB power input may not supply enough current. Use the barrel jack with a 2.5A supply.
- The SATA port requires its own 5V/12V power supply for the hard drive — the board does not provide drive power through the SATA connector on all revisions.

## FEL Button

The FEL button is located **near the micro-USB connector**. It is an active-low momentary push button.

To enter FEL mode:
1. Disconnect power
2. Press and hold the FEL button
3. Connect power (via micro-USB or barrel jack)
4. Release the FEL button after 1–2 seconds

The board will enumerate as USB VID:PID **1f3a:efe8** on the host computer.

See [fel.md](fel.md) for detailed FEL mode usage.

## LEDs

The Cubieboard has two user-controllable LEDs:

| LED    | Color | GPIO Pin | Active State |
|--------|-------|----------|--------------|
| LED 1  | Green | PH20     | Active high  |
| LED 2  | Blue  | PH21     | Active high  |

### Controlling LEDs from Linux

```sh
# Turn on green LED
echo 1 > /sys/class/leds/cubieboard:green:usr/brightness

# Turn off blue LED
echo 0 > /sys/class/leds/cubieboard:blue:usr/brightness
```

### Controlling LEDs from U-Boot

```
# GPIO PH20 = (7 * 32 + 20) = 244
gpio set 244
gpio clear 244
```

### Direct Register Access

The LEDs are on Port H (PH) of the PIO controller:

```
PIO base:    0x01C20800
PH config:   0x01C20900 (PH_CFG2 for pins PH16-PH23)
PH data:     0x01C2090C

# Set PH20 and PH21 as output:
# Bits 16-19 (PH20) = 0x1 (output)
# Bits 20-23 (PH21) = 0x1 (output)
```

## GPIO Expansion Headers

The Cubieboard has **two 26-pin expansion headers** (2x48 pins total across two headers) that expose various GPIO, I2C, SPI, UART, and other signals.

### Header U14 (active active active active active)

| Pin | Function     | Pin | Function     |
|-----|--------------|-----|--------------|
| 1   | VCC-5V       | 2   | PB22 (IR TX) |
| 3   | TWI1-SDA     | 4   | PB23         |
| 5   | TWI1-SCK     | 6   | PB20         |
| 7   | PB18         | 8   | PB19         |
| 9   | GND          | 10  | PB16         |
| 11  | PB15         | 12  | PB14         |
| 13  | PI3 (SPI0-CS)| 14  | PB17         |
| 15  | PI1 (SPI0-CLK)| 16 | PB13         |
| 17  | VCC-3.3V     | 18  | PB12         |
| 19  | PI0 (SPI0-MOSI)| 20| PB11         |
| 21  | PI2 (SPI0-MISO)| 22| PB10         |
| 23  | PI1 (SPI0-CLK)| 24 | PI3 (SPI0-CS)|
| 25  | GND          | 26  | PB2          |

### Header U15

| Pin | Function     | Pin | Function     |
|-----|--------------|-----|--------------|
| 1   | VCC-5V       | 2   | HP-L (headphone left) |
| 3   | PH7 (LCD)    | 4   | HP-R (headphone right) |
| 5   | PH9          | 6   | HP-COM       |
| 7   | PH11         | 8   | MIC1         |
| 9   | PH13         | 10  | MIC-BIAS     |
| ...  | ...         | ... | ...          |
| 25  | GND          | 26  | TP-Y2        |

(Exact pinout varies by board revision — consult the schematic for your specific revision.)

## NAND Flash

The on-board 4GB NAND flash uses the Allwinner proprietary NAND controller. Key points:

- The NAND comes pre-flashed with Android or an Allwinner test image
- Allwinner's proprietary partition format is used (not GPT/MBR)
- Mainline Linux NAND drivers exist but are **incompatible** with the Allwinner proprietary format
- For most FreeBSD and mainline Linux use, the **SD card is the preferred boot medium**

See [nand.md](nand.md) for more details.

## SATA

The A10 has a built-in SATA 2.0 controller. On the Cubieboard:

- Standard SATA data connector on-board
- Power for the drive must be supplied separately (not all revisions supply 5V/12V through the board)
- Practical throughput: approximately 100–150 MB/s
- Supported in mainline Linux and FreeBSD via the `ahci_sunxi` / `ahci` driver

## Board Schematics

The Cubieboard schematics are publicly available:

- **File:** `cubieboard_schematic_2012-08-08.pdf`
- **Available from:** Cubietech website and various community mirrors
- The schematic documents all pin connections, power regulators, and peripheral wiring

## Device Tree

For mainline Linux and FreeBSD, the Cubieboard device tree is:

```
sun4i-a10-cubieboard.dts
```

This file includes the base A10 SoC device tree (`sun4i-a10.dtsi`) and defines Cubieboard-specific hardware:

- Memory size (1GB)
- SD card slot (MMC0)
- UART0 for serial console
- EMAC and PHY for Ethernet
- SATA controller
- USB host and OTG ports
- LED GPIO assignments (PH20, PH21)
- HDMI output
- Audio codec

## U-Boot Configuration

For building U-Boot for the Cubieboard:

```sh
make Cubieboard_defconfig
make
```

This produces `u-boot-sunxi-with-spl.bin`, which is written to the SD card at 8KB offset.

See [uboot.md](uboot.md) for full U-Boot details.

## FreeBSD Support

FreeBSD supports the Cubieboard with the following status:

- **Boot:** Via U-Boot from SD card
- **CPU:** Fully supported
- **MMC/SD:** Supported
- **USB:** Supported (EHCI)
- **Ethernet:** Supported (EMAC, 10/100 Mbps)
- **SATA:** Supported (AHCI)
- **HDMI:** Basic support via efifb or simplefb
- **GPIO:** Supported
- **UART:** Supported
- **NAND:** Not supported
- **Audio:** Limited support

## Similar Boards

| Board             | SoC | RAM   | Key Differences                     |
|-------------------|-----|-------|-------------------------------------|
| Cubieboard        | A10 | 1GB   | Original design                     |
| Cubieboard2       | A20 | 1GB   | Dual-core Cortex-A7, GMAC (GbE)    |
| Cubietruck        | A20 | 2GB   | Gigabit Ethernet, WiFi, VGA, more IO|
| A10-OLinuXino-LIME| A10 | 512MB | Different form factor by Olimex     |
