# Troubleshooting: FEL Recovery

## Symptom

The board will not boot from the SD card at all. No serial output appears,
or the board is in an unknown state. You need an alternative method to bring
the board back to a working state.

## Background

The Allwinner A10 boot ROM (BROM) has a built-in recovery mode called **FEL**.
When the BROM cannot find a valid bootable image on any storage device (SD card,
NAND, SPI flash), it falls back to FEL mode. In FEL mode, the BROM exposes a
USB device that allows a host computer to upload and execute code over USB.

FEL mode is identified by the USB device ID **1f3a:efe8**.

## Prerequisites

- A host computer (Linux preferred; macOS and FreeBSD possible with extra setup)
- A micro-USB cable connected to the Cubieboard's **OTG port** (the micro-USB
  connector, NOT the barrel jack)
- `sunxi-tools` installed on the host (provides `sunxi-fel`)

## Recovery Steps

### Step 1: Enter FEL Mode

1. **Remove the SD card** from the Cubieboard.
2. **Connect the micro-USB OTG port** to the host computer using a micro-USB
   data cable (not a charge-only cable).
3. **Connect the serial adapter** (optional but recommended for monitoring).
4. **Power on the board.** Without an SD card, the BROM will fail to find a
   bootable image and enter FEL mode automatically.

> **Note:** If NAND contains a bootable image, the BROM may boot from NAND
> instead of entering FEL. In that case, hold the **FEL button** (if present
> on your board) while powering on, or short the appropriate pins. On the
> original Cubieboard, there is no dedicated FEL button -- removing the SD
> card and having a non-bootable NAND is usually sufficient.

### Step 2: Verify FEL Device on Host

**Linux:**

```sh
lsusb | grep 1f3a:efe8
```

Expected output:

```
Bus 001 Device 042: ID 1f3a:efe8 Allwinner Technology sunxi SoC OTG connector in FEL/flashing mode
```

**macOS:**

```sh
system_profiler SPUSBDataType | grep -A5 -i sunxi
```

**FreeBSD:**

```sh
usbconfig list | grep 1f3a
```

If the device does not appear:

- Try a different micro-USB cable (some are charge-only with no data lines).
- Try a different USB port on the host.
- Ensure the board is powered (check power LED).

### Step 3: Install sunxi-tools

**Linux (Debian/Ubuntu):**

```sh
sudo apt-get install sunxi-tools
```

**Linux (from source):**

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

### Step 4: Verify FEL Communication

```sh
sunxi-fel ver
```

Expected output:

```
AWUSBFEX sance=0x1623 0x00000001 ver=0x0001 44 08 scratchpad=0x00007e00 00000000 00000000
```

This confirms the host can communicate with the BROM over FEL.

### Step 5: Upload U-Boot via FEL

Upload U-Boot directly into DRAM and execute it:

```sh
sunxi-fel uboot u-boot-sunxi-with-spl.bin
```

This command:

1. Uploads the SPL portion and executes it (initializes DRAM).
2. Uploads U-Boot proper into DRAM.
3. Starts U-Boot.

If you have the serial console connected, you should see U-Boot output:

```
U-Boot SPL 2025.10 (...)
DRAM: 1024 MiB
...
U-Boot 2025.10 (...)
=>
```

### Step 6: Reflash the SD Card

Now that U-Boot is running (from DRAM, not from SD card), you can use the
U-Boot shell to verify the board is functional. The next step is to fix the
SD card:

1. Power off the board.
2. On the host computer, re-flash the SD card with a known-good image:

```sh
# Write the complete cubieBSD image
dd if=cubiebsd.img of=/dev/sdX bs=1M status=progress
sync
```

3. Insert the SD card into the Cubieboard.
4. Power on and verify normal boot via the serial console.

## Additional FEL Capabilities

`sunxi-fel` can do more than just upload U-Boot:

```sh
# Read SoC information
sunxi-fel sid

# Read/write arbitrary memory
sunxi-fel read 0x40000000 0x1000 dram_dump.bin
sunxi-fel write 0x40000000 payload.bin

# Execute code at an address
sunxi-fel exe 0x40000000

# Upload and execute a bare-metal binary
sunxi-fel write 0x40000000 my_binary.bin
sunxi-fel exe 0x40000000
```

## Resolution

| Situation | Action |
|-----------|--------|
| FEL device detected | Proceed with `sunxi-fel uboot` to upload U-Boot |
| FEL device not detected | Try different cable, port, or check power |
| U-Boot runs from FEL | Reflash SD card, then boot normally |
| Board still dead after FEL | Possible hardware failure; inspect board for damage |
