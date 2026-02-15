# sun4i-a10.dtsi -- Base SoC Device Tree Include

## Overview

`sun4i-a10.dtsi` is the **base device tree include** for all boards built around
the Allwinner A10 (sun4i) system-on-chip.  It describes every hardware block
that exists on the SoC die itself -- CPUs, clocks, memory controllers,
peripherals, pin multiplexing, interrupt routing, and display pipelines.  No
board-level detail (which peripherals are wired up, which voltages are
supplied, which slots are populated) lives here; that is the job of the
per-board `.dts` file (e.g. `sun4i-a10-cubieboard.dts`), which includes this
file and selectively sets `status = "okay"` on the nodes it needs.

**Source:** FreeBSD source tree (main branch)
`sys/contrib/device-tree/src/arm/allwinner/sun4i-a10.dtsi`

**License:** Dual GPL-2.0 / X11 (MIT).  The dual license applies to this file
only, not to the project as a whole.  FreeBSD ships the file under the X11
terms.

**Included headers:**

| Header | Purpose |
|--------|---------|
| `dt-bindings/thermal/thermal.h` | Thermal constants (`THERMAL_NO_LIMIT`) |
| `dt-bindings/dma/sun4i-a10.h` | DMA channel type constants (`SUN4I_DMA_DEDICATED`, `SUN4I_DMA_NORMAL`) |
| `dt-bindings/clock/sun4i-a10-ccu.h` | Clock gate / PLL identifiers (`CLK_AHB_*`, `CLK_APB*`, etc.) |
| `dt-bindings/reset/sun4i-a10-ccu.h` | Reset line identifiers (`RST_*`) |

---

## Root-Level Properties

```dts
/ {
    #address-cells = <1>;   /* 32-bit physical addresses */
    #size-cells    = <1>;   /* 32-bit region sizes       */
    interrupt-parent = <&intc>;
};
```

All interrupt specifiers in the tree default to the A10 on-chip interrupt
controller (`intc`).

### aliases

```dts
aliases {
    ethernet0 = &emac;
};
```

Provides a stable name for the Ethernet MAC.  FreeBSD and U-Boot both use
this alias to locate the primary network device at boot time.

### chosen / simple-framebuffer

The `chosen` node contains four `simple-framebuffer` variants that describe
pre-initialized display pipelines set up by U-Boot before the kernel takes
over.  All are `status = "disabled"` by default; U-Boot enables the one that
matches the detected display path (LCD, HDMI, or TV-out).

| Pipeline string | Route |
|-----------------|-------|
| `de_be0-lcd0-hdmi` | Backend 0 through LCD controller 0 to HDMI |
| `de_fe0-de_be0-lcd0-hdmi` | Frontend 0 + Backend 0 through LCD0 to HDMI |
| `de_fe0-de_be0-lcd0` | Frontend 0 + Backend 0 to LCD panel |
| `de_fe0-de_be0-lcd0-tve0` | Frontend 0 + Backend 0 through LCD0 to TV encoder |

---

## CPU Section

### cpu@0 -- ARM Cortex-A8

```dts
cpu0: cpu@0 {
    device_type = "cpu";
    compatible  = "arm,cortex-a8";
    reg         = <0x0>;
    clocks      = <&ccu CLK_CPU>;
    clock-latency = <244144>; /* 8 x 32 kHz periods */
    operating-points =
        /* kHz       uV       */
        <1008000  1400000>,   /* 1008 MHz @ 1.40 V */
        < 912000  1350000>,   /*  912 MHz @ 1.35 V */
        < 864000  1300000>,   /*  864 MHz @ 1.30 V */
        < 624000  1250000>;   /*  624 MHz @ 1.25 V */
    #cooling-cells = <2>;
};
```

- **Register base:** 0x0 (CPU ID within the `cpus` container).
- **Compatible:** `arm,cortex-a8` -- single-core, ARMv7-A, no multiprocessor extensions.
- **DVFS operating points:** Four frequency/voltage pairs.  The board DTS (or
  a PMIC-aware overlay) must supply the voltage regulator handle for actual
  dynamic scaling.  The Cubieboard uses an AXP209 PMIC that can drive these
  voltages.
- **clock-latency:** 244,144 ns -- the time the PLL needs to re-lock after a
  frequency change (8 periods of the 32.768 kHz oscillator).
- **Cooling cells:** Exposes the CPU as a cooling device for the thermal
  framework; throttling reduces frequency when the die overheats.
- **FreeBSD support:** Supported.  FreeBSD boots on the Cortex-A8 with the
  `arm` GENERIC kernel.  DVFS via `cpufreq(4)` is functional when the clock
  driver is present.

### thermal-zones

```dts
thermal-zones {
    cpu-thermal {
        polling-delay-passive = <250>;   /* ms, when throttling */
        polling-delay         = <1000>;  /* ms, idle polling    */
        thermal-sensors       = <&rtp>;

        trips {
            cpu-alert0 { temperature = <85000>;  /* 85 C  */ type = "passive";  };
            cpu-crit   { temperature = <100000>; /* 100 C */ type = "critical"; };
        };

        cooling-maps {
            map0 { trip = <&cpu_alert0>; cooling-device = <&cpu0 ...>; };
        };
    };
};
```

- **Sensor:** The resistive touch panel controller (`rtp` at `0x01c25000`)
  doubles as the SoC thermal sensor.
- **Alert trip (85 C):** Passive cooling -- the kernel reduces the CPU
  frequency via the operating-points table.
- **Critical trip (100 C):** Emergency shutdown.
- **FreeBSD support:** Basic thermal readout may be available; full
  thermal-throttling integration depends on the `rtp` driver being present.

---

## Clock Section

### Fixed Oscillators

