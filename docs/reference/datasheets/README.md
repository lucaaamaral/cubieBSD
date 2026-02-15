# Datasheets and Hardware Documents

This directory contains hardware reference documents for the Cubieboard and its components.

## Included in This Repository

| File | Description |
|------|-------------|
| `cubieboard_schematic_2012-08-08.pdf` | Cubieboard 1/2 board schematic (11 pages) |
| `AXP209_Datasheet_v1.0_en.pdf` | AXP209 power management IC datasheet (English) |
| `a10_a20_cubieboard_expansion_ports.png` | Expansion port pinout diagram for A10/A20 Cubieboards |

## External Downloads (Not Stored in Repo)

The Allwinner A10 datasheets and user manuals are large PDF documents. Download them locally for reference.

### A10 Datasheet v1.21

- **URL**: https://dl.linux-sunxi.org/A10/A10%20Datasheet%20-%20v1.21%20(2012-04-06).pdf
- **Size**: ~3 MB
- **Content**: Pin descriptions, electrical characteristics, package information, absolute maximum ratings
- **Date**: 2012-04-06

### A10 User Manual v1.20 (Decrypted)

- **URL**: http://dl.linux-sunxi.org/A10/A10%20User%20Manual%20-%20v1.20%20(2012-04-09,%20DECRYPTED).pdf
- **Size**: ~20 MB
- **Content**: Register-level documentation for all peripherals (~500 pages)
- **Date**: 2012-04-09
- **Note**: This is the decrypted version of the original encrypted manual released by Allwinner

### A10 User Manual Rev 1.50 (Internet Archive)

- **URL**: https://archive.org/details/allwinner-a10-user-manual
- **Content**: Later revision of the user manual

## Key Sections to Reference

For the cubieBSD project, the most relevant sections of the User Manual are:

| Chapter | Topic | Relevance |
|---------|-------|-----------|
| DRAM Controller | DDR2/DDR3 initialization | SPL must configure this correctly |
| SD/MMC Controller | MMC0/MMC2 registers | Boot media and storage |
| NAND Controller | NAND flash interface | Future NAND support |
| USB | EHCI/OHCI/OTG controllers | USB host and device mode |
| SATA (AHCI) | SATA controller registers | SATA disk support |
| GPIO/Pinctrl | Pin multiplexing | All I/O configuration |
| UART | Serial port registers | Console and debug |
| CCM | Clock Control Module | Clock tree configuration |
| Interrupt Controller | GIC equivalent | IRQ handling |
| Timer | System timers | Kernel timekeeping |

## Summaries

Key information extracted from these documents is available in:

- [Allwinner A10 SoC Summary](../../hardware/allwinner-a10-summary.md) — SoC overview
- [A10 Memory Map](../../hardware/a10-memory-map.md) — Address space layout
