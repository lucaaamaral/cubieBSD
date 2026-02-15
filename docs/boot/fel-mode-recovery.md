# FEL Mode Recovery

FEL is a USB-based boot and debug interface built into the Allwinner
BROM. It allows a host computer to upload code, read and write memory,
and execute programs on the Cubieboard over USB. FEL mode is entered
when no valid boot image is found on either the SD card or NAND flash,
or when forced via the FEL button. It serves as both a recovery
mechanism and a full USB boot path.

## When FEL Mode Activates

FEL mode is entered when any of the following conditions are met:

1. **No valid boot media found**: The BROM checks SD card sector 16 and
   NAND flash for a valid eGON.BT0 header. If no valid header is found
   on any boot media, the BROM enters FEL mode as a fallback.

2. **FEL button held during power-on**: The Cubieboard has a dedicated
   FEL button near the micro-USB OTG connector. Holding this button
   (which pulls the BSP pin low) during power-on forces the BROM to
   skip all boot media checks and enter FEL mode immediately.

3. **Special SD card content**: An SD card with specific content (e.g.,
   a valid eGON header that jumps to FEL return code) can trigger a
   return to FEL mode after initial BROM processing.

## USB Device Identification

When in FEL mode, the Cubieboard presents as a USB device:

| Property    | Value                          |
|-------------|--------------------------------|
| Vendor ID   | 0x1f3a (Allwinner Technology)  |
| Product ID  | 0xefe8                         |
| USB Type    | USB 2.0 High-Speed (480 Mbps)  |
| Connector   | Micro-USB OTG port on board    |

## Required Tool: sunxi-fel

The `sunxi-fel` command-line tool (from the sunxi-tools package)
communicates with the BROM over USB to perform FEL operations.

### Installation

**FreeBSD:**
```sh
pkg install sunxi-tools
```

**Linux (Debian/Ubuntu):**
```sh
apt install sunxi-tools
```

**macOS:**
```sh
brew install sunxi-tools
```

### Building from Source

```sh
git clone https://github.com/linux-sunxi/sunxi-tools.git
cd sunxi-tools
make
sudo make install
```

Requires: `libusb-1.0` development headers.

## sunxi-fel Commands

### Show SoC Version

```sh
sunxi-fel ver
```

Example output:
```
AWUSBFEX sance=0x1623 hwid=0x0055 firmware=0x0001 0x44 scratchpad=0x7e00 0x00000000 0x00000000
```

This confirms FEL communication is working and identifies the SoC.

### Upload and Execute U-Boot

```sh
sunxi-fel uboot u-boot-sunxi-with-spl.bin
```

This is the most common recovery command. It:
1. Uploads the SPL portion to SRAM
2. Executes the SPL (which initializes DRAM)
3. Uploads U-Boot proper to DRAM
4. Executes U-Boot

After this command, U-Boot is running on the board and its output
appears on the serial console.

### Read Memory

```sh
sunxi-fel read <address> <length> <output-file>
```

Example -- read 4KB from DRAM base:
```sh
sunxi-fel read 0x40000000 0x1000 dump.bin
```

### Write to Memory

```sh
sunxi-fel write <address> <input-file>
```

Example -- write a binary to DRAM:
```sh
sunxi-fel write 0x40000000 file.bin
```

### Execute Code at Address

```sh
sunxi-fel exe <address>
```

Example -- execute code loaded at DRAM base:
```sh
sunxi-fel exe 0x40000000
```

### Upload and Execute Arbitrary Code in SRAM

```sh
sunxi-fel spl sunxi-spl.bin
```

This uploads and executes just the SPL, which initializes DRAM. After
this, you can upload larger programs to DRAM.

### Dump SoC Registers

```sh
sunxi-fel readl 0x01C20000  # CCM (Clock Control Module) base
sunxi-fel readl 0x01C20800  # PIO (GPIO) base
```

## Use Cases

### Initial Board Bringup

When working with a new or untested board, FEL mode allows booting
without any SD card preparation:

```sh
sunxi-fel uboot u-boot-sunxi-with-spl.bin
```

### Recovery from Bad SD Card

If the SD card has a corrupted U-Boot image:

1. Remove or leave in the SD card (FEL overrides if button is pressed)
2. Use FEL to boot U-Boot from USB
3. Fix the SD card from the running U-Boot environment

### NAND Flash Operations

FEL mode can be used to upload a NAND programming tool and write images
to the on-board NAND flash.

### Hardware Testing and Debugging

Read and write arbitrary memory addresses to test DRAM, peripherals,
and register configurations.

## Step-by-Step Recovery Procedure