```dts
osc24M: clk-24M {
    compatible       = "fixed-clock";
    clock-frequency  = <24000000>;   /* 24 MHz */
};

osc32k: clk-32k {
    compatible       = "fixed-clock";
    clock-frequency  = <32768>;      /* 32.768 kHz */
};
```

These are the two crystal oscillators on every A10 board:

| Clock | Frequency | Purpose |
|-------|-----------|---------|
| `osc24M` | 24 MHz | Main oscillator; feeds PLLs, most peripheral clocks |
| `osc32k` | 32.768 kHz | RTC oscillator; also used as low-speed reference for watchdog, timer, pin controller |

### ccu -- Clock Control Unit

```dts
ccu: clock@1c20000 {
    compatible  = "allwinner,sun4i-a10-ccu";
    reg         = <0x01c20000 0x400>;
    clocks      = <&osc24M>, <&osc32k>;
    clock-names = "hosc", "losc";
    #clock-cells = <1>;
    #reset-cells = <1>;
};
```

- **Register base:** `0x01c20000`, size `0x400` (1 KiB).
- **Compatible:** `allwinner,sun4i-a10-ccu`.
- The CCU is the master clock and reset controller for the entire SoC.  Every
  peripheral node references it via `clocks = <&ccu CLK_*>` and
  `resets = <&ccu RST_*>`.  It generates PLL outputs, AHB/APB bus clocks, and
  per-peripheral gate clocks.
- **FreeBSD support:** Supported.  The `aw_ccu` driver handles clock gating
  and reset de-assertion for downstream peripherals.

---

## SoC Peripherals (soc node)

The top-level `soc` node (`compatible = "simple-bus"`) is the parent container
for all memory-mapped peripherals.  Its `ranges` property is empty, meaning
child addresses pass through 1:1 to the CPU physical address space.

---

### System Control and SRAM

#### system-control@1c00000

```dts
system-control@1c00000 {
    compatible = "allwinner,sun4i-a10-system-control";
    reg = <0x01c00000 0x30>;
};
```

- **Register base:** `0x01c00000`, size `0x30`.
- **Compatible:** `allwinner,sun4i-a10-system-control`.
- Controls SRAM mapping -- which internal SRAM banks are assigned to which
  hardware blocks (EMAC, USB OTG, video engine, etc.).
- **FreeBSD support:** Supported (required for EMAC and USB OTG operation).

#### SRAM Banks

| Label | Node | Address range | Size | Internal section | Used by |
|-------|------|---------------|------|------------------|---------|
| `sram_a` | `sram@0` | `0x00000000` -- `0x0000BFFF` | 48 KiB | `sram-section@8000` (`sram_a3-a4`, 16 KiB) | EMAC |
| `sram_d` | `sram@10000` | `0x00010000` -- `0x00010FFF` | 4 KiB | `sram-section@0` (4 KiB) | USB OTG |
| `sram_c` | `sram@1d00000` | `0x01d00000` -- `0x01dCFFFF` | 832 KiB | `sram-section@0` (`sram_c1`, 512 KiB) | Video engine (CedarX) |

The SRAM sections have `status = "disabled"` by default; the board DTS enables
the ones it needs (e.g. `emac_sram` for Ethernet, `otg_sram` for USB OTG).

---

### DMA Controller

```dts
dma: dma-controller@1c02000 {
    compatible = "allwinner,sun4i-a10-dma";
    reg        = <0x01c02000 0x1000>;
    interrupts = <27>;
    clocks     = <&ccu CLK_AHB_DMA>;
    #dma-cells = <2>;
};
```

- **Register base:** `0x01c02000`, size `0x1000` (4 KiB).
- **Compatible:** `allwinner,sun4i-a10-dma`.
- The A10 has two DMA sub-systems: **normal** channels (lower throughput,
  memory-to-memory) and **dedicated** channels (peripheral-specific, higher
  priority).  The `#dma-cells = <2>` means each DMA client specifies
  `<type channel>` (e.g. `SUN4I_DMA_DEDICATED 3`).
- **FreeBSD support:** Supported.  Required by SPI, audio, and other
  peripheral drivers that use DMA transfers.

---

### NAND Flash Controller

```dts
nfc: nand-controller@1c03000 {
    compatible = "allwinner,sun4i-a10-nand";
    reg        = <0x01c03000 0x1000>;
    interrupts = <37>;
    clocks     = <&ccu CLK_AHB_NAND>, <&ccu CLK_NAND>;
    dmas       = <&dma SUN4I_DMA_DEDICATED 3>;
    status     = "disabled";
};
```

- **Register base:** `0x01c03000`, size `0x1000`.
- **Compatible:** `allwinner,sun4i-a10-nand`.
- Supports raw NAND access with DMA.  The Cubieboard 1 has 4 GB onboard NAND
  with a factory Android/Linux installation, but the board DTS does not enable
  this node because FreeBSD has no matching driver.
- **FreeBSD support:** **No driver.**  This node exists in the device tree but
  FreeBSD has no `allwinner,sun4i-a10-nand` driver.  NAND-based boards cannot
  use their flash storage under FreeBSD.

---

### SPI Controllers (spi0 -- spi3)

| Instance | Node | Register base | Interrupt | Default pin config |
|----------|------|---------------|-----------|-------------------|
| `spi0` | `spi@1c05000` | `0x01c05000` | 10 | None (board selects) |
| `spi1` | `spi@1c06000` | `0x01c06000` | 11 | `spi1_pins` + `spi1_cs0_pin` (PI16-PI19) |
| `spi2` | `spi@1c17000` | `0x01c17000` | 12 | None (board selects PB or PC bank) |
| `spi3` | `spi@1c1f000` | `0x01c1f000` | 50 | None |

- **Compatible (all):** `allwinner,sun4i-a10-spi`.
- Each controller has both AHB (bus gate) and module clocks, plus dedicated
  DMA channels for RX and TX.
