# NAND Flash on Allwinner Platforms

Source: https://linux-sunxi.org/NAND

Note: This content was compiled from multiple sources as the original wiki page could not be automatically fetched.

---

## Overview

Allwinner SoCs include an on-chip NAND flash controller used in many tablets, set-top boxes, and development boards (including the Cubieboard with its 4GB on-board NAND). However, Allwinner's NAND implementation uses a **proprietary controller interface and partition format** that is largely incompatible with standard Linux/FreeBSD NAND subsystems.

## Hardware

### NAND Controller Specifications

| Feature                | Specification                           |
|------------------------|-----------------------------------------|
| Bus Width              | 8-bit                                   |
| Chip Enables           | 8 (CE0–CE7)                             |
| Ready/Busy Signals     | 2 (R/B0, R/B1)                          |
| ECC                    | Hardware BCH ECC (configurable strength)|
| DMA                    | Supported                               |
| Register Base (A10)    | 0x01C03000                              |

### Supported NAND Types

The Allwinner NAND controller supports:

- SLC NAND (single-level cell)
- MLC NAND (multi-level cell)
- Various page sizes: 2KB, 4KB, 8KB, 16KB
- Various block sizes: 128KB, 256KB, 512KB, 1MB+

### Common NAND Chips Found on Boards

| Board       | NAND Chip          | Capacity | Page Size | Block Size |
|-------------|--------------------|----------|-----------|------------|
| Cubieboard  | Various (Samsung, Hynix, Micron) | 4GB | 8KB | 1MB–2MB |

## Allwinner Proprietary NAND Format

### Partition Table

Allwinner does **not** use standard GPT or MBR partition tables on NAND. Instead, they use a proprietary partition table format:

- The partition table is stored at a fixed offset in the NAND
- It defines named partitions like `bootloader`, `env`, `boot`, `system`, `data`, `UDISK`, etc.
- The partition layout is defined in `sys_partition.fex` in the Allwinner SDK
- The format includes wear-leveling metadata and bad block management information

### Typical Allwinner NAND Partition Layout

```
Partition       Offset      Size        Description
boot0           0x000000    1MB         First-stage bootloader (Boot0)
boot1           0x100000    3MB         Second-stage bootloader (Boot1/U-Boot)
env             0x400000    1MB         Bootloader environment
boot            0x500000    16MB        Kernel and device tree
system          0x1500000   512MB       Root filesystem (Android system)
data            varies      variable    User data
UDISK           varies      remaining   Mass storage (appears as USB drive)
```

(Exact layout varies by device and firmware version.)

### Wear Leveling and Bad Block Management

Allwinner's proprietary NAND software includes:

- **FTL (Flash Translation Layer):** Proprietary implementation for wear leveling
- **Bad block management:** Handles factory-marked and runtime bad blocks
- **ECC:** Hardware BCH ECC with configurable strength per page
- This is all handled in the Allwinner proprietary Boot0 and kernel driver code

## NAND Tools (sunxi community)

The sunxi community has developed several tools for working with Allwinner NAND:

### nand-part

Reads and writes the Allwinner proprietary partition table:

```sh
# Read NAND partition table
nand-part /dev/nand

# Example output:
# partition  1: class =         DISK, name =   bootloader, partition start = 32768, partition size = 131072
# partition  2: class =         DISK, name =          env, partition start = 163840, partition size = 32768
# partition  3: class =         DISK, name =         boot, partition start = 196608, partition size = 524288
# ...
```

### nand-read / nand-write

Raw read/write access to NAND pages:

```sh
# Read raw NAND data
nand-read /dev/nand output.bin offset length

# Write raw data to NAND
nand-write /dev/nand input.bin offset
```

### PhoenixSuit / LiveSuit

Allwinner's official Windows/Linux tools for flashing complete firmware images to NAND:

- **PhoenixSuit** — Windows tool for NAND flashing via USB (FEL mode)
- **LiveSuit** — Linux version (often unreliable on modern distributions)
- Uses Allwinner's proprietary `.img` firmware format
- Flashes the entire NAND including partition table, bootloader, and all partitions

## Mainline Linux NAND Support

### sun4i-a10-nand Driver

Mainline Linux includes a NAND driver for the A10 NAND controller:

