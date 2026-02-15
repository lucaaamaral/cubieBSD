# sunxi-tools for NAND

The sunxi-tools project provides utilities for working with Allwinner SoCs,
including tools for NAND flash operations.

## Repository

- **URL:** https://github.com/linux-sunxi/sunxi-tools
- **License:** GPLv2+
- **Platform:** Primarily Linux; some tools work on macOS and FreeBSD

## Installation

**Linux (Debian/Ubuntu):**

```sh
sudo apt-get install sunxi-tools
```

**From source:**

```sh
git clone https://github.com/linux-sunxi/sunxi-tools.git
cd sunxi-tools
make
sudo make install
```

**macOS (Homebrew):**

```sh
brew install sunxi-tools
```

## NAND-Related Tools

### nand-part

Read and write Allwinner proprietary NAND partition tables.

**Show current partitions:**

```sh
nand-part /dev/nand
```

This displays the Allwinner-format partition table stored on the NAND, showing
partition names, offsets, and sizes. Output example:

```
partition  1: name=bootloader  start=  32768  size= 131072
partition  2: name=env          start= 163840  size=  32768
partition  3: name=boot         start= 196608  size= 131072
partition  4: name=system       start= 327680  size=2621440
partition  5: name=data         start=2949120  size=5242880
```

**Modify partition layout:**

`nand-part` can also write modified partition tables, but this is destructive
and should only be done with a full understanding of the consequences.

> **WARNING:** Modifying the NAND partition table may make the factory
> installation unbootable. Back up NAND contents before making changes.

### sunxi-fel

While primarily used for USB boot recovery (see
[FEL Recovery](../bringup/troubleshooting/fel-recovery.md)), `sunxi-fel` can
also be used to boot a temporary Linux system for NAND operations:

```sh
# Upload and boot a Linux kernel via FEL for NAND access
sunxi-fel uboot u-boot-sunxi-with-spl.bin \
  write 0x42000000 zImage \
  write 0x43000000 sun4i-a10-cubieboard.dtb \
  write 0x43100000 initramfs.cpio.gz
```

This boots a temporary Linux system entirely from DRAM (uploaded over USB),
which can then access the NAND using Linux's `sun4i-a10-nand` driver. This is
useful for:

- Backing up NAND contents before experiments
- Restoring factory NAND images
- Examining NAND health and bad block status

### nand-read / nand-write

Low-level NAND access utilities (available in some versions of sunxi-tools or
as separate scripts):

- Read raw NAND pages including OOB data
- Write raw data to NAND
- Useful for forensic examination of NAND contents

> **Note:** These tools require Linux with the `sun4i-a10-nand` MTD driver
> loaded. They do not work on FreeBSD due to the lack of a NAND driver.

### phoenix_info

Extract information from Allwinner Phoenix firmware images (`.img` files used
by PhoenixSuit/LiveSuit):

```sh
phoenix_info firmware.img
```

This displays metadata about the firmware image, including:

- Firmware version
- Target platform
- Partition layout
- Component checksums

Useful for understanding what was originally flashed to the NAND at the factory.

## Limitations on FreeBSD

These tools are primarily designed for Linux. Their usefulness on FreeBSD is
limited:

| Tool | Works on FreeBSD? | Notes |
|------|-------------------|-------|
| sunxi-fel | Yes (with libusb) | USB-based, no kernel driver needed |
| nand-part | No | Requires Linux NAND device (/dev/nand) |
| nand-read/write | No | Requires Linux MTD subsystem |
| phoenix_info | Yes | Userspace tool, no kernel dependencies |

Only `sunxi-fel` and `phoenix_info` are usable directly on FreeBSD. For NAND
operations, boot a temporary Linux system (via FEL or from SD card) and use
the tools there.

## Useful Scenarios

Even though FreeBSD cannot access the NAND directly, these tools are useful
for:

- **Examining factory NAND content** -- boot Linux temporarily to read and
  back up the factory installation before any experiments.
- **Backing up NAND before experiments** -- if you plan to modify the NAND
  (from Linux), take a full backup first.
- **Understanding the partition layout** -- knowing what the factory put on
  the NAND helps understand the board's original configuration.
- **FEL recovery** -- `sunxi-fel` is essential for recovering a board that
  will not boot from SD card (see
  [FEL Recovery](../bringup/troubleshooting/fel-recovery.md)).