- All four are `status = "disabled"` by default.
- **Cubieboard:** SPI is accessible on expansion headers but not enabled by
  default in the board DTS.
- **FreeBSD support:** Supported via the `aw_spi` driver.

---

### Ethernet

#### emac@1c0b000

```dts
emac: ethernet@1c0b000 {
    compatible  = "allwinner,sun4i-a10-emac";
    reg         = <0x01c0b000 0x1000>;
    interrupts  = <55>;
    clocks      = <&ccu CLK_AHB_EMAC>;
    allwinner,sram = <&emac_sram 1>;
    pinctrl-0   = <&emac_pins>;
    status      = "disabled";
};
```

- **Register base:** `0x01c0b000`, size `0x1000`.
- **Compatible:** `allwinner,sun4i-a10-emac`.
- This is a 10/100 Mbit Ethernet MAC.  It requires SRAM bank A3/A4
  (`emac_sram`) to be mapped to it and uses 17 pins on port A (`PA0`--`PA16`).
- **Cubieboard usage:** This is the **primary network interface** on the
  Cubieboard.  The board DTS enables this node, the MDIO bus, the SRAM
  section, and the PHY.
- **FreeBSD support:** **Supported.**  The `if_emac` driver provides full
  10/100 Ethernet.

#### mdio@1c0b080

```dts
mdio: mdio@1c0b080 {
    compatible = "allwinner,sun4i-a10-mdio";
    reg        = <0x01c0b080 0x14>;
    status     = "disabled";
};
```

- **Register base:** `0x01c0b080`, size `0x14` (20 bytes).
- **Compatible:** `allwinner,sun4i-a10-mdio`.
- The MDIO bus for PHY management.  The board DTS places the PHY child node
  here (typically a Realtek RTL8201CP at address 1 on the Cubieboard).
- **FreeBSD support:** Supported as part of the EMAC subsystem.

---

### Display Pipeline

The A10 contains a full display engine with two independent pipelines.  The
data flow is:

```
  Frontend (fe0/fe1)  -->  Backend (be0/be1)  -->  LCD Controller (tcon0/tcon1)  -->  HDMI / LCD / TV
```

#### display-engine (top-level)

```dts
de: display-engine {
    compatible = "allwinner,sun4i-a10-display-engine";
    allwinner,pipelines = <&fe0>, <&fe1>;
    status = "disabled";
};
```

- **Compatible:** `allwinner,sun4i-a10-display-engine`.
- Aggregates the two display pipelines.
- **FreeBSD support:** **Not supported.**  FreeBSD does not have a DRM/KMS
  driver for the Allwinner display engine.

#### Display Frontends (fe0, fe1)

| Instance | Register base | Size | Interrupt | Clocks |
|----------|---------------|------|-----------|--------|
| `fe0` | `0x01e00000` | 128 KiB | 47 | `CLK_AHB_DE_FE0`, `CLK_DE_FE0`, `CLK_DRAM_DE_FE0` |
| `fe1` | `0x01e20000` | 128 KiB | 48 | `CLK_AHB_DE_FE1`, `CLK_DE_FE1`, `CLK_DRAM_DE_FE1` |

- **Compatible:** `allwinner,sun4i-a10-display-frontend`.
- Perform scaling, colour space conversion, and de-interlacing.
- Each frontend can route to either backend via cross-connected port endpoints.

#### Display Backends (be0, be1)

| Instance | Register base | Size | Interrupt | Clocks |
|----------|---------------|------|-----------|--------|
| `be0` | `0x01e60000` | 64 KiB | 47 | `CLK_AHB_DE_BE0`, `CLK_DE_BE0`, `CLK_DRAM_DE_BE0` |
| `be1` | `0x01e40000` | 64 KiB | 48 | `CLK_AHB_DE_BE1`, `CLK_DE_BE1`, `CLK_DRAM_DE_BE1` |

- **Compatible:** `allwinner,sun4i-a10-display-backend`.
- Compose layers (framebuffers, hardware cursors, overlays) and feed the
  result to a TCON.

#### LCD Controllers / TCONs (tcon0, tcon1)

| Instance | Register base | Interrupt | Output channel |
|----------|---------------|-----------|---------------|
| `tcon0` | `0x01c0c000` | 44 | HDMI (channel 1) |
| `tcon1` | `0x01c0d000` | 45 | HDMI (channel 1) |

- **Compatible:** `allwinner,sun4i-a10-tcon`.
- Each TCON has two output channels: channel 0 for parallel RGB/LVDS panels,
  channel 1 for HDMI/TV.
- **FreeBSD support:** **Not supported** (no DRM/KMS driver).

#### HDMI Controller

```dts
hdmi: hdmi@1c16000 {
    compatible = "allwinner,sun4i-a10-hdmi";
    reg        = <0x01c16000 0x1000>;
    interrupts = <58>;
    clocks     = <&ccu CLK_AHB_HDMI0>, <&ccu CLK_HDMI>,
                 <&ccu CLK_PLL_VIDEO0_2X>, <&ccu CLK_PLL_VIDEO1_2X>;
    status     = "disabled";
};
```

- **Register base:** `0x01c16000`, size `0x1000`.
- **Compatible:** `allwinner,sun4i-a10-hdmi`.
- Includes DMA channels for DDC (I2C to the monitor for EDID) and HDMI audio.
- **Cubieboard:** Has an HDMI Type-A connector wired to this block.
- **FreeBSD support:** **Not supported.**  No HDMI output driver exists in
  FreeBSD for the A10.

---

### Video Codec (CedarX)

```dts
video-codec@1c0e000 {
    compatible     = "allwinner,sun4i-a10-video-engine";
    reg            = <0x01c0e000 0x1000>;
    interrupts     = <53>;
    clocks         = <&ccu CLK_AHB_VE>, <&ccu CLK_VE>, <&ccu CLK_DRAM_VE>;
    resets         = <&ccu RST_VE>;
    allwinner,sram = <&ve_sram 1>;
};
```