- **Driver:** `sunxi_nand` / `sun4i-a10-nand`
- **Subsystem:** MTD (Memory Technology Device)
- **Status:** Functional but **incompatible with Allwinner's proprietary format**

### Incompatibility Warning

**Using the mainline Linux NAND driver will make any existing Allwinner NAND content unreadable.** The two systems are incompatible because:

1. **Different ECC layout:** Allwinner's proprietary format places ECC data differently than the mainline driver expects
2. **Different bad block markers:** Allwinner uses non-standard bad block marker positions
3. **Different partition format:** Mainline Linux uses standard MTD partitions (defined in device tree), not Allwinner's proprietary partition table
4. **Different FTL:** Allwinner's proprietary FTL is not open-source and cannot be used with the mainline driver

If you write to NAND using the mainline driver, you will need to re-flash the NAND from scratch (using FEL + PhoenixSuit or similar) to restore Allwinner firmware.

### Using Mainline NAND (if you choose to)

If you do not need to preserve the existing NAND content:

```
# Device tree node for A10 NAND (in sun4i-a10.dtsi):
nfc: nand-controller@1c03000 {
    compatible = "allwinner,sun4i-a10-nand";
    reg = <0x01c03000 0x1000>;
    interrupts = <37>;
    clocks = <&ccu CLK_AHB_NAND>, <&ccu CLK_NAND>;
    clock-names = "ahb", "mod";
    dmas = <&dma SUN4I_DMA_DEDICATED 3>;
    dma-names = "rxtx";
    #address-cells = <1>;
    #size-cells = <0>;
    status = "disabled";
};
```

To use:
1. Enable the NAND node in the board device tree
2. Define partitions via `partition@` subnodes or ofpart
3. The NAND will appear as `/dev/mtd0`, `/dev/mtd1`, etc.
4. Use UBI/UBIFS for wear leveling on top of MTD

### UBI/UBIFS on Mainline

```sh
# Format MTD partition for UBI
ubiformat /dev/mtd0

# Attach UBI
ubiattach -m 0

# Create UBI volume
ubimkvol /dev/ubi0 -N rootfs -m

# Mount UBIFS
mount -t ubifs ubi0:rootfs /mnt
```

## BROM NAND Boot Issues

### Large-Page NAND Compatibility

Early A10 silicon revisions have BROM bugs when booting from NAND devices with large page sizes (8KB or larger). The BROM may:

- Fail to correctly read the Boot0 image
- Misinterpret the NAND geometry
- Produce ECC errors on valid data

Workarounds include:
- Using NAND chips with smaller page sizes (2KB or 4KB)
- Using SD card boot instead of NAND boot
- Using specific NAND chips known to work with the A10 BROM

### NAND Boot0 Layout

When the BROM boots from NAND:

1. Boot0 is stored in a specific region of the NAND (typically the first few blocks)
2. The BROM reads Boot0 using hardware ECC
3. Multiple copies of Boot0 may be stored across different blocks for redundancy
4. The BROM uses a fixed algorithm to locate the valid Boot0 copy

## FreeBSD NAND Support

**FreeBSD does NOT support NAND flash on Allwinner platforms.**

There is no FreeBSD driver for the Allwinner NAND controller. This means:

- The on-board NAND on devices like the Cubieboard is completely inaccessible from FreeBSD
- FreeBSD must boot from SD card or USB storage
- SATA is the recommended storage option for FreeBSD on Cubieboard (via the A10's built-in SATA controller)

## Recommendations

### For FreeBSD / cubieBSD

Since FreeBSD has no NAND support, the recommended storage configuration is:

1. **Boot medium:** microSD card (contains U-Boot + boot partition)
2. **Root filesystem:** microSD card or SATA hard drive/SSD
3. **Do not rely on NAND** — it is inaccessible from FreeBSD

### For Linux Users

- If preserving the original Allwinner firmware: avoid touching NAND with mainline drivers
- If starting fresh: use mainline NAND driver with UBI/UBIFS for wear leveling
- For reliability: prefer SD card or SATA over NAND

### General

- NAND flash has a limited write lifetime (typically 1,000–100,000 P/E cycles depending on SLC/MLC)
- Always use wear leveling (Allwinner FTL or UBI) to extend NAND lifetime
- Keep backups — NAND can develop bad blocks over time
