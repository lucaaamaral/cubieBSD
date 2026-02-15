# Allwinner Boot Process

Source: https://linux-sunxi.org/Boot_Process

Note: This content was compiled from multiple sources as the original wiki page could not be automatically fetched.

---

## Overview

The Allwinner sunxi boot process involves multiple stages, each responsible for progressively more complex hardware initialization before handing off to the operating system kernel. The overall flow is:

```
BROM -> Boot0/SPL -> Boot1/U-Boot -> OS Kernel
```

## Boot Stages

### Stage 0: BROM (Boot ROM)

**Location:** On-chip ROM at 0xFFFF0000

The ARM Cortex-A8 (on A10) begins execution at the reset vector, which points to the BROM. The BROM performs:

1. **Minimal CPU initialization** — Sets up the ARM core mode, disables interrupts, and configures a minimal stack in SRAM.
2. **Clock initialization** — Configures the main oscillator (24 MHz) and a basic PLL configuration sufficient for SRAM and peripheral access.
3. **Boot media detection** — Probes boot media in priority order (see [brom.md](brom.md)):
   - SD card slot 0: reads sector 16 (8KB offset), checks for `eGON.BT0` magic
   - NAND flash
   - SPI NOR flash
   - Falls back to FEL mode if nothing valid is found
4. **Load and jump** — Copies the Boot0/SPL image from the selected boot medium into SRAM A1 and jumps to its entry point.

### Stage 1: Boot0 / SPL (Secondary Program Loader)

**Location on SD card:** Byte offset 8192 (8KB), sector 16
**Loaded to:** SRAM A1 (0x00000000 on A10)
**Max size:** Limited by SRAM size (approximately 24KB usable on A10 after stack/heap)

Boot0 (in Allwinner BSP terminology) or SPL (in U-Boot terminology) is the first stage of user-provided code. Its primary responsibilities are:

1. **DRAM controller initialization** — This is the critical task. The DRAM controller must be configured with the correct timing parameters for the specific DDR2 or DDR3 memory chips on the board. Parameters include:
   - Memory type (DDR2/DDR3)
   - Bus width (16-bit or 32-bit)
   - Density and geometry (rows, columns, banks)
   - Timing parameters (tCL, tRCD, tRP, tRC, tRAS, etc.)
   - Drive strength and ODT settings
2. **Clock reconfiguration** — Sets up the PLL for higher CPU frequencies and configures the DRAM PLL.
3. **Load next stage** — Reads Boot1/U-Boot from the boot medium into DRAM and jumps to it.

The SPL image begins with an eGON header (see [egon.md](egon.md)) so the BROM can validate it.

### Stage 2: Boot1 / U-Boot

**Location on SD card:** Immediately following the SPL (typically starting around 32KB–40KB offset)
**Loaded to:** DRAM (typically at 0x4A000000 on A10)

Boot1 (Allwinner BSP) or U-Boot proper is a full-featured bootloader running from DRAM. It provides:

1. **Full hardware initialization** — USB, Ethernet, display, SD/MMC, SATA
2. **Boot script processing** — Reads and executes `boot.scr` or `boot.cmd` from a FAT partition
3. **Kernel loading** — Loads the OS kernel, device tree, and optional initramfs/ramdisk into DRAM
4. **Boot command execution** — `bootz` (for zImage), `bootm` (for uImage), or `bootefi` (for UEFI)

### Stage 3: Operating System Kernel

**Loaded to:** DRAM (typically at 0x40008000 for Linux on A10)

The kernel takes over from U-Boot, initializes all hardware drivers, mounts the root filesystem, and starts userspace.

## eGON Header at Each Stage

Both Boot0/SPL and Boot1/U-Boot images carry an eGON header at their start. The BROM only validates the Boot0 header; the SPL validates the U-Boot header (if applicable).

```
Offset  Size  Description
0x00    4     Jump instruction (branch to code)
0x04    8     Magic: "eGON.BT0" (Boot0) or "eGON.BT1" (Boot1)
0x0C    4     Checksum (additive, over full image)
0x10    4     Image length in bytes
0x14    4     Header size
0x18    4     Header version stamp
0x1C    4     Return value / PUB header size
0x20    4     Boot media type / STAMP value
```