- **Register base:** `0x01c0e000`, size `0x1000`.
- **Compatible:** `allwinner,sun4i-a10-video-engine`.
- Hardware video decoder/encoder (MPEG1/2/4, H.264, VP8).  Uses SRAM bank C1
  (512 KiB) and a dedicated DMA pool in the first 256 MiB of DRAM (see
  `reserved-memory`).
- **FreeBSD support:** **Not supported.**  No CedarX/VPU driver exists in
  FreeBSD.

---

### MMC / SD Card Controllers (mmc0 -- mmc3)

| Instance | Node | Register base | Interrupt | Cubieboard usage |
|----------|------|---------------|-----------|-----------------|
| `mmc0` | `mmc@1c0f000` | `0x01c0f000` | 32 | **SD card slot** (primary boot device) |
| `mmc1` | `mmc@1c10000` | `0x01c10000` | 33 | Not connected |
| `mmc2` | `mmc@1c11000` | `0x01c11000` | 34 | Not connected |
| `mmc3` | `mmc@1c12000` | `0x01c12000` | 35 | Not connected |

- **Compatible (all):** `allwinner,sun4i-a10-mmc`.
- Each controller has AHB and module clocks.  `mmc0` has its pin configuration
  set in the dtsi (`mmc0_pins`: PF0--PF5, 30 mA drive strength, internal
  pull-up).
- **Cubieboard:** `mmc0` is the micro-SD card slot.  The board DTS sets
  `status = "okay"` and optionally adds `cd-gpios` for card detection.
- **FreeBSD support:** **Supported.**  The `aw_mmc` driver provides SD/SDIO
  access.  This is the standard boot path for FreeBSD on the Cubieboard.

---

### USB Subsystem

#### USB OTG Controller

```dts
usb_otg: usb@1c13000 {
    compatible     = "allwinner,sun4i-a10-musb";
    reg            = <0x01c13000 0x0400>;
    interrupts     = <38>;
    dr_mode        = "otg";
    allwinner,sram = <&otg_sram 1>;
    status         = "disabled";
};
```

- **Register base:** `0x01c13000`, size `0x400`.
- **Compatible:** `allwinner,sun4i-a10-musb` (Mentor Graphics MUSB IP).
- OTG-capable: can operate as host or device depending on the ID pin.
- Requires SRAM bank D.
- **Cubieboard:** The mini-USB port on the board connects here.
- **FreeBSD support:** Supported via `musb_otg`.

#### USB PHY

```dts
usbphy: phy@1c13400 {
    compatible = "allwinner,sun4i-a10-usb-phy";
    reg        = <0x01c13400 0x10>,   /* phy_ctrl */
                 <0x01c14800 0x4>,    /* pmu1     */
                 <0x01c1c800 0x4>;    /* pmu2     */
    resets     = <&ccu RST_USB_PHY0>, <&ccu RST_USB_PHY1>, <&ccu RST_USB_PHY2>;
    status     = "disabled";
};
```

- **Compatible:** `allwinner,sun4i-a10-usb-phy`.
- Manages three USB PHYs: PHY0 (OTG), PHY1 (EHCI0/OHCI0), PHY2 (EHCI1/OHCI1).
- **FreeBSD support:** Supported.

#### EHCI and OHCI Host Controllers

| Instance | Type | Register base | Interrupt | PHY | Cubieboard |
|----------|------|---------------|-----------|-----|-----------|
| `ehci0` | EHCI (USB 2.0) | `0x01c14000` | 39 | PHY1 | USB-A host port 1 |
| `ohci0` | OHCI (USB 1.1) | `0x01c14400` | 64 | PHY1 | USB-A host port 1 (low-speed) |
| `ehci1` | EHCI (USB 2.0) | `0x01c1c000` | 40 | PHY2 | USB-A host port 2 |
| `ohci1` | OHCI (USB 1.1) | `0x01c1c400` | 65 | PHY2 | USB-A host port 2 (low-speed) |

- **Compatible:** `allwinner,sun4i-a10-ehci` / `generic-ehci` and
  `allwinner,sun4i-a10-ohci` / `generic-ohci`.
- The Cubieboard has two full-size USB-A ports, each backed by one EHCI +
  one OHCI controller pair sharing a PHY.
- **FreeBSD support:** **Supported.**  Standard `ehci(4)` and `ohci(4)`
  drivers work with the generic compatible strings.

---

### Crypto Engine

```dts
crypto: crypto-engine@1c15000 {
    compatible = "allwinner,sun4i-a10-crypto";
    reg        = <0x01c15000 0x1000>;
    interrupts = <86>;
    clocks     = <&ccu CLK_AHB_SS>, <&ccu CLK_SS>;
};
```

- **Register base:** `0x01c15000`, size `0x1000`.
- **Compatible:** `allwinner,sun4i-a10-crypto`.
- Hardware accelerator for AES, DES, SHA-1, MD5, and PRNG.  Allwinner calls
  this the "Security System" (SS).
- **FreeBSD support:** **Not supported.**  No dedicated crypto driver exists.

---

### SATA (AHCI)

```dts
ahci: sata@1c18000 {
    compatible = "allwinner,sun4i-a10-ahci";
    reg        = <0x01c18000 0x1000>;
    interrupts = <56>;
    clocks     = <&ccu CLK_AHB_SATA>, <&ccu CLK_SATA>;
    status     = "disabled";
};
```

- **Register base:** `0x01c18000`, size `0x1000`.
- **Compatible:** `allwinner,sun4i-a10-ahci`.
- SATA II (3 Gbps) controller based on a stripped-down AHCI interface.
- **Cubieboard usage:** The Cubieboard has a **SATA connector** on the board
  edge (data + power).  This is one of its distinguishing features among
  single-board computers of its era and makes it viable as a small NAS or
  server.
