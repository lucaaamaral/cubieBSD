# Allwinner Boot ROM (BROM)

Source: https://linux-sunxi.org/BROM

Note: This content was compiled from multiple sources as the original wiki page could not be automatically fetched.

---

## Overview

The Boot ROM (BROM) is a 32KB on-chip, mask-programmed ROM present in all Allwinner SoCs (A10, A13, A20, A31, H3, etc.). It resides at physical address **0xFFFF0000** and is the very first code executed after the SoC comes out of reset. Because it is mask ROM, it cannot be modified or updated in the field.

The BROM is responsible for:

1. Minimal hardware initialization (clock setup, stack pointer)
2. Detecting valid boot media
3. Loading the first-stage bootloader (Boot0 / SPL) into SRAM
4. Entering FEL mode if no valid boot media is found

## BROM Variants

There are two BROM variants found across Allwinner SoC generations:

### NBROM (Normal Boot ROM)

- Used on older SoCs (A10, A13, A20, A31)
- Does not support secure boot
- Directly searches for eGON.BT0 headers on boot media

### SBROM (Secure Boot ROM)

- Used on newer SoCs (A64, H5, H6, and later)
- Supports both secure boot (TOC0 header) and non-secure boot (eGON.BT0 header)
- When secure boot is enabled via eFuses, only signed images with TOC0 headers are accepted
- When secure boot is not enabled, falls back to eGON.BT0 behavior similar to NBROM

## Boot Media Priority

When the SoC resets, the BROM probes boot media in a fixed priority order. If a valid boot image is not found on one medium, it moves to the next. The exact order varies slightly between SoC generations, but for the A10 (sun4i) and related SoCs:

1. **BSP pin check** — Certain strap pins or internal registers may direct the boot source. On most consumer boards this has no effect.
2. **SD card slot 0 (MMC0)** — The BROM reads **sector 16** (byte offset 8KB = 0x2000) of the SD card and checks for the `eGON.BT0` magic string. If found and the checksum is valid, the image is loaded into SRAM and executed.
3. **NAND Flash** — The BROM checks the on-board NAND controller for a valid Boot0 image at a known offset.
4. **SPI NOR Flash** — On SoCs that support it (A13, some A20 boards), SPI flash is probed.
5. **FEL mode** — If none of the above yields a valid boot image, the BROM enters FEL mode, exposing a USB interface for host-driven boot and debug.

### SD Card Boot Details (A10)

- The BROM reads from **byte offset 8192 (8KB)**, which is **sector 16** at 512 bytes/sector
- It expects to find the 8-byte magic string `eGON.BT0` at the beginning of the data
- After verifying the magic, it checks the additive checksum over the declared image length
- If valid, the image (Boot0 / SPL) is copied into SRAM A1 (typically at 0x00000000) and execution jumps there
- The maximum Boot0/SPL size is limited by the available SRAM (e.g., 32KB on A10 minus overhead)

## FEL Mode

FEL is the fallback USB-based boot and debug mode. When the BROM enters FEL mode:

- The USB OTG controller is initialized
- The SoC enumerates as a USB device with **VID:PID 1f3a:efe8**
- A host tool (such as `sunxi-fel`) can communicate with the BROM to:
  - Read and write arbitrary memory addresses
  - Upload code into SRAM and execute it
  - Upload a full bootloader (SPL + U-Boot)

FEL mode can also be entered deliberately by:

- Holding the FEL button (active-low) during power-on
- Inserting an SD card with a special "FEL" marker at sector 16
- Removing all boot media

See [fel.md](fel.md) for full details on FEL mode.

## Memory Map During BROM Execution

| Address Range         | Description                          |
|-----------------------|--------------------------------------|
| 0x00000000–0x0000BFFF | SRAM A1 (48KB on A10, used for SPL) |
| 0x00010000–0x00013FFF | SRAM A2 (16KB)                       |
| 0xFFFF0000–0xFFFF7FFF | BROM (32KB, read-only)               |

On the A10, the ARM reset vector is at 0xFFFF0000, which maps to the start of the BROM.

## SoC-Specific Variations

| SoC  | sun-id | BROM Type | SRAM A1 Size | SD Boot Offset |
|------|--------|-----------|--------------|----------------|
| A10  | sun4i  | NBROM     | 48KB         | 8KB (sector 16) |
| A13  | sun5i  | NBROM     | 48KB         | 8KB (sector 16) |
| A20  | sun7i  | NBROM     | 48KB         | 8KB (sector 16) |
| A31  | sun6i  | NBROM     | 32KB         | 8KB (sector 16) |
| H3   | sun8i  | NBROM     | 32KB         | 8KB or 128KB   |
| A64  | sun50i | SBROM     | 32KB         | 8KB or 128KB   |

## Technical Notes

- The BROM cannot be updated or patched. Any bugs in the BROM are permanent for that SoC revision.
- Early A10 silicon revisions had BROM bugs related to NAND boot with certain large-page NAND devices.
- The BROM sets up a minimal stack in SRAM before jumping to Boot0.
- On SoCs with TrustZone support, the SBROM may initialize the ARM into secure mode.
- The BROM source code is not publicly available from Allwinner; its behavior has been reverse-engineered by the sunxi community.
