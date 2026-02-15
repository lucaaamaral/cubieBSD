# Serial Console Setup

Quick setup guide for connecting to the Cubieboard via serial console.

## What You Need

- **USB-UART adapter** (3.3V TTL level) -- common chips: CP2102, CH340, FT232RL, PL2303
- **Dupont jumper wires** (female-to-female) -- 3 wires needed
- **Terminal emulator** -- screen (macOS), picocom (Linux), cu (FreeBSD)

> **WARNING:** The Cubieboard UART pins are 3.3V TTL. Do NOT use a 5V adapter
> without level shifting -- this will damage the SoC.

## Wiring

Connect three wires between the USB-UART adapter and the Cubieboard UART0 header:

| Adapter Pin | Direction | Board Pin |
|-------------|-----------|-----------|
| GND         | --------> | GND       |
| TX          | --------> | RX        |
| RX          | <-------- | TX        |

**DO NOT connect VCC.** The board is powered separately via the 5V barrel jack
or micro-USB. Connecting VCC from the adapter can cause power contention and
damage components.

The UART0 header on the Cubieboard is a 4-pin header located near the edge of
the board, between the SATA connector and the GPIO headers. Pin 1 is marked on
the silkscreen.

## Find Your Device

After plugging in the USB-UART adapter, identify the serial device:

**macOS:**

```sh
ls /dev/tty.usbserial-*
# or for some adapters:
ls /dev/tty.SLAB_USBtoUART
```

**Linux:**

```sh
ls /dev/ttyUSB0
# or for some adapters:
ls /dev/ttyACM0
```

**FreeBSD:**

```sh
ls /dev/cuaU0
```

## Connect

Serial parameters: **115200 baud, 8 data bits, no parity, 1 stop bit (8N1)**.

**macOS (screen):**

```sh
screen /dev/tty.usbserial-XXXX 115200
```

To exit screen: press `Ctrl-a` then `k`, then confirm with `y`.

**Linux (picocom):**

```sh
picocom -b 115200 /dev/ttyUSB0
```

To exit picocom: press `Ctrl-a` then `Ctrl-x`.

**FreeBSD (cu):**

```sh
cu -l /dev/cuaU0 -s 115200
```

To exit cu: type `~.` on a blank line.

## Loopback Test

If you are unsure whether your adapter works, perform a loopback test before
connecting to the board:

1. Disconnect the adapter from the Cubieboard.
2. Connect the adapter's TX pin directly to its own RX pin with a jumper wire.
3. Open the terminal emulator as described above.
4. Type characters -- they should echo back immediately.
5. If characters echo, the adapter works. If not, check drivers and cables.

## Troubleshooting

If you get no output after connecting to the board, see
[Troubleshooting: No Serial Output](troubleshooting/no-serial-output.md).

## Further Reading

For detailed UART hardware information, register-level details, and device tree
configuration, see [UART Serial Console](../hardware/uart-serial-console.md).