- **FreeBSD support:** **Supported.**  The `ahci(4)` driver works with this
  controller.  SATA is a common root filesystem location for FreeBSD on the
  Cubieboard.

---

### Interrupt Controller

```dts
intc: interrupt-controller@1c20400 {
    compatible          = "allwinner,sun4i-a10-ic";
    reg                 = <0x01c20400 0x400>;
    interrupt-controller;
    #interrupt-cells    = <1>;
};
```

- **Register base:** `0x01c20400`, size `0x400`.
- **Compatible:** `allwinner,sun4i-a10-ic`.
- Simple flat interrupt controller (not GIC); each interrupt is identified by
  a single cell (the IRQ number).  This is the default `interrupt-parent` for
  the entire tree.
- **FreeBSD support:** **Supported.**  The `aw_intc` driver handles interrupt
  dispatch.

---

### Pin Controller (GPIO) -- pio@1c20800

```dts
pio: pinctrl@1c20800 {
    compatible          = "allwinner,sun4i-a10-pinctrl";
    reg                 = <0x01c20800 0x400>;
    interrupts          = <28>;
    clocks              = <&ccu CLK_APB0_PIO>, <&osc24M>, <&osc32k>;
    gpio-controller;
    interrupt-controller;
    #gpio-cells         = <3>;
    #interrupt-cells    = <3>;
};
```

- **Register base:** `0x01c20800`, size `0x400`.
- **Compatible:** `allwinner,sun4i-a10-pinctrl`.
- Manages pin multiplexing for all GPIO ports (PA through PI) and provides
  GPIO and GPIO-interrupt functionality.
- **FreeBSD support:** **Supported** via `aw_gpio`.

#### Key Pin Groups

The following named pin configurations are defined in this file and referenced
by peripheral nodes:

| Label | Pins | Function | Cubieboard relevance |
|-------|------|----------|---------------------|
| `emac_pins` | PA0--PA16 (17 pins) | EMAC (10/100 Ethernet MII) | **Essential** -- primary network |
| `mmc0_pins` | PF0--PF5 (6 pins, 30 mA, pull-up) | MMC0 (SD card) | **Essential** -- boot device |
| `uart0_pb_pins` | PB22, PB23 | UART0 (serial console) | **Essential** -- debug console |
| `uart0_pf_pins` | PF2, PF4 | UART0 alternate (shared with MMC0!) | Alternate routing; conflicts with SD |
| `uart1_pins` | PA10, PA11 | UART1 | Available on expansion header |
| `i2c0_pins` | PB0, PB1 | I2C bus 0 | AXP209 PMIC connection |
| `i2c1_pins` | PB18, PB19 | I2C bus 1 | Expansion header |
| `i2c2_pins` | PB20, PB21 | I2C bus 2 | Expansion header |
| `ir0_rx_pins` | PB4 | IR receiver 0 | IR receiver on some boards |
| `ir0_tx_pins` | PB3 | IR transmitter 0 | -- |
| `ir1_rx_pins` | PB23 | IR receiver 1 | -- |
| `ir1_tx_pins` | PB22 | IR transmitter 1 | -- |
| `can0_ph_pins` | PH20, PH21 | CAN bus | -- |
| `pwm0_pin` | PB2 | PWM channel 0 | -- |
| `pwm1_pin` | PI3 | PWM channel 1 | -- |
| `spdif_tx_pin` | PB13 | S/PDIF audio out | -- |
| `spi0_pi_pins` | PI11, PI12, PI13 | SPI0 data | -- |
| `spi0_cs0_pi_pin` | PI10 | SPI0 chip-select 0 | -- |
| `spi1_pins` | PI17, PI18, PI19 | SPI1 data | -- |
| `spi1_cs0_pin` | PI16 | SPI1 chip-select 0 | -- |
| `spi2_pb_pins` | PB15, PB16, PB17 | SPI2 data (port B variant) | -- |
| `spi2_pc_pins` | PC20, PC21, PC22 | SPI2 data (port C variant) | -- |
| `spi2_cs0_pb_pin` | PB14 | SPI2 CS0 (port B) | -- |
| `spi2_cs0_pc_pins` | PC19 | SPI2 CS0 (port C) | -- |
| `ps2_ch0_pins` | PI20, PI21 | PS/2 channel 0 | -- |
| `ps2_ch1_ph_pins` | PH12, PH13 | PS/2 channel 1 | -- |
| `csi1_8bits_pg_pins` | PG0--PG11 | Camera (CSI1) 8-bit | -- |
| `csi1_24bits_ph_pins` | PH0--PH27 | Camera (CSI1) 24-bit | -- |
| `csi1_clk_pg_pin` | PG1 | Camera (CSI1) clock | -- |

---

### Timers

```dts
timer@1c20c00 {
    compatible = "allwinner,sun4i-a10-timer";
    reg        = <0x01c20c00 0x90>;
    interrupts = <22>, <23>, <24>, <25>, <67>, <68>;
    clocks     = <&osc24M>;
};
```

- **Register base:** `0x01c20c00`, size `0x90`.
- **Compatible:** `allwinner,sun4i-a10-timer`.
- Six hardware timer channels, clocked from the 24 MHz oscillator.
- **FreeBSD support:** **Supported** via `aw_timer`.

---

### Watchdog

```dts
wdt: watchdog@1c20c90 {
    compatible = "allwinner,sun4i-a10-wdt";
    reg        = <0x01c20c90 0x10>;
    interrupts = <24>;
    clocks     = <&osc24M>;
};
```

- **Register base:** `0x01c20c90`, size `0x10`.
- **Compatible:** `allwinner,sun4i-a10-wdt`.
- Hardware watchdog timer.  If not kicked within the timeout period, it resets
  the SoC.
- **FreeBSD support:** **Supported** via `aw_wdog`.

---

