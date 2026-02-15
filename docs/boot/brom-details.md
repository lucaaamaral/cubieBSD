# Allwinner A10 Boot ROM (BROM)

The Boot ROM is a small program permanently burned into the Allwinner A10
silicon during manufacturing. It is the very first code that executes
after power-on reset and is responsible for finding and loading the
next boot stage.

## Key Properties

| Property         | Value                                   |
|------------------|-----------------------------------------|
| Physical address | 0xFFFF0000                              |
| Size             | 32KB (0x8000 bytes)                     |
| Type             | Mask ROM -- cannot be modified          |
| ARM mode         | High vectors (reset vector at 0xFFFF0000)|
| SoC              | Allwinner A10 (sun4i)                   |

## BROM Variants

There are two variants of the Allwinner BROM:

- **NBROM** (Normal Boot ROM) -- Standard boot flow used on production
  Cubieboard hardware. Checks for eGON.BT0 header magic and additive
  checksum.

- **SBROM** (Secure Boot ROM) -- Found on some Allwinner SoCs with
  TrustZone support. Checks for TOC0 header format with cryptographic
  signature verification. The Cubieboard A10 uses NBROM.

## Boot Media Priority

On power-on reset, the BROM probes for bootable media in the following
order:

```
1. BSP Pin Check
   |
   +-- BSP pin active LOW?
   |       |
   |       +-- YES --> Enter FEL mode immediately
   |       |
   |       +-- NO  --> Continue to step 2
   |
2. SD Card Slot 0 (MMC0)
   |
   +-- Read sector 16 (8KB byte offset)
   +-- Check for eGON.BT0 magic at offset +4
   +-- Validate additive checksum
   |       |
   |       +-- VALID   --> Load SPL to SRAM A1, execute
   |       |
   |       +-- INVALID --> Continue to step 3
   |
3. NAND Flash
   |
   +-- Check page 0 of NAND for eGON header
   |       |
   |       +-- VALID   --> Load SPL to SRAM A1, execute
   |       |
   |       +-- INVALID --> Continue to step 4
   |
4. FEL Mode (fallback)
   |
   +-- Enable USB OTG controller
   +-- Present as USB device VID:PID 1f3a:efe8
   +-- Wait for host commands via sunxi-fel protocol
```

### BSP Pin (FEL Button)

The BSP pin provides a hardware override to force FEL mode entry. On the
Cubieboard, this is exposed as the "FEL" button near the micro-USB OTG
connector. When held low during power-on, the BROM skips all boot media
checks and enters FEL mode directly.

### SD Card Check

The BROM initializes the MMC0 controller with conservative clock settings
and reads 512 bytes starting at sector 16 (byte offset 8192 = 0x2000).
It checks:

1. **Magic bytes** at offset +4: must be `eGON.BT0` (8 bytes:
   `65 47 4F 4E 2E 42 54 30`)
2. **Checksum**: additive sum of all 32-bit words in the image (with the
   checksum field itself set to zero during calculation)
3. **Length field**: must be reasonable (fits in SRAM)

If all checks pass, the BROM reads the full SPL image (up to the length
specified in the header) into SRAM A1 starting at address 0x00000000
and branches to the entry point.

### NAND Flash Check

If no valid SD card image is found, the BROM checks NAND flash for the
same eGON.BT0 header at the beginning of the NAND device. The Cubieboard 1
has 4 GB onboard NAND that ships with a factory Android/Linux installation.
If a valid eGON header is present on the NAND (e.g., from the factory
boot0), the BROM loads that image. In practice, when an SD card with a
valid SPL is inserted, the SD card takes priority and the NAND check is
never reached.

### FEL Mode Fallback

If no valid boot media is found at all, the BROM enables the USB OTG
controller and enters FEL mode. The board appears as a USB device with:

- **Vendor ID**: 0x1f3a (Allwinner Technology)
- **Product ID**: 0xefe8

A host computer can then communicate with the board using the `sunxi-fel`
tool to upload code, read/write memory, and execute programs.

See [fel-mode-recovery.md](fel-mode-recovery.md) for FEL usage details.

## Memory Map at BROM Stage

```
0x00000000 +------------------+
           |    SRAM A1       |  32KB -- SPL loaded here by BROM
           |                  |
0x00008000 +------------------+
           |    SRAM A2       |  16KB
           |                  |
0x0000C000 +------------------+
           |      ...         |
           |                  |
0x01C00000 +------------------+
           |  SoC Peripherals |  Memory-mapped I/O registers
           |  (CCM, PIO, etc) |
           |                  |
0x40000000 +------------------+
           |     DRAM         |  NOT available yet (not initialized)
           |                  |
           |                  |
0xFFFF0000 +------------------+
           |     BROM         |  32KB mask ROM
           |  Reset vector    |  ARM fetches first instruction here
0xFFFF8000 +------------------+
```

## What BROM Initializes

The BROM performs minimal hardware initialization:

- CPU clock at a safe default frequency
- MMC0 controller (for SD card access)
- Basic GPIO for boot media detection
- USB OTG controller (only if entering FEL mode)
- SRAM controller (SRAM A1 and A2 mapping)

The BROM does **not** initialize:

- DRAM controller (this is the SPL's job)
- PLL clocks to full speed
- PMIC / voltage regulators
- UART (no serial output from BROM)
- Display controllers
- Network controllers

## Implications for cubieBSD

Since the BROM is burned into silicon and cannot be modified:

- The SD card layout with SPL at sector 16 is a hard requirement
- The eGON.BT0 header format must be followed exactly
- FEL mode is always available as a recovery path
- The 32KB SRAM A1 size limit constrains SPL size
- No serial output is available until the SPL or U-Boot initializes UART

## References

- [boot-chain-overview.md](boot-chain-overview.md) -- Full boot chain
- [egon-header-format.md](egon-header-format.md) -- eGON header structure
- [sd-card-layout.md](sd-card-layout.md) -- SD card sector layout
- [fel-mode-recovery.md](fel-mode-recovery.md) -- FEL mode recovery
- [linux-sunxi wiki: BROM](https://linux-sunxi.org/BROM)
