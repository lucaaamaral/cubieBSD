# Driver Support Matrix

This document provides a comprehensive table of hardware peripherals on the Cubieboard (Allwinner A10) and their driver support status in FreeBSD 14.2.

## Support Status Legend

- **Working**: Driver exists, is functional, and has been tested on the Cubieboard or equivalent A10 hardware.
- **Partial**: Driver exists but has limited functionality, known issues, or has not been fully tested.
- **NOT SUPPORTED**: No FreeBSD driver exists for this peripheral.

## Driver Support Table

| Peripheral | Driver | Status | Notes |
|---|---|---|---|
| SD/MMC | aw_mmc, mmcsd | Working | Primary boot device. A bug affecting A10 MMC was fixed in 2015 (revision 283253). The driver supports 4-bit bus width and SD/SDHC/SDXC cards. Source: `sys/arm/allwinner/aw_mmc.c`. |
| SATA | ahci | Working | SATA 2.0 (3 Gbps) via the A10's integrated AHCI controller. The Cubieboard exposes a standard SATA data + power connector. Useful for attaching SSDs or HDDs for storage-intensive workloads. Source: `sys/dev/ahci/`. |
| USB Host | ehci, ohci | Working | Two USB-A 2.0 host ports. EHCI provides high-speed (480 Mbps) and OHCI provides full-speed/low-speed support. Both are fully functional for keyboards, storage devices, network adapters, etc. Source: `sys/dev/usb/controller/`. |
| USB OTG | musb | Partial | The mini-USB OTG port supports dual-role mode (host and device). The `musb` driver (Mentor Graphics USB OTG) is present but the OTG role-switching functionality needs additional testing on A10. USB gadget/device mode may have limitations. Source: `sys/dev/usb/controller/musb_otg.c`. |
| Ethernet | emac | Working | 10/100 Mbps Ethernet via the A10's integrated EMAC controller with an external MII PHY. Adequate for most embedded and server use cases. Gigabit Ethernet is not available on this SoC. Source: `sys/arm/allwinner/if_emac.c`. |
| UART | uart, uart_ns8250 | Working | UART0 is the primary serial console (115200 baud, 3.3V TTL). Multiple UARTs are available on the expansion headers. The UART driver is well-tested and essential for development and debugging. Source: `sys/dev/uart/`. |
| GPIO | gpio, gpioled | Working | Full GPIO support including the two user LEDs (green on PH20, blue on PH21). GPIO pins can be accessed via `/dev/gpioc0` and LEDs via `/dev/led/`. The `gpioctl` utility can be used for manual pin manipulation. Source: `sys/arm/allwinner/aw_gpio.c`. |
| I2C | iicbus, twsi | Working | I2C bus 0 is used for communication with the AXP209 PMIC. Additional I2C buses are available on the expansion headers for connecting external sensors, EEPROMs, and other I2C peripherals. Source: `sys/arm/allwinner/aw_twsi.c`. |
| SPI | spibus | Working | SPI0 is enabled in the Device Tree. Can be used for connecting SPI flash, displays, ADCs, and other SPI peripherals via the expansion header. Source: `sys/dev/spibus/`. |
| Watchdog | aw_wdog | Working | Hardware watchdog timer. If enabled, it will reset the system if the watchdog is not serviced within the configured timeout period. Useful for ensuring system recovery from hangs. Source: `sys/arm/allwinner/aw_wdog.c`. |
| RTC | aw_rtc | Working | On-chip real-time clock. Maintains time across reboots if a battery is connected to the RTC battery pins. Without a battery, time must be set via NTP on each boot. Source: `sys/arm/allwinner/aw_rtc.c`. |
| Thermal | aw_thermal | Working | Temperature sensor integrated into the SoC. Allows monitoring the die temperature via `sysctl dev.aw_thermal`. Useful for thermal throttling and system health monitoring. Source: `sys/arm/allwinner/aw_thermal.c`. |
| DMA | a10_dmac | Working | 16-channel DMA controller for the A10. Used internally by other drivers (MMC, SPI, audio) for efficient data transfer without CPU involvement. Not typically accessed directly by users. Source: `sys/arm/allwinner/a10_dmac.c`. |
| IR Receiver | aw_cir | Working | Infrared remote control receiver. Can receive signals from standard consumer IR remotes (NEC, RC5, RC6 protocols). Useful for media center or kiosk applications. Source: `sys/arm/allwinner/aw_cir.c`. |
| Audio Codec | a10_codec / sound | Working | Integrated analog audio codec with line-out and mic-in. Provides basic audio output capability. The driver integrates with FreeBSD's sound subsystem and appears as a standard PCM audio device. Source: `sys/arm/allwinner/a10_codec.c`. |
| PMIC | axp209 | Working | AXP209 Power Management IC connected via I2C. Manages voltage regulators (DCDC2 for CPU, DCDC3 for internal, LDO1 for RTC, LDO2 for AVCC), battery charging (if applicable), and power button events. Source: `sys/arm/allwinner/axp209.c`. |
| NAND Flash | -- | NOT SUPPORTED | The Cubieboard has onboard NAND flash, but **no FreeBSD driver exists** for the Allwinner A10 NAND controller. NAND flash cannot be used for storage. Boot and storage must use the SD card slot or SATA. |
| Display Engine | -- | Partial | Basic framebuffer support may be available through the `vt` (virtual terminal) subsystem, but the Allwinner A10 Display Engine (DE) is not fully supported. There is no hardware-accelerated 2D or compositing support. |
| HDMI | -- | Partial | HDMI output on the A10 is not fully functional in FreeBSD. While the HDMI connector is physically present, the driver support for HDMI initialization, mode setting, and audio over HDMI is incomplete. Serial console is the reliable display output method. |
| Crypto (AES/DES) | -- | NOT SUPPORTED | The A10 includes a hardware cryptographic acceleration engine (Security System), but no FreeBSD driver exists to expose it. Cryptographic operations use software implementations only. |
| CedarX VPU | -- | NOT SUPPORTED | The A10's CedarX Video Processing Unit handles hardware video encoding and decoding. There is no FreeBSD driver. Video processing must be done in software, which is impractical on the A10's single Cortex-A8 core. |
| Mali 400 GPU | -- | NOT SUPPORTED | The A10 includes an ARM Mali 400 MP1 GPU. There is no open-source FreeBSD driver for this GPU. The Mali 400 only has a proprietary Linux driver from ARM. No 3D graphics acceleration is available. |