### RTC

```dts
rtc: rtc@1c20d00 {
    compatible = "allwinner,sun4i-a10-rtc";
    reg        = <0x01c20d00 0x20>;
    interrupts = <24>;
};
```

- **Register base:** `0x01c20d00`, size `0x20`.
- **Compatible:** `allwinner,sun4i-a10-rtc`.
- On-chip real-time clock with alarm interrupt.  Battery-backed if Vbat is
  supplied (the Cubieboard has a battery header for this).
- **FreeBSD support:** **Supported** via `aw_rtc`.

---

### PWM

```dts
pwm: pwm@1c20e00 {
    compatible = "allwinner,sun4i-a10-pwm";
    reg        = <0x01c20e00 0xc>;
    clocks     = <&osc24M>;
    #pwm-cells = <3>;
    status     = "disabled";
};
```

- **Register base:** `0x01c20e00`, size `0x0c` (12 bytes).
- **Compatible:** `allwinner,sun4i-a10-pwm`.
- Two PWM channels; commonly used for backlight control or fan speed.
- **FreeBSD support:** Supported via `aw_pwm`.

---

### Audio

#### S/PDIF

```dts
spdif: spdif@1c21000 {
    compatible = "allwinner,sun4i-a10-spdif";
    reg        = <0x01c21000 0x400>;
    interrupts = <13>;
    clocks     = <&ccu CLK_APB0_SPDIF>, <&ccu CLK_SPDIF>;
    dmas       = <&dma SUN4I_DMA_NORMAL 2>, <&dma SUN4I_DMA_NORMAL 2>;
    status     = "disabled";
};
```

- **Register base:** `0x01c21000`, size `0x400`.
- **Compatible:** `allwinner,sun4i-a10-spdif`.
- Digital audio output (S/PDIF).
- **FreeBSD support:** **Not supported.**

#### I2S

```dts
i2s0: i2s@1c22400 {
    compatible = "allwinner,sun4i-a10-i2s";
    reg        = <0x01c22400 0x400>;
    interrupts = <16>;
    clocks     = <&ccu CLK_APB0_I2S0>, <&ccu CLK_I2S0>;
    dmas       = <&dma SUN4I_DMA_NORMAL 3>, <&dma SUN4I_DMA_NORMAL 3>;
    status     = "disabled";
};
```

- **Register base:** `0x01c22400`, size `0x400`.
- **Compatible:** `allwinner,sun4i-a10-i2s`.
- I2S (Inter-IC Sound) bus for external DAC/ADC connections.
- **FreeBSD support:** **Not supported.**

#### Analog Audio Codec

```dts
codec: codec@1c22c00 {
    compatible = "allwinner,sun4i-a10-codec";
    reg        = <0x01c22c00 0x40>;
    interrupts = <30>;
    clocks     = <&ccu CLK_APB0_CODEC>, <&ccu CLK_CODEC>;
    dmas       = <&dma SUN4I_DMA_NORMAL 19>, <&dma SUN4I_DMA_NORMAL 19>;
    status     = "disabled";
};
```

- **Register base:** `0x01c22c00`, size `0x40`.
- **Compatible:** `allwinner,sun4i-a10-codec`.
- Integrated analog audio codec with headphone and mic inputs.
- **Cubieboard:** The 3.5 mm headphone jack connects to this codec.
- **FreeBSD support:** **Not supported.**

---

### IR Receivers (ir0, ir1)

| Instance | Register base | Interrupt | RX pin | TX pin |
|----------|---------------|-----------|--------|--------|
| `ir0` | `0x01c21800` | 5 | PB4 | PB3 |
| `ir1` | `0x01c21c00` | 6 | PB23 | PB22 |

- **Compatible (both):** `allwinner,sun4i-a10-ir`.
- Consumer infrared receiver/transmitter.  Commonly used with remote controls.
- **FreeBSD support:** **Not supported.**

---

### LRADC (Low-Resolution ADC)

```dts
lradc: lradc@1c22800 {
    compatible = "allwinner,sun4i-a10-lradc-keys";
    reg        = <0x01c22800 0x100>;
    interrupts = <31>;
    status     = "disabled";
};
```

- **Register base:** `0x01c22800`, size `0x100`.
- **Compatible:** `allwinner,sun4i-a10-lradc-keys`.
- Low-resolution ADC typically used to read resistor-ladder button inputs
  (e.g. volume up/down on tablet boards).
- **FreeBSD support:** **Not supported.**

---

### SID (Security ID / eFuse)

```dts
sid: eeprom@1c23800 {
    compatible = "allwinner,sun4i-a10-sid";
    reg        = <0x01c23800 0x10>;
};
```

- **Register base:** `0x01c23800`, size `0x10`.
- **Compatible:** `allwinner,sun4i-a10-sid`.
- 128-bit one-time-programmable fuse containing a unique chip ID.  Useful for
  generating stable MAC addresses.
- **FreeBSD support:** Supported via `aw_sid`.

---

### Resistive Touch Panel / Thermal Sensor

```dts
rtp: rtp@1c25000 {
    compatible              = "allwinner,sun4i-a10-ts";
    reg                     = <0x01c25000 0x100>;
    interrupts              = <29>;
    #thermal-sensor-cells   = <0>;
};
```

- **Register base:** `0x01c25000`, size `0x100`.
- **Compatible:** `allwinner,sun4i-a10-ts`.
- Serves double duty: resistive touchscreen controller and die temperature
  sensor (referenced by the `thermal-zones` node).
- **FreeBSD support:** Partial.  Temperature readout may work; touchscreen
  input is not supported.

---

### UARTs (uart0 -- uart7)

All eight UARTs use the Synopsys DesignWare APB UART IP:

