# FEL Mode

Source: https://linux-sunxi.org/FEL

Note: This content was compiled from multiple sources as the original wiki page could not be automatically fetched.

---

## Overview

FEL is a low-level USB-based protocol implemented in the Allwinner BROM (Boot ROM) that allows a host computer to read and write memory on the SoC, upload code, and execute it. The exact meaning of "FEL" is debated — it may stand for "Firmware Exchange Layer" or a similar internal Allwinner designation. Regardless of the acronym's origin, FEL mode is an essential tool for:

- Initial board bringup and development
- Recovery when boot media is corrupted or missing
- Flashing NAND or SPI NOR without a working bootloader
- Testing bootloader builds without writing to SD card

## Entering FEL Mode

### Automatic Entry

The BROM enters FEL mode automatically when **no valid boot media** is found. This happens when:

- No SD card is inserted, and NAND/SPI flash are empty or contain invalid images
- The SD card does not have a valid `eGON.BT0` header at the expected offset (sector 16 / 8KB)

### FEL Button

Many Allwinner development boards have a dedicated FEL button (active-low). Holding this button during power-on forces the BROM into FEL mode regardless of boot media status.

On the **Cubieboard**, the FEL button is located near the micro-USB connector. It is active-low — hold it pressed, apply power, then release after 1–2 seconds.

### Special SD Card Content

You can create an SD card that forces FEL mode by writing a small FEL-triggering image to sector 16:

```sh
# Using sunxi-tools:
dd if=/dev/zero of=fel-sdcard.bin bs=1024 count=1
# Ensure the first few bytes do NOT contain "eGON.BT0"
dd if=fel-sdcard.bin of=/dev/sdX bs=1024 seek=8
```

Alternatively, the `sunxi-fel` repository includes helper scripts and images for this purpose.

### Removing Boot Media

Simply removing the SD card (and having no NAND/SPI content) will cause FEL mode entry.

## USB Protocol

FEL uses a **proprietary Allwinner protocol** over USB bulk transfers. It is **not** standard USB DFU (Device Firmware Upgrade).

### USB Identification

| Field     | Value      |
|-----------|------------|
| Vendor ID | 0x1f3a     |
| Product ID| 0xefe8     |
| Device    | Allwinner sunxi FEL device |

When a board is in FEL mode, it will appear as this USB device on the host:

```sh
# Linux
lsusb | grep 1f3a
# Expected output:
# Bus 001 Device 042: ID 1f3a:efe8 Onda (Unisoc) USB Device

# FreeBSD
usbconfig list | grep 1f3a

# macOS
system_profiler SPUSBDataType | grep -A5 "Vendor ID: 0x1f3a"
```

### Protocol Details

The FEL protocol operates over USB bulk endpoints and supports these basic operations:

1. **FEL version request** — Returns SoC identification, SRAM size, etc.
2. **Memory read** — Read arbitrary bytes from a physical address
3. **Memory write** — Write arbitrary bytes to a physical address
4. **Execute** — Jump to and execute code at a given address

All operations use simple request/response packets. The protocol has been fully reverse-engineered by the sunxi community.

## sunxi-fel Tool