## Source Tree Locations

The Allwinner-specific drivers are primarily located in:

```
sys/arm/allwinner/          # Allwinner platform code and SoC-specific drivers
sys/arm/allwinner/a10/      # A10-specific files
sys/dev/                    # Generic device drivers (USB, AHCI, UART, etc.)
sys/dts/arm/                # Device Tree source files
```

Key files for Cubieboard support:

| File | Description |
|------|-------------|
| `sys/arm/allwinner/aw_mmc.c` | SD/MMC controller driver |
| `sys/arm/allwinner/if_emac.c` | EMAC Ethernet driver |
| `sys/arm/allwinner/aw_gpio.c` | GPIO controller driver |
| `sys/arm/allwinner/aw_twsi.c` | I2C (TWI) controller driver |
| `sys/arm/allwinner/aw_wdog.c` | Watchdog timer driver |
| `sys/arm/allwinner/aw_rtc.c` | Real-time clock driver |
| `sys/arm/allwinner/aw_thermal.c` | Thermal sensor driver |
| `sys/arm/allwinner/a10_dmac.c` | DMA controller driver |
| `sys/arm/allwinner/aw_cir.c` | IR receiver driver |
| `sys/arm/allwinner/a10_codec.c` | Audio codec driver |
| `sys/arm/allwinner/axp209.c` | AXP209 PMIC driver |
| `sys/dev/usb/controller/musb_otg.c` | USB OTG driver |
| `sys/dts/arm/sun4i-a10-cubieboard.dts` | Cubieboard Device Tree source |

## Known Issues

1. **USB OTG role switching**: The `musb` driver may not reliably switch between host and device modes at runtime. If OTG functionality is needed, it should be tested thoroughly.
2. **HDMI output**: Do not rely on HDMI for console output. Always use serial console (UART0) for reliable access.
3. **NAND flash**: This is the most significant hardware limitation. The onboard 4GB NAND flash is completely inaccessible. All storage must use SD card or SATA.
4. **Thermal throttling**: While temperature monitoring works, automatic frequency scaling and thermal throttling may not be fully implemented for the A10.
5. **Audio quality**: The integrated audio codec provides basic functionality but may have noise or quality issues compared to external USB audio devices.

## References

- FreeBSD ARM Allwinner Wiki: https://wiki.freebsd.org/arm/Allwinner
- FreeBSD Hardware Notes: https://www.freebsd.org/releases/14.2R/hardware/
- Allwinner A10 User Manual (public documentation)