| Instance | Register base | Interrupt | Clock | Cubieboard usage |
|----------|---------------|-----------|-------|-----------------|
| `uart0` | `0x01c28000` | 1 | `CLK_APB1_UART0` | **Serial debug console** (active on Cubieboard) |
| `uart1` | `0x01c28400` | 2 | `CLK_APB1_UART1` | Available on expansion header |
| `uart2` | `0x01c28800` | 3 | `CLK_APB1_UART2` | -- |
| `uart3` | `0x01c28c00` | 4 | `CLK_APB1_UART3` | -- |
| `uart4` | `0x01c29000` | 17 | `CLK_APB1_UART4` | -- |
| `uart5` | `0x01c29400` | 18 | `CLK_APB1_UART5` | -- |
| `uart6` | `0x01c29800` | 19 | `CLK_APB1_UART6` | -- |
| `uart7` | `0x01c29c00` | 20 | `CLK_APB1_UART7` | -- |

- **Compatible (all):** `snps,dw-apb-uart`.
- `reg-shift = <2>` and `reg-io-width = <4>` indicate 32-bit registers at
  4-byte spacing.
- **Cubieboard:** `uart0` is the primary serial console, exposed on the 4-pin
  header near the SATA connector.  The Cubieboard DTS enables it on
  `uart0_pb_pins` (PB22/PB23).
- **FreeBSD support:** **Supported.**  The standard `uart(4)` driver
  (`uart_dev_snps`) handles all eight UARTs.

---

### PS/2 Controllers (ps20, ps21)

| Instance | Register base | Interrupt | Pins |
|----------|---------------|-----------|------|
| `ps20` | `0x01c2a000` | 62 | PI20, PI21 |
| `ps21` | `0x01c2a400` | 63 | PH12, PH13 |

- **Compatible (both):** `allwinner,sun4i-a10-ps2`.
- Hardware PS/2 keyboard/mouse interfaces.  Rarely used on SBCs.
- **FreeBSD support:** **Not supported.**

---

### I2C Controllers (i2c0 -- i2c2)

| Instance | Register base | Interrupt | Pins | Cubieboard usage |
|----------|---------------|-----------|------|-----------------|
| `i2c0` | `0x01c2ac00` | 7 | PB0, PB1 | **AXP209 PMIC** |
| `i2c1` | `0x01c2b000` | 8 | PB18, PB19 | Expansion header |
| `i2c2` | `0x01c2b400` | 9 | PB20, PB21 | Expansion header |

- **Compatible (all):** `allwinner,sun4i-a10-i2c`.
- Standard I2C master controllers.
- **Cubieboard:** `i2c0` is critical -- it connects to the AXP209 power
  management IC, which controls all voltage rails and battery charging.
- **FreeBSD support:** **Supported** via `aw_iic` (also known as `iicbus`
  attachment).

---

### CAN Bus

```dts
can0: can@1c2bc00 {
    compatible = "allwinner,sun4i-a10-can";
    reg        = <0x01c2bc00 0x400>;
    interrupts = <26>;
    clocks     = <&ccu CLK_APB1_CAN>;
    status     = "disabled";
};
```

- **Register base:** `0x01c2bc00`, size `0x400`.
- **Compatible:** `allwinner,sun4i-a10-can`.
- CAN 2.0B controller.  Pins on PH20/PH21.
- **Cubieboard:** Not wired to any connector by default; requires custom
  hardware on the expansion header.
- **FreeBSD support:** **Not supported.**

---

### GPU -- Mali 400

```dts
mali: gpu@1c40000 {
    compatible = "allwinner,sun4i-a10-mali", "arm,mali-400";
    reg        = <0x01c40000 0x10000>;
    interrupts = <69>, <70>, <71>, <72>, <73>;
    interrupt-names = "gp", "gpmmu", "pp0", "ppmmu0", "pmu";
    clocks     = <&ccu CLK_AHB_GPU>, <&ccu CLK_GPU>;
    resets     = <&ccu RST_GPU>;
    assigned-clocks      = <&ccu CLK_GPU>;
    assigned-clock-rates = <384000000>;  /* 384 MHz */
};
```

- **Register base:** `0x01c40000`, size `0x10000` (64 KiB).
- **Compatible:** `allwinner,sun4i-a10-mali`, `arm,mali-400`.
- ARM Mali-400 MP1 GPU (one pixel processor, one geometry processor).
  Assigned a default clock rate of 384 MHz.
- **FreeBSD support:** **Not supported.**  FreeBSD has no Mali GPU driver.
  The GPU is non-functional under FreeBSD.

---

### Camera Interface (CSI)

```dts
csi1: csi@1c1d000 {
    compatible = "allwinner,sun4i-a10-csi1";
    reg        = <0x01c1d000 0x1000>;
    interrupts = <43>;
    clocks     = <&ccu CLK_AHB_CSI1>, <&ccu CLK_DRAM_CSI1>;
    resets     = <&ccu RST_CSI1>;
    status     = "disabled";
};
```

- **Register base:** `0x01c1d000`, size `0x1000`.
- **Compatible:** `allwinner,sun4i-a10-csi1`.
- Camera Serial Interface for connecting image sensors.  The Cubieboard does
  not have a camera connector.
- **FreeBSD support:** **Not supported.**

---

### PMU (Performance Monitoring Unit)

```dts
pmu {
    compatible = "arm,cortex-a8-pmu";
    interrupts = <3>;
};
```

- **Compatible:** `arm,cortex-a8-pmu`.
- ARM performance counters for profiling.
- **FreeBSD support:** Supported via `hwpmc(4)`.

---

## Peripheral Support Summary

