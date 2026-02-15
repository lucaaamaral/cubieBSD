# Cubieboard Resources Index

> **Original source:** http://docs.cubieboard.org/resources
>
> **Note:** The official docs.cubieboard.org wiki is down, along with all other official
> Cubieboard/CubieTech web properties. This resource index was reconstructed from community
> sources, web archives, and cross-referencing with:
> - [linux-sunxi wiki](https://linux-sunxi.org/Cubietech_Cubieboard)
> - GitHub repositories
> - Community forum archives

## Official Sites

| Site | URL | Status |
|------|-----|--------|
| CubieBoard.org | http://cubieboard.org | Up |
| CubieTech.com | http://www.cubietech.com | Up |
| CubieBoard Docs | http://docs.cubieboard.org | Up |
| CubieBoard Downloads | http://dl.cubieboard.org | Dead (redirects to homepage) |
| CubieBoard Forums | http://cubieforums.com | Down |

## Schematics and Hardware Documentation

### Official Documents

| Document | Location | Description |
|----------|----------|-------------|
| `cubieboard_schematic_2012-08-08.pdf` | [Local copy](../../datasheets/cubieboard_schematic_2012-08-08.pdf) | Full board schematic (276 KB, shared by CB1 & CB2) |
| `AXP209_Datasheet_v1.0_en.pdf` | [Local copy](../../datasheets/AXP209_Datasheet_v1.0_en.pdf) | AXP209 PMIC datasheet (1.6 MB) |
| `a10_a20_cubieboard_expansion_ports.png` | [Local copy](../../datasheets/a10_a20_cubieboard_expansion_ports.png) | Expansion port pinout diagram |
| `cubieboard_block_diagram.pdf` | [boxtec.ch mirror](https://shop.boxtec.ch/pub/iteadstudio/cubieboard_block_diagram.pdf) | System block diagram |
| Introduction to Cubieboard (PDF) | [sigmaelectronica.net](https://www.sigmaelectronica.net/manuals/introduction_to_cubieboard.pdf) | Getting started guide |

See [schematic-notes.md](schematic-notes.md) and [block-diagram.md](block-diagram.md) for
text reconstructions of these documents.

### Allwinner A10 Datasheets

The Allwinner A10 SoC documentation is essential for low-level development:

| Document | Version | Download |
|----------|---------|----------|
| Allwinner A10 Datasheet | v1.21 | https://dl.linux-sunxi.org/A10/ |
| Allwinner A10 User Manual | v1.20 | https://dl.linux-sunxi.org/A10/ |

The linux-sunxi community hosts these datasheets since Allwinner's own download pages are
often unreliable. The User Manual is particularly important -- it documents all SoC
registers needed for driver development.

### Additional Hardware References

- **AXP209 PMIC datasheet:** [Local copy](../../datasheets/AXP209_Datasheet_v1.0_en.pdf)
- **DDR3 memory specifications:** Standard JEDEC DDR3-800 timing parameters apply

## Community Resources

### linux-sunxi

The linux-sunxi community is the primary knowledge base for Allwinner SoC development:

| Resource | URL |
|----------|-----|
| Cubieboard wiki page | https://linux-sunxi.org/Cubietech_Cubieboard |
| Allwinner A10 wiki page | https://linux-sunxi.org/A10 |
| FEL mode documentation | https://linux-sunxi.org/FEL |
| U-Boot documentation | https://linux-sunxi.org/U-Boot |
| Mainline kernel status | https://linux-sunxi.org/Linux_mainlining_effort |
| Manual build howto | https://linux-sunxi.org/Manual_build_howto |
| Device tree documentation | https://linux-sunxi.org/Device_Tree |

### GitHub Repositories

| Repository | URL | Contents |
|------------|-----|----------|
| CubieBoard official | https://github.com/cubieboard | Official firmware and tools |
| devdotnetorg/Cubieboard | https://github.com/devdotnetorg/Cubieboard | Comprehensive Cubieboard reference |
| linux-sunxi/sunxi-tools | https://github.com/linux-sunxi/sunxi-tools | FEL, FEX, and other tools |
| linux-sunxi/u-boot-sunxi | https://github.com/linux-sunxi/u-boot-sunxi | Sunxi U-Boot fork |
| linux-sunxi/linux-sunxi | https://github.com/linux-sunxi/linux-sunxi | Sunxi Linux kernel fork |

### Forums and Discussion

- **CubieBoard Forums:** http://cubieforums.com (may be permanently down)
- **linux-sunxi mailing list:** https://lists.linux-sunxi.org/
- **linux-sunxi IRC:** `#linux-sunxi` on OFTC
- **Reddit:** r/cubieboard (low activity)

## Software Images

### Android

Official Android images were historically distributed via cubieboard.org:
- Android 4.0 (Ice Cream Sandwich) for Cubieboard 1

### Linux Distributions

| Distribution | Source | Notes |
|-------------|--------|-------|
| Ubuntu (Linaro) | linux-sunxi.org / cubieboard.org | Official Cubieboard images |
| Debian | armbian.com | Armbian provides well-maintained Debian images |
| Fedora | fedoraproject.org/wiki/Architectures/ARM | ARM Fedora images |
| Arch Linux ARM | archlinuxarm.org | Community-maintained |
| Cubian | cubian.org | Debian-based, optimized for Cubieboard |
| Lubuntu | cubieboard.org | Lightweight Ubuntu variant |

### FreeBSD

FreeBSD support for the Allwinner A10 is available in mainline FreeBSD:
- See [../../build/sd-card-image.md](../../build/sd-card-image.md) for instructions on
  building a FreeBSD SD card image for the Cubieboard 1
- The FreeBSD ARM wiki page: https://wiki.freebsd.org/arm/Allwinner

## Tools

### sunxi-tools

The `sunxi-tools` package provides essential utilities for working with Allwinner SoC boards:

```
Repository: https://github.com/linux-sunxi/sunxi-tools
```

Key tools:
- **sunxi-fel:** Communicate with Allwinner devices in FEL (USB recovery) mode
- **sunxi-fexc:** Convert between FEX (human-readable) and BIN (binary) configuration formats
- **sunxi-nand-part:** Read/write NAND partition tables
- **sunxi-pio:** GPIO manipulation tool

### NAND Flashing Tools

For writing images to the onboard NAND flash:
- **LiveSuit** (Linux): Official Allwinner NAND flashing tool
- **PhoenixSuit** (Windows): Official Allwinner NAND flashing tool
- **sunxi-fel** (cross-platform): Can also write to NAND via USB FEL mode

### sunxi-fel Usage (Quick Reference)

```sh
# Check if board is in FEL mode
sunxi-fel ver

# Boot a kernel over USB
sunxi-fel uboot u-boot-sunxi-with-spl.bin

# Write to NAND
sunxi-fel nand-write 0x0 image.bin
```

## Cross-References Within This Project

- [introduction-to-cubieboard.md](introduction-to-cubieboard.md) -- Hardware overview and getting started
- [block-diagram.md](block-diagram.md) -- System block diagram
- [schematic-notes.md](schematic-notes.md) -- Key schematic details
- [cubieboard1-product-page.md](cubieboard1-product-page.md) -- Full specifications table
- [cubietech-product-page.md](cubietech-product-page.md) -- Manufacturer product listing
- [dvk521-overview.md](dvk521-overview.md) -- DVK521 expansion board
