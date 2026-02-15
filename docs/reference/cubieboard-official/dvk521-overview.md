# DVK521 Expansion Board Overview

> **Original source:** https://www.pollin.at/productdownloads/D702246D.PDF
>
> **Note:** The DVK521 PDF from the source URL above contains binary image content (scanned
> pages) that could not be automatically extracted as text. The information below was compiled
> from available community sources, product listings, and cross-references:
> - [linux-sunxi wiki: Cubietech Cubieboard](https://linux-sunxi.org/Cubietech_Cubieboard)
> - Product listings from various Cubieboard retailers
> - Community forum discussions

## What is the DVK521?

The **DVK521** is a development and expansion board (also called a "baseboard" or "breakout
board") designed to work with the Cubieboard 1 (and compatible Cubieboard 2). It connects to
the Cubieboard via the 96-pin expansion headers (U14 and U15) and breaks out those signals
to standard connectors and interfaces that are easier to work with during development and
prototyping.

The DVK521 is manufactured by **Waveshare** (not CubieTech), though it is often sold
alongside Cubieboard products.

## Features

The DVK521 provides the following:

### Display

- **VGA output:** Active VGA converter that takes LCD/LVDS signals from the Cubieboard's
  expansion header and converts them to a standard VGA (D-Sub 15) connector. This provides
  a display output option beyond HDMI.

### Connectivity

- **Additional USB ports:** Extra USB connectors broken out from the expansion header
  signals, providing more USB connectivity options.
- **Ethernet:** Pass-through or additional Ethernet connectivity (depending on board
  revision).

### Audio

- **Audio connectors:** Additional audio input/output connectors providing easier access
  to the Cubieboard's audio codec signals.

### User Interface

- **Button breakouts:** Tactile buttons connected to GPIO pins for user input during
  development (useful for testing interrupt handling, boot mode selection, etc.).
- **LED indicators:** Additional LEDs connected to GPIO pins, useful for status indication
  and debugging.

### Development and Debugging

- **JTAG connector:** Standard JTAG header for hardware debugging with a JTAG adapter.
  Allows setting breakpoints, inspecting memory, and step-by-step execution at the
  hardware level.
- **Pin headers:** Clearly labeled pin headers providing easy access to:
  - GPIO (General Purpose I/O)
  - I2C bus signals
  - SPI bus signals
  - UART serial ports
  - ADC inputs
  - Other expansion header signals

### Mechanical

- **Cubieboard mounting:** Socket connectors that accept the Cubieboard's 96-pin expansion
  headers, holding the Cubieboard securely in place.
- **Larger form factor:** The DVK521 is significantly larger than the Cubieboard itself,
  providing more board space for the breakout connectors and components.

## When to Use the DVK521

### Recommended For

- **Hardware prototyping:** When developing custom hardware that interfaces with the
  Cubieboard's expansion signals (I2C sensors, SPI devices, custom displays, etc.)
- **Driver development:** The JTAG connector and easily accessible signal headers make
  debugging low-level driver code much easier.
- **Education:** The labeled breakout headers and buttons/LEDs make it ideal for learning
  embedded systems development.
- **VGA display needs:** If you need VGA output instead of (or in addition to) HDMI.

### NOT Required For

- **Basic Cubieboard operation:** The Cubieboard functions fully without the DVK521 --
  HDMI, USB, Ethernet, SATA, and audio are all available on the Cubieboard itself.
- **FreeBSD bringup:** For cubieBSD development, serial console access via the Cubieboard's
  built-in UART0 header (4-pin TTL) is sufficient for initial bringup. The DVK521 is
  optional.
- **Production deployments:** The DVK521 is a development aid, not intended for use in
  final/production installations.

## Cubieboard + DVK521 Connection

The DVK521 connects to the Cubieboard via the two 48-pin expansion headers:

```
+----------------------------+
|        DVK521 Board        |
|                            |
|  [VGA]  [USB]  [Buttons]   |
|                            |
|  +----------------------+  |
|  |   Cubieboard (CB1)   |  |
|  |   plugs in here via  |  |
|  |   96-pin headers     |  |
|  +----------------------+  |
|                            |
|  [JTAG] [GPIO] [I2C/SPI]  |
|  [LEDs] [Audio] [UART]    |
+----------------------------+
```

The Cubieboard sits on top of (or is plugged into) the DVK521, with the 96-pin expansion
headers making the electrical connection.

## Availability

The DVK521 was sold by Waveshare and various Cubieboard accessory retailers. Like the
Cubieboard 1 itself, it may be difficult to find new units. Check:

- Waveshare official store
- AliExpress (search "DVK521 Cubieboard")
- eBay (search "DVK521")

## Datasheet Download

The full DVK521 datasheet/manual (PDF with schematic and pinout details) was originally
available at:

- https://www.pollin.at/productdownloads/D702246D.PDF
- Waveshare product pages

If those links are unavailable, check the Wayback Machine or Waveshare's documentation
archives.

## For cubieBSD Development

For the purposes of the cubieBSD project, the DVK521 is **entirely optional**. The
recommended development setup is:

1. **Cubieboard 1** (the board itself)
2. **USB-to-TTL serial adapter** (connected to UART0 header for serial console)
3. **microSD card** (with FreeBSD image)
4. **5V/2A power supply** (DC barrel jack preferred)
5. **Ethernet cable** (for network access)

The DVK521 adds convenience for GPIO/I2C/SPI experimentation but is not needed for OS
bringup, kernel development, or basic system operation.
