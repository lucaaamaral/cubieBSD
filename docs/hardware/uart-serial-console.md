# UART / Serial Console

## Overview

The Cubieboard's UART0 is the primary debug and console interface. It provides a 3.3V TTL serial port via a 4-pin header on the board.

## Hardware Connection

### Pin Header (UART0)

Located near the micro-USB connector on the board:

| Pin | Signal | Direction | Notes |
| --- | --- | --- | --- |
| 1 | GND | - | Ground reference |
| 2 | RX | Input to board | Connect to adapter's TX |
| 3 | TX | Output from board | Connect to adapter's RX |
| 4 | VCC | **DO NOT CONNECT** | 3.3V output — can damage your adapter |

**WARNING**: Pin 4 (VCC) is a 3.3V power OUTPUT. Connecting this to a USB-UART adapter that also supplies voltage can damage the board, the adapter, or both. Leave it disconnected.

### Wiring

```
USB-UART Adapter         Cubieboard UART0 Header
+----------------+       +---------+
| GND    [Black] |------>| GND (1) |
| TX    [Yellow] |------>| RX  (2) |
| RX    [Orange] |------>| TX  (3) |
| VCC     [Red]  |   X   | VCC (4) |  <-- DO NOT CONNECT
+----------------+       +---------+
```

Note: TX on the adapter connects to RX on the board, and vice versa (crossover).

### Recommended USB-UART Adapters

Any 3.3V TTL USB-UART adapter will work. Common chipsets:

| Chipset | Notes |
| --- | --- |
| **FTDI FT232R** | Most reliable, well-supported on all OSes |
| **CP2102** | Silicon Labs, good macOS support |
| **CH340** | Cheap and common, works on Linux without extra drivers |
| **PL2303** | Prolific, older models may have driver issues on macOS |

Ensure the adapter operates at **3.3V logic levels** (not 5V). Most modern adapters default to 3.3V.

## Serial Settings

| Parameter | Value |
| --- | --- |
| **Baud rate** | 115200 |
| **Data bits** | 8 |
| **Parity** | None |
| **Stop bits** | 1 |
| **Flow control** | None |

Shorthand: **115200 8N1**

## Software Setup

### macOS

Find the device name:

```sh
ls /dev/tty.usbserial-*
# or
ls /dev/tty.wchusbserial*    # for CH340 adapters
```

Using `screen`:

```sh
screen /dev/tty.usbserial-XXXX 115200
```

To exit screen: press `Ctrl-A` then `Ctrl-\`, then `y` to confirm.

Using `picocom` (install via Homebrew):

```sh
brew install picocom
picocom -b 115200 /dev/tty.usbserial-XXXX
```

To exit picocom: press `Ctrl-A` then `Ctrl-X`.

### FreeBSD

```sh
cu -l /dev/cuaU0 -s 115200
```

To exit `cu`: type `~.` (tilde, then period).

### Linux

```sh
picocom -b 115200 /dev/ttyUSB0
# or
screen /dev/ttyUSB0 115200
```

## Verifying the Connection

Before connecting to the Cubieboard, verify your USB-UART adapter works:

1. Connect the adapter to your computer (without connecting to the board)
2. Open a terminal emulator at 115200 8N1
3. Short the adapter's TX and RX pins together with a jumper wire
4. Type characters — they should echo back (loopback test)
5. Remove the jumper and connect to the Cubieboard

## Expected Output

When the Cubieboard boots with a properly configured SD card:

```
U-Boot SPL 2025.10 (...)
DRAM: 1024 MiB
...
U-Boot 2025.10 (...)
...
Hit any key to stop autoboot: 3
...
```

If you see nothing:
- Check wiring (try swapping RX/TX)
- Verify baud rate is 115200
- Ensure the board is powered
- See [No Serial Output troubleshooting](../bringup/troubleshooting/no-serial-output.md)

## Additional UARTs

The Cubieboard exposes additional UARTs on the GPIO expansion headers:

| UART | TX Pin | RX Pin | Notes |
| --- | --- | --- | --- |
| UART0 | PB22 | PB23 | Dedicated 4-pin header (primary console) |
| UART3 | PG06 | PG07 | Available on expansion header |
| UART4 | PG10 | PG11 | Available on expansion header |

Additional UARTs (UART1-7) can be configured via device tree pin multiplexing.

## Related Documents

- [Serial Console Setup (Bringup)](../bringup/serial-console-setup.md)
- [First Boot Checklist](../bringup/first-boot-checklist.md)
- [No Serial Output Troubleshooting](../bringup/troubleshooting/no-serial-output.md)
