# Troubleshooting: No Serial Output

## Symptom

No output appears on the serial console after powering on the Cubieboard.
The terminal emulator shows a blank screen with no text at all.

## Possible Causes

1. Incorrect wiring (TX/RX swapped or disconnected)
2. Wrong baud rate setting
3. Defective USB-UART adapter
4. No bootable image on the SD card (no U-Boot at correct offset)
5. Power supply issue (board not actually running)
6. Wrong serial device selected on the host

## Diagnostic Steps

Work through these steps in order. Stop when you identify the problem.

### Step 1: Check Wiring

Verify the three-wire connection:

| Adapter | Board |
|---------|-------|
| GND     | GND   |
| TX      | RX    |
| RX      | TX    |

**VCC must NOT be connected.** If VCC is connected, disconnect it and try again.

### Step 2: Swap RX and TX

The most common wiring mistake is swapping TX and RX. Try swapping the two
data wires:

- Adapter TX --> Board TX (was RX)
- Adapter RX --> Board RX (was TX)

If output appears after swapping, you had the wires reversed. Correct the
labels on your setup.

### Step 3: Verify Baud Rate

Confirm your terminal emulator is set to **115200** baud, **8** data bits,
**N**o parity, **1** stop bit (8N1).

If the baud rate is wrong, you may see garbled characters instead of nothing.
Try connecting at 115200 and power-cycling the board.

### Step 4: Loopback Test the Adapter

Disconnect the adapter from the board and test it in isolation:

1. Connect the adapter's TX pin directly to its own RX pin.
2. Open the terminal emulator.
3. Type characters.
4. If characters echo back, the adapter works.
5. If no echo, the adapter may be defective or drivers may not be installed.

For driver issues:
- **CP2102:** install Silicon Labs VCP driver
- **CH340:** install CH340 driver (may need manual install on macOS)
- **FT232:** usually works out of the box on all platforms

### Step 5: Check Power

Verify the board is actually powered on:

- The **power LED** (near the barrel jack) should be lit.
- If using micro-USB for power, ensure the cable supports data+power and the
  source provides sufficient current (at least 1A recommended).
- Try a different power supply or cable.
- Check that the barrel jack is fully seated (center-positive, 5V DC).

### Step 6: Verify SD Card Has U-Boot

The A10 BROM loads U-Boot SPL from sector 16 (offset 8 KiB = 8192 bytes) of
the SD card. Verify U-Boot is present:

```sh
# On the host machine, check for U-Boot SPL magic at offset 8KB
dd if=/dev/sdX bs=1 skip=8192 count=4 2>/dev/null | xxd
```

You should see ARM instructions (not all zeros or all 0xFF). If the area is
blank, U-Boot was not written correctly. Re-flash the SD card image.

### Step 7: Try Without SD Card (FEL Mode)

Remove the SD card and power on the board with the USB-UART adapter connected:

1. The A10 BROM will fail to find a bootable device.
2. The BROM will enter **FEL mode** via the USB OTG port.
3. On the host, check for the FEL USB device:

```sh
# Linux
lsusb | grep 1f3a:efe8

# macOS
system_profiler SPUSBDataType | grep -A5 "sunxi"
```

If the FEL device appears (`1f3a:efe8`), the board is alive and the SoC is
running. The problem is with the SD card or U-Boot image, not the hardware.

If the FEL device does NOT appear, the board may have a hardware fault or the
USB OTG port may need a different cable.

See [FEL Recovery](fel-recovery.md) for using FEL mode to recover the board.

## Resolution

| Root Cause | Fix |
|------------|-----|
| TX/RX swapped | Swap wires |
| Wrong baud rate | Set to 115200 8N1 |
| Bad adapter | Replace adapter or install drivers |
| No U-Boot on SD | Re-flash SD card image |
| No power | Use proper 5V supply, check cable |
| Board dead | Try FEL mode, inspect for damage |
