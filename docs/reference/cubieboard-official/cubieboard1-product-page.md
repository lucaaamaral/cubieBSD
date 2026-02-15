# Cubieboard 1 (CB1) Product Page

> **Original source:** http://cubieboard.org/model/cb1/
>
> **Note:** The official cubieboard.org site is down. This product page was reconstructed
> from equivalent information gathered from the following alternative sources:
> - [HackerBoards database](https://hackerboards.com)
> - [CNX Software: Cubieboard article](https://www.cnx-software.com/2012/09/13/cubieboard-allwinner-a10-development-board/)
> - GitHub: [devdotnetorg/Cubieboard README](https://github.com/devdotnetorg/Cubieboard)
> - [linux-sunxi wiki: Cubietech Cubieboard](https://linux-sunxi.org/Cubietech_Cubieboard)

## Product Name

**CubieTech Cubieboard** (also referred to as **Cubieboard 1**, **Cubieboard A10**, or **CB1**)

## Tagline

> A small, hacker-friendly, extendable ARM board

## Product Description

The Cubieboard is an open-source single-board computer designed for developers, hobbyists,
and embedded systems enthusiasts. Based on the Allwinner A10 SoC, it offers a compelling
combination of features at a $49 price point, including SATA support, 1 GB RAM, and
extensive expansion capabilities via a 96-pin header.

The board was designed by CubieTech (based in Zhuhai, China) and released in October 2012
through a successful crowdfunding campaign. Its open hardware design philosophy means that
full schematics, PCB layouts, and Gerber files have been published for community use.

## Full Specifications

| Specification | Value |
|---------------|-------|
| **SoC** | Allwinner A10 (sun4i) |
| **CPU** | ARM Cortex-A8 @ 1 GHz (1.2 GHz max reported) |
| **GPU** | Mali-400 MP1 (OpenGL ES 2.0 / OpenGL ES 1.1) |
| **RAM** | 1 GB DDR3 @ 480 MHz |
| **NAND Flash** | 4 GB onboard |
| **SD Card** | 1x microSD slot, up to 32 GB (bootable) |
| **SATA** | 1x SATA 2.0 (3 Gbps, supports drives up to 2 TB) |
| **Ethernet** | 10/100 Mbps (RJ45, via EMAC + external PHY) |
| **USB Host** | 2x USB 2.0 Type-A |
| **USB OTG** | 1x mini-USB 2.0 |
| **Video Output** | HDMI 1080p (Type-A connector) |
| **Video (Expansion)** | Composite (CVBS), VGA (via active conversion), LVDS |
| **Audio Output** | 1x 3.5 mm line-out |
| **Audio Input** | 1x 3.5 mm line-in |
| **Digital Audio** | S/PDIF (via expansion header) |
| **IR** | 1x infrared receiver |
| **Expansion** | 96 pins: I2C, SPI, GPIO, UART, LCD, CSI, ADC, etc. |
| **Debug** | UART0 header (4-pin, 3.3V TTL) |
| **Power Input** | 5V / 2A via DC barrel jack or mini-USB OTG |
| **PMIC** | AXP209 |
| **LEDs** | Blue (power), Green (activity) |
| **Buttons** | FEL (USB recovery), Reset |
| **Dimensions** | 100 mm x 60 mm |
| **Weight** | ~36 g |
| **Price** | ~$49 USD |
| **Release Date** | October 2012 |

## Supported Operating Systems

### Android

- Android 4.0 (Ice Cream Sandwich)
- Android 4.2 (Jelly Bean)

### Linux

- **Ubuntu** (official CubieTech images, Linaro-based)
- **Debian** (community images, Armbian)
- **Fedora** (ARM edition)
- **Arch Linux ARM** (community-maintained)
- **Cubian** (Debian derivative optimized for Cubieboard)
- **Lubuntu** (lightweight Ubuntu variant)
- **OpenSUSE** (ARM port)
- Various other Linux distributions with ARM support

### BSD

- **FreeBSD** (mainline support for Allwinner A10 / sun4i)
- See this project (cubieBSD) for FreeBSD bringup details

## Open Hardware

The Cubieboard 1 is an open hardware design. The following design files have been published
by CubieTech:

- **Schematics** (PDF format)
- **PCB layout** (Eagle format)
- **Gerber files** (for PCB fabrication)
- **Bill of Materials (BOM)**

The schematic PDF is included in this repository at `docs/reference/datasheets/cubieboard_schematic_2012-08-08.pdf`.
See [cubieboard-resources.md](cubieboard-resources.md) for the full resource index.

## Key Differentiators (vs. Competitors in 2012)

When released in October 2012, the Cubieboard distinguished itself from other single-board
computers (notably the Raspberry Pi Model B) with:

1. **SATA port:** Native SATA support for hard drive connectivity, enabling NAS use cases
2. **1 GB RAM:** Double the 512 MB offered by the Raspberry Pi Model B at the time
3. **Onboard NAND flash:** 4 GB built-in storage, no SD card required for basic operation
4. **96-pin expansion header:** Far more expansion pins than competing boards
5. **Open hardware:** Full schematics and PCB layout published (vs. closed designs)
6. **Multiple storage options:** NAND + microSD + SATA provided exceptional storage flexibility

## Board Layout (Top View)

```
+----------------------------------------------------+
|  [SATA Data] [SATA Pwr]   [UART0]                  |
|                                                     |
|  [U14 - 48-pin Expansion Header]                    |
|                                                     |
|  [U15 - 48-pin Expansion Header]                    |
|                                                     |
|  [Allwinner A10]          [DDR3]                    |
|                                                     |
|  [NAND]     [IR]  [LEDs]                            |
|                                                     |
| [DC-in] [USB-A] [USB-A] [RJ45] [HDMI] [mini-USB]   |
|                [Audio]                  [FEL] [RST]  |
+----------------------------------------------------+
         (microSD slot on bottom side)
```

> Note: This is an approximate representation. Refer to actual board photos for precise
> component placement.

## Where to Buy

The Cubieboard 1 was sold through various distributors. As of this writing, the board has
been discontinued and is typically only available on the secondary market. Successor models
include the Cubieboard 2 (A20 dual-core) and Cubietruck (Cubieboard 3).
