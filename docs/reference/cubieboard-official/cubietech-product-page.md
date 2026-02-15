# CubieTech Product Page: Cubieboard 1

> **Original source:** http://www.cubietech.com/product-detail/cubieboard1/
>
> **Note:** The original cubietech.com site has HTTPS certificate issues and may be
> permanently down. This product page was reconstructed from the HackerBoards database,
> which preserved the original listing details:
> - [HackerBoards: Cubieboard](https://hackerboards.com)
> - Cross-referenced with [linux-sunxi wiki](https://linux-sunxi.org/Cubietech_Cubieboard)
> - Cross-referenced with [CNX Software](https://www.cnx-software.com/2012/09/13/cubieboard-allwinner-a10-development-board/)

## Manufacturer

**CubieTech** (Zhuhai, Guangdong, China)

## Product Description

> "Very first model of CubieBoard, based on the single-core AllWinner A10"

The Cubieboard 1 was CubieTech's inaugural product, launched in October 2012. It established
the CubieBoard line of open-source single-board computers and was followed by the Cubieboard 2
(AllWinner A20, dual-core) and the Cubietruck / Cubieboard 3 (AllWinner A20 with Gigabit
Ethernet and Wi-Fi).

## Specifications (from CubieTech Listing)

| Category | Specification |
|----------|---------------|
| **SoC** | AllWinner A10 |
| **CPU** | 1x ARM Cortex-A8 @ 1.2 GHz |
| **GPU** | Mali-400 (OpenGL ES 2.0 / 1.1) |
| **RAM** | 1.0 GiB DDR3 |
| **Onboard Storage** | 1x eMMC (soldered) -- 4 GB NAND flash |
| **Removable Storage** | 1x microSD (up to 32 GB, bootable) |
| **Ethernet** | 1x 10/100 Mbps |
| **USB Host** | 2x USB 2.0 ports |
| **USB OTG** | 1x USB-OTG (mini-USB) |
| **SATA** | 1x SATA 2.0 |
| **Video Outputs** | 1x HDMI (1080p) |
| | 1x Composite (CVBS) |
| | 1x VGA (via expansion, active conversion) |
| | 1x LVDS (via expansion header) |
| | 1x DPI (parallel RGB, via expansion header) |
| **Audio Output** | 1x 3.5 mm line-out |
| **Audio Input** | 1x 3.5 mm line-in |
| **Camera** | 1x CSI (Camera Serial Interface, via expansion header) |
| **IR** | Yes (1x infrared receiver) |
| **GPIO** | 96x ports (via dual 48-pin expansion headers) |
| **ADC** | 1x channel (via expansion header) |
| **Pin Header** | Custom configuration (2 mm pitch, 2x24 per header) |
| **Debug** | UART0 (4-pin, 3.3V TTL serial) |
| **Software** | Linux, Android 4.2 |
| **Price** | $49 USD |

### Notes on Specifications

- **Storage terminology:** The CubieTech listing describes the onboard NAND flash as "eMMC
  (soldered)." Technically, the Cubieboard 1 uses raw NAND flash (not eMMC, which implies a
  managed flash controller). The distinction matters for OS support -- raw NAND requires
  different drivers than eMMC.

- **CPU frequency:** The listing states 1.2 GHz, which appears to be the maximum overclocked
  or turbo frequency. The standard operating frequency is 1.0 GHz. The Allwinner A10 datasheet
  specifies the CPU as capable of operation up to 1.2 GHz under favorable conditions.

- **DPI output:** The DPI (Display Parallel Interface) refers to the RGB parallel LCD output
  available on the expansion headers. This is the same set of pins that can also drive an
  LVDS display (via appropriate conversion circuitry).

## CubieTech Product Line

For context, the CubieTech product line included:

| Model | SoC | CPU | Release | Key Difference |
|-------|-----|-----|---------|----------------|
| **Cubieboard 1** | A10 | 1x Cortex-A8 | Oct 2012 | Original model |
| Cubieboard 2 | A20 | 2x Cortex-A7 | Jun 2013 | Dual-core upgrade |
| Cubietruck (CB3) | A20 | 2x Cortex-A7 | Oct 2013 | GigE, Wi-Fi, 2GB RAM |
| Cubieboard 4 (CC-A80) | A80 | 4x Cortex-A15 + 4x Cortex-A7 | 2015 | big.LITTLE octa-core |
| Cubieboard 5 (CubieTruck Plus) | H8 | 8x Cortex-A7 | 2015 | Octa-core Cortex-A7 |
| Cubieboard 7 | S700 | 4x Cortex-A53 | 2017 | 64-bit ARM |

## Software Support

### Official Images (from CubieTech)

CubieTech provided the following official OS images for the Cubieboard 1:
- **Android 4.0** (Ice Cream Sandwich) -- for NAND flash installation
- **Android 4.2** (Jelly Bean) -- for NAND flash installation
- **Ubuntu** -- SD card bootable images (Linaro-based)

### Community-Supported

The broader community provided support for additional operating systems:
- Debian (including Armbian builds)
- Fedora ARM
- Arch Linux ARM
- FreeBSD (this project)
- Various other Linux distributions

## Site Status

As of this writing, the cubietech.com website exhibits the following issues:
- HTTPS certificate expired or invalid
- HTTP access may return connection timeouts
- The company appears to have ceased active operations for the original CubieBoard product line

Alternative sources for product information:
- [linux-sunxi wiki](https://linux-sunxi.org/Cubietech_Cubieboard)
- [GitHub: devdotnetorg/Cubieboard](https://github.com/devdotnetorg/Cubieboard)
- [CNX Software archives](https://www.cnx-software.com/?s=cubieboard)
- Web archive snapshots of cubietech.com