See [egon.md](egon.md) for full header details.

## Memory Layout During Boot (A10)

### During BROM (Stage 0)
```
0x00000000 - 0x0000BFFF  SRAM A1 (48KB) - available for Boot0
0x00010000 - 0x00013FFF  SRAM A2 (16KB)
0xFFFF0000 - 0xFFFF7FFF  BROM (32KB)
```

### During Boot0/SPL (Stage 1)
```
0x00000000 - 0x0000BFFF  SRAM A1 - Boot0/SPL code is running here
0x00010000 - 0x00013FFF  SRAM A2 - used for stack/heap
0x40000000 - 0x7FFFFFFF  DRAM (up to 2GB) - being initialized
```

### During U-Boot (Stage 2)
```
0x40000000                DRAM base
0x40008000                Typical kernel load address
0x41000000                Typical ramdisk load address
0x43000000                Typical DTB (device tree blob) load address
0x4A000000                U-Boot relocation address (typical)
0x4FE00000                U-Boot environment / stack (near top of RAM)
```

## Allwinner BSP Boot vs. Mainline U-Boot Boot

### Allwinner BSP Boot Chain

The Allwinner Board Support Package (BSP) uses a proprietary boot chain:

1. **BROM** loads **boot0.bin** (proprietary SPL) from sector 16
2. **boot0.bin** initializes DRAM and loads **boot1.bin** (proprietary bootloader, sometimes called "boot1" or a modified U-Boot)
3. **boot1.bin** loads the Linux kernel from a proprietary NAND partition or an `env.cfg` configuration
4. The proprietary boot chain uses Allwinner's custom partition format (MBR + proprietary table) on NAND

Characteristics:
- Closed-source Boot0 and Boot1 binaries
- Proprietary NAND partition format
- Proprietary `env.cfg` configuration
- Supports Android, Allwinner's Linux SDK

### Mainline U-Boot Boot Chain

The community-supported mainline U-Boot boot chain:

1. **BROM** loads **U-Boot SPL** (sunxi-spl.bin) from sector 16 — same mechanism, same eGON header
2. **U-Boot SPL** initializes DRAM using open-source DRAM driver code and loads **U-Boot proper** (u-boot.bin)
3. **U-Boot proper** uses standard U-Boot environment, boot scripts, and commands
4. Both SPL and U-Boot are combined into a single file: **u-boot-sunxi-with-spl.bin**

Characteristics:
- Fully open-source
- Standard U-Boot environment and scripting
- `boot.scr` / `extlinux.conf` for boot configuration
- Supports Linux, FreeBSD, and other operating systems
- For FreeBSD: U-Boot loads `ubldr` (the FreeBSD bootloader), which then loads the FreeBSD kernel

### Key Differences Summary

| Aspect            | Allwinner BSP              | Mainline U-Boot          |
|-------------------|----------------------------|--------------------------|
| Boot0/SPL         | Proprietary binary         | Open-source U-Boot SPL   |
| Boot1/Bootloader  | Proprietary                | U-Boot proper            |
| DRAM init         | Closed-source binary blob  | Open-source driver        |
| NAND support      | Proprietary format         | Standard MTD / UBI        |
| Config format     | env.cfg (proprietary)      | boot.scr / extlinux.conf  |
| Combined image    | Separate boot0 + boot1     | u-boot-sunxi-with-spl.bin |
| OS support        | Android, Allwinner Linux   | Linux, FreeBSD, etc.      |

## Boot Flow Diagram

```
                    +--------+
                    | BROM   |
                    | 0xFFFF |
                    | 0000   |
                    +---+----+
                        |
            +-----------+-----------+
            |                       |
     Valid boot media?         No valid media
            |                       |
            v                       v
    +-------+-------+        +-----+-----+
    | Boot0 / SPL   |        | FEL Mode  |
    | (SRAM, 8KB    |        | USB boot  |
    |  offset on SD)|        +-----------+
    +-------+-------+
            |
            | Init DRAM
            v
    +-------+-------+
    | U-Boot proper |
    | (DRAM)        |
    +-------+-------+
            |
            | Load kernel + DTB
            v
    +-------+-------+
    | OS Kernel     |
    | (DRAM)        |
    +---------------+
```
