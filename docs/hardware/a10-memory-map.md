# Allwinner A10 Memory Map

## Address Space Overview

The A10 uses a 4 GB (32-bit) physical address space. Key regions:

| Start Address | End Address | Size | Description |
| --- | --- | --- | --- |
| `0x0000_0000` | `0x0000_7FFF` | 32 KB | SRAM A1 (boot SRAM) |
| `0x0000_8000` | `0x0000_BFFF` | 16 KB | SRAM A2 |
| `0x0000_C000` | `0x0000_C3FF` | 1 KB | SRAM A3 |
| `0x0000_D000` | `0x0000_D3FF` | 1 KB | SRAM A4 |
| `0x0100_0000` | `0x0100_BFFF` | 48 KB | SRAM D (DMA SRAM) |
| `0x0100_C000` | `0x0100_FFFF` | 16 KB | SRAM B |
| `0x01C0_0000` | `0x01CF_FFFF` | 1 MB | Peripheral register space |
| `0x4000_0000` | `0x7FFF_FFFF` | 1 GB | DRAM (external DDR3) |
| `0xFFFF_0000` | `0xFFFF_7FFF` | 32 KB | BROM (Boot ROM) |

## SRAM Layout

SRAM is critical during early boot before DRAM is initialized:

- **SRAM A1** (0x0000_0000, 32 KB): Primary boot SRAM. The BROM loads the SPL here before DRAM is available.
- **SRAM A2** (0x0000_8000, 16 KB): Additional SRAM, can be mapped to USB or crypto engine.
- **SRAM D** (0x0100_0000, 48 KB): Used by DMA controller and video engine.

## Peripheral Register Space (0x01C0_0000)

Key peripheral base addresses within the 1 MB register space:

| Address | Peripheral | FreeBSD Driver |
| --- | --- | --- |
| `0x01C0_0000` | SRAM Controller | - |
| `0x01C0_0C00` | DMA Controller | `a10_dmac` |
| `0x01C0_F000` | SD/MMC 0 (boot SD) | `aw_mmc` / `mmcsd` |
| `0x01C1_0000` | SD/MMC 1 | `aw_mmc` / `mmcsd` |
| `0x01C1_1000` | SD/MMC 2 | `aw_mmc` / `mmcsd` |
| `0x01C1_2000` | SD/MMC 3 | `aw_mmc` / `mmcsd` |
| `0x01C1_3000` | USB OTG | `musb` |
| `0x01C1_4000` | USB EHCI 0 | `ehci` |
| `0x01C1_4400` | USB OHCI 0 | `ohci` |
| `0x01C1_C000` | USB EHCI 1 | `ehci` |
| `0x01C1_C400` | USB OHCI 1 | `ohci` |
| `0x01C1_8000` | SATA (AHCI) | `ahci` |
| `0x01C0_A000` | EMAC | `emac` |
| `0x01C2_0000` | CCM (Clock Control) | `aw_ccung` |
| `0x01C2_0C00` | PIO (GPIO/Pinctrl) | `aw_gpio` |
| `0x01C2_1000` | Timer | `generic_timer` |
| `0x01C2_1400` | PWM | `pwm` |
| `0x01C2_2000` | IR 0 | `aw_cir` |
| `0x01C2_2400` | IR 1 | `aw_cir` |
| `0x01C2_2C00` | Audio Codec | `a10_codec` |
| `0x01C2_5000` | SPI 0 | `spibus` |
| `0x01C2_6000` | SPI 1 | `spibus` |
| `0x01C2_7000` | TWI 0 (I2C) | `iicbus` / `twsi` |
| `0x01C2_7400` | TWI 1 (I2C) | `iicbus` / `twsi` |
| `0x01C2_7800` | TWI 2 (I2C) | `iicbus` / `twsi` |
| `0x01C2_8000` | UART 0 | `uart` / `uart_ns8250` |
| `0x01C2_8400` | UART 1 | `uart` |
| `0x01C2_8800` | UART 2 | `uart` |
| `0x01C2_8C00` | UART 3-7 | `uart` |
| `0x01C0_3000` | NAND Controller | **Not supported in FreeBSD** |
| `0x01C2_0400` | Watchdog | `aw_wdog` |

## DRAM (0x4000_0000)

- Physical base address: `0x4000_0000`
- Maximum size: 2 GB (Cubieboard 1 has 1 GB)
- Cubieboard 1 effective range: `0x4000_0000` - `0x7FFF_FFFF`
- DDR3 timing parameters are board-specific and must be configured by the SPL during boot

## BROM (0xFFFF_0000)

- Boot ROM: 32 KB at `0xFFFF_0000` - `0xFFFF_7FFF`
- ARM reset vector points here (high vectors mode)
- Contains boot media detection, DRAM init stub, and FEL mode
- Read-only — burned into silicon at manufacturing

## References

- [Allwinner A10 User Manual](../reference/datasheets/README.md) — Full register documentation
- [BROM Details](../boot/brom-details.md) — Boot ROM operation
- [linux-sunxi A10 page](../reference/linux-sunxi-wiki/a10.md)