| Peripheral | Compatible | Reg base | FreeBSD status | Cubieboard |
|-----------|------------|----------|---------------|------------|
| CPU (Cortex-A8) | `arm,cortex-a8` | -- | Supported | Yes |
| CCU (clocks) | `allwinner,sun4i-a10-ccu` | `0x01c20000` | Supported | Yes |
| Interrupt controller | `allwinner,sun4i-a10-ic` | `0x01c20400` | Supported | Yes |
| Pin controller | `allwinner,sun4i-a10-pinctrl` | `0x01c20800` | Supported | Yes |
| Timer | `allwinner,sun4i-a10-timer` | `0x01c20c00` | Supported | Yes |
| Watchdog | `allwinner,sun4i-a10-wdt` | `0x01c20c90` | Supported | Yes |
| RTC | `allwinner,sun4i-a10-rtc` | `0x01c20d00` | Supported | Yes |
| DMA | `allwinner,sun4i-a10-dma` | `0x01c02000` | Supported | Yes |
| EMAC (Ethernet) | `allwinner,sun4i-a10-emac` | `0x01c0b000` | Supported | Yes |
| MDIO | `allwinner,sun4i-a10-mdio` | `0x01c0b080` | Supported | Yes |
| MMC (SD card) | `allwinner,sun4i-a10-mmc` | `0x01c0f000` | Supported | Yes (mmc0) |
| SATA (AHCI) | `allwinner,sun4i-a10-ahci` | `0x01c18000` | Supported | Yes |
| USB EHCI | `allwinner,sun4i-a10-ehci` | `0x01c14000` | Supported | Yes |
| USB OHCI | `allwinner,sun4i-a10-ohci` | `0x01c14400` | Supported | Yes |
| USB OTG | `allwinner,sun4i-a10-musb` | `0x01c13000` | Supported | Yes |
| USB PHY | `allwinner,sun4i-a10-usb-phy` | `0x01c13400` | Supported | Yes |
| UART | `snps,dw-apb-uart` | `0x01c28000` | Supported | Yes (uart0) |
| I2C | `allwinner,sun4i-a10-i2c` | `0x01c2ac00` | Supported | Yes (i2c0) |
| SPI | `allwinner,sun4i-a10-spi` | `0x01c05000` | Supported | Header |
| PWM | `allwinner,sun4i-a10-pwm` | `0x01c20e00` | Supported | Header |
| SID (eFuse) | `allwinner,sun4i-a10-sid` | `0x01c23800` | Supported | Yes |
| PMU (perf) | `arm,cortex-a8-pmu` | -- | Supported | Yes |
| System control | `allwinner,sun4i-a10-system-control` | `0x01c00000` | Supported | Yes |
| Crypto engine | `allwinner,sun4i-a10-crypto` | `0x01c15000` | Not supported | -- |
| HDMI | `allwinner,sun4i-a10-hdmi` | `0x01c16000` | Not supported | Yes |
| Display engine | `allwinner,sun4i-a10-display-engine` | -- | Not supported | -- |
| TCON | `allwinner,sun4i-a10-tcon` | `0x01c0c000` | Not supported | -- |
| Display frontend | `allwinner,sun4i-a10-display-frontend` | `0x01e00000` | Not supported | -- |
| Display backend | `allwinner,sun4i-a10-display-backend` | `0x01e60000` | Not supported | -- |
| Video codec | `allwinner,sun4i-a10-video-engine` | `0x01c0e000` | Not supported | -- |
| Audio codec | `allwinner,sun4i-a10-codec` | `0x01c22c00` | Not supported | Yes |
| I2S | `allwinner,sun4i-a10-i2s` | `0x01c22400` | Not supported | -- |
| S/PDIF | `allwinner,sun4i-a10-spdif` | `0x01c21000` | Not supported | -- |
| IR | `allwinner,sun4i-a10-ir` | `0x01c21800` | Not supported | -- |
| NAND | `allwinner,sun4i-a10-nand` | `0x01c03000` | Not supported | Yes (4 GB) |
| CAN | `allwinner,sun4i-a10-can` | `0x01c2bc00` | Not supported | -- |
| Mali GPU | `arm,mali-400` | `0x01c40000` | Not supported | -- |
| PS/2 | `allwinner,sun4i-a10-ps2` | `0x01c2a000` | Not supported | -- |
| LRADC | `allwinner,sun4i-a10-lradc-keys` | `0x01c22800` | Not supported | -- |
| Camera (CSI) | `allwinner,sun4i-a10-csi1` | `0x01c1d000` | Not supported | -- |
| Thermal sensor | `allwinner,sun4i-a10-ts` | `0x01c25000` | Partial | Yes |

---

## Relationship to Board DTS

This `.dtsi` file defines all SoC hardware but leaves almost everything
`status = "disabled"`.  The board-specific file `sun4i-a10-cubieboard.dts`
includes this file and then:

1. **Enables peripherals** that are physically wired on the Cubieboard by
   setting `status = "okay"` on the appropriate nodes.
2. **Adds board-level nodes** such as:
   - Voltage regulators (AXP209 on `i2c0`)
   - The Ethernet PHY (on the `mdio` bus)
   - LED GPIO definitions
   - Card-detect GPIOs for `mmc0`
3. **Selects pin configurations** where alternatives exist (e.g.
   `uart0_pb_pins` rather than `uart0_pf_pins`).

This two-level architecture (SoC dtsi + board dts) means the SoC description
is shared across all A10 boards (Cubieboard, Hackberry, Mele A1000, etc.)
while board-specific wiring lives in one place.

---

## Cross-References

- [Board-specific DTS (sun4i-a10-cubieboard.dts)](sun4i-a10-cubieboard-dts.md) --
  Cubieboard board overlay that enables and configures peripherals from this
  dtsi.
- [GENERIC kernel config](GENERIC-arm-conf.md) -- FreeBSD ARM kernel
  configuration showing which drivers are compiled in.
- [Driver support matrix](../../kernel/driver-support-matrix.md) -- Full
  mapping of device tree compatible strings to FreeBSD driver status.
- [A10 memory map](../../hardware/a10-memory-map.md) -- Complete register
  address map for the Allwinner A10 SoC.