Follow these steps to recover a Cubieboard that will not boot from
its SD card.

### Prerequisites

- A host computer with `sunxi-fel` installed
- A micro-USB cable (for the OTG port, not the power-only barrel jack)
- A USB-to-serial adapter (3.3V TTL) for console output
- The `u-boot-sunxi-with-spl.bin` binary

### Procedure

**Step 1: Remove the SD card** (or leave it in if using the FEL button).

Removing the SD card causes the BROM to try NAND next. If the NAND
has a valid boot image (e.g., factory Android), the board may boot from
NAND instead. To guarantee FEL mode, use the FEL button (Step 4).

**Step 2: Connect the micro-USB OTG cable.**

Connect the micro-USB OTG port on the Cubieboard (the port near the
FEL button, not the power barrel jack) to the host computer.

**Step 3: Connect the serial console.**

Attach a 3.3V USB-to-serial adapter to the Cubieboard's UART header:
- Pin 1: TX (board transmits)
- Pin 2: RX (board receives)
- Pin 3: GND

Open a terminal emulator:
```sh
cu -s 115200 -l /dev/cuaU0     # FreeBSD
screen /dev/ttyUSB0 115200     # Linux
screen /dev/tty.usbserial 115200  # macOS
```

**Step 4: Power on the board.**

Hold the FEL button while applying power. This forces the BROM to
skip all boot media (SD card and NAND) and enter FEL mode directly.

**Step 5: Verify FEL mode on the host.**

```sh
lsusb | grep 1f3a:efe8
```

Expected output:
```
Bus 001 Device 042: ID 1f3a:efe8 Allwinner Technology
```

On FreeBSD, use:
```sh
usbconfig | grep 1f3a
```

If the device is not detected, check the USB cable (some micro-USB
cables are charge-only with no data lines).

**Step 6: Upload and execute U-Boot.**

```sh
sunxi-fel uboot u-boot-sunxi-with-spl.bin
```

This takes a few seconds. The host will upload the SPL (which
initializes DRAM) and then U-Boot proper.

**Step 7: Observe U-Boot on the serial console.**

The serial console should now display U-Boot startup messages:

```
U-Boot SPL 2025.10 (...)
DRAM: 1024 MiB
...
U-Boot 2025.10 (...)
...
Hit any key to stop autoboot:  3
```

**Step 8: Fix the SD card.**

From the U-Boot shell, you can:

- Reformat and repartition the SD card
- Load a new U-Boot image via TFTP and write it to SD
- Boot a kernel from TFTP for full system recovery

Or, on the host computer:
- Reinsert the SD card and re-write the U-Boot binary:
  ```sh
  dd if=u-boot-sunxi-with-spl.bin of=/dev/daX bs=1k seek=8 conv=notrunc
  ```

## Troubleshooting

### FEL Device Not Detected

- **Check the cable**: Use a data-capable micro-USB cable (not
  charge-only)
- **Check the port**: Use the micro-USB OTG port, not the barrel jack
- **Check permissions**: On Linux, you may need udev rules or root
  access for USB devices
- **Try the FEL button**: If the SD card has a valid image, the board
  may boot from SD instead of entering FEL mode

### "ERROR: Allwinner USB FEL device not found"

The `sunxi-fel` tool cannot find the USB device:

1. Verify the device appears in `lsusb` output
2. Check USB permissions (try running as root/sudo)
3. On FreeBSD, ensure the `ugen` driver is attached to the device

### Permission Denied on USB

**Linux:**
Create a udev rule for the Allwinner device:
```sh
echo 'SUBSYSTEM=="usb", ATTRS{idVendor}=="1f3a", ATTRS{idProduct}=="efe8", MODE="0666"' \
  | sudo tee /etc/udev/rules.d/99-allwinner-fel.rules
sudo udevadm control --reload-rules
```

**FreeBSD:**
Ensure your user is in the `operator` group or run as root.

### Upload Succeeds but No Serial Output

- Check serial wiring (TX and RX may be swapped)
- Verify baud rate is 115200
- Ensure the serial adapter is 3.3V (not 5V, which can damage the board)
- Try a different terminal emulator

## References

- [boot-chain-overview.md](boot-chain-overview.md) -- Full boot chain
- [brom-details.md](brom-details.md) -- BROM FEL fallback details
- [uboot-for-cubieboard.md](uboot-for-cubieboard.md) -- U-Boot binary
- [linux-sunxi wiki: FEL](https://linux-sunxi.org/FEL)
- [sunxi-tools GitHub](https://github.com/linux-sunxi/sunxi-tools)