`sunxi-fel` is the primary host-side tool for communicating with a device in FEL mode. It is part of the [sunxi-tools](https://github.com/linux-sunxi/sunxi-tools) package.

### Installation

```sh
# From source:
git clone https://github.com/linux-sunxi/sunxi-tools.git
cd sunxi-tools
make
sudo make install

# On Debian/Ubuntu:
sudo apt install sunxi-tools

# On FreeBSD:
pkg install sunxi-tools
# or from ports:
cd /usr/ports/sysutils/sunxi-tools && make install
```

### Common Commands

#### Check SoC Version

```sh
sunxi-fel ver
```

Output example:
```
AWUSBFEX soc=00001623(A10) 00000001 ver=0001 44:08 scratchpad=0x00007e00 00000000 00000000
```

This confirms the SoC type (A10 = 0x1623), version, and SRAM scratchpad address.

#### Upload and Boot U-Boot

The most common use case: boot a board directly from USB without any SD card:

```sh
sunxi-fel uboot u-boot-sunxi-with-spl.bin
```

This command:
1. Uploads the SPL portion to SRAM
2. Executes the SPL, which initializes DRAM
3. Uploads U-Boot proper to DRAM
4. Executes U-Boot

#### Read Memory

```sh
# Read 256 bytes from address 0x00000000
sunxi-fel read 0x00000000 256 output.bin

# Read BROM (32KB at 0xFFFF0000)
sunxi-fel read 0xFFFF0000 32768 brom.bin
```

#### Write Memory

```sh
# Write a binary to SRAM at address 0x00000000
sunxi-fel write 0x00000000 payload.bin
```

#### Execute Code at Address

```sh
# Execute code at address 0x00000000
sunxi-fel exec 0x00000000
```

#### Upload SPL and Execute

```sh
# Upload SPL to SRAM and execute it (initializes DRAM)
sunxi-fel spl sunxi-spl.bin
```

After SPL execution completes, you can write to DRAM addresses:

```sh
sunxi-fel spl sunxi-spl.bin
sunxi-fel write 0x4A000000 u-boot.bin
sunxi-fel exec 0x4A000000
```

#### Combined Boot with Kernel

```sh
sunxi-fel uboot u-boot-sunxi-with-spl.bin \
    write 0x42000000 zImage \
    write 0x43000000 sun4i-a10-cubieboard.dtb
```

#### Read SoC SID (Security ID)

```sh
sunxi-fel sid
```

### Advanced Options

```
sunxi-fel [options] command [args...]

Options:
  -v, --verbose        Verbose output
  -p, --progress       Show progress bar during transfers
  -d, --dev N          Use USB bus/device number

Commands:
  ver                  Show SoC version info
  sid                  Read SoC security ID
  spl FILE             Upload and execute SPL
  uboot FILE           Upload SPL + U-Boot and run
  read ADDR LENGTH FILE   Read memory to file
  write ADDR FILE      Write file to memory
  exec ADDR            Execute code at address
  reset64 ADDR         Reset and execute in AArch64 mode (64-bit SoCs)
  readl ADDR           Read 32-bit word
  writel ADDR VALUE    Write 32-bit word
  hexdump ADDR LENGTH  Hex dump memory
  clear ADDR LENGTH    Clear (zero) memory
```

## Use Cases

### Initial Board Bringup

When developing support for a new Allwinner board, FEL mode allows testing bootloader code without needing a working SD card boot chain:

```sh
# Test a new SPL build:
sunxi-fel spl sunxi-spl.bin

# If SPL works (DRAM initializes), test U-Boot:
sunxi-fel uboot u-boot-sunxi-with-spl.bin
```

### Recovery

If the SD card bootloader is corrupted, FEL provides a way to boot the board and re-flash:

1. Enter FEL mode (remove SD card or hold FEL button)
2. Boot U-Boot via FEL
3. From U-Boot, write a new bootloader to SD card or NAND

### NAND Flashing

```sh
# Boot into U-Boot via FEL
sunxi-fel uboot u-boot-sunxi-with-spl.bin

# Then from U-Boot console, flash NAND:
# nand erase.chip
# nand write <address> 0 <size>
```

### Reading BROM

Dumping the BROM is useful for reverse engineering:

```sh
sunxi-fel read 0xFFFF0000 32768 brom_a10.bin
hexdump -C brom_a10.bin | head
```

## USB Permissions

### Linux udev Rules

To use `sunxi-fel` without root on Linux, add a udev rule:

```sh
# /etc/udev/rules.d/99-sunxi-fel.rules
SUBSYSTEM=="usb", ATTR{idVendor}=="1f3a", ATTR{idProduct}=="efe8", MODE="0666", GROUP="plugdev"
```

Then reload:
```sh
sudo udevadm control --reload-rules
sudo udevadm trigger
```

### FreeBSD

On FreeBSD, the `sunxi-fel` tool typically needs to access the USB device via libusb. You may need to ensure the device is not claimed by another driver:

```sh
# Check if device is attached
usbconfig list
```

### macOS

On macOS, `sunxi-fel` may need a codeless kernel extension or a libusb workaround to access the device. Homebrew or MacPorts builds of sunxi-tools typically handle this.

## Troubleshooting

- **"ERROR: Allwinner USB FEL device not found!"** — Verify the board is in FEL mode and the USB cable is connected. Try `lsusb` to check for VID:PID 1f3a:efe8.
- **"usb_bulk_send error"** — May indicate a bad USB cable or insufficient power. Use a short, high-quality cable. Ensure adequate power supply to the board.
- **SPL upload succeeds but U-Boot fails** — DRAM may not be initialized correctly. Check DRAM parameters in the SPL configuration.
- **Timeout errors** — Some operations (especially SPL execution) take time. The `sunxi-fel` tool has built-in timeouts that usually suffice, but very slow DRAM initialization on some boards may cause issues.
