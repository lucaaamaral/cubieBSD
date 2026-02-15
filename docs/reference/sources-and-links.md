# Sources and Reference Links

Master index of all external resources used in the cubieBSD project.

## Allwinner A10 SoC

### Datasheets & Manuals
- [A10 Datasheet v1.21 (PDF)](https://dl.linux-sunxi.org/A10/A10%20Datasheet%20-%20v1.21%20%282012-04-06%29.pdf) — Pin descriptions, electrical characteristics, package
- [A10 User Manual v1.20 Decrypted (PDF)](http://dl.linux-sunxi.org/A10/A10%20User%20Manual%20-%20v1.20%20%282012-04-09%2C%20DECRYPTED%29.pdf) — Register-level documentation for all peripherals (~500 pages)

### linux-sunxi.org Wiki
- [A10 Overview](https://linux-sunxi.org/A10) — SoC specifications, peripherals, errata
- [BROM](https://linux-sunxi.org/BROM) — Boot ROM internals, memory addresses, FEL fallback
- [Boot Process](https://linux-sunxi.org/Boot_Process) — Complete boot sequence documentation
- [Bootable SD Card](https://linux-sunxi.org/Bootable_SD_card) — SD card sector layout and partitioning
- [FEL](https://linux-sunxi.org/FEL) — USB-based boot/debug protocol
- [EGON](https://linux-sunxi.org/EGON) — eGON boot header format
- [NAND](https://linux-sunxi.org/NAND) — NAND flash controller and proprietary format
- [U-Boot](https://linux-sunxi.org/U-Boot) — U-Boot for sunxi platforms
- [Cubieboard](https://linux-sunxi.org/Cubietech_Cubieboard) — Board-specific documentation
- [FEL/USB Boot](https://linux-sunxi.org/FEL/USBBoot) — FEL USB boot procedure
- [CCM Registers](http://linux-sunxi.org/A10/CCM) — Clock Control Module register reference

## Cubieboard Hardware

### Official Sources
- [CubieTech Product Page](http://www.cubietech.com/product-detail/cubieboard1/) — Official specs and description
- [CubieBoard Official Site](http://cubieboard.org/) — Project homepage
- [CubieBoard Model CB1](http://cubieboard.org/model/cb1/) — Model-specific page
- [CubieBoard Documentation Portal](http://docs.cubieboard.org/resources) — Official docs and resources
- [CubieBoard Downloads](http://cubieboard.org/download/) — Firmware, tools, schematics

### Schematics & Design Files
- [cubieboard_schematic_2012-08-08.pdf](datasheets/cubieboard_schematic_2012-08-08.pdf) — Board schematic (included in this repository)
- [Block Diagram (PDF)](https://shop.boxtec.ch/pub/iteadstudio/cubieboard_block_diagram.pdf)
- [Introduction to Cubieboard (PDF)](https://www.sigmaelectronica.net/manuals/introduction_to_cubieboard.pdf)

### Community
- [CubieBoard Forums](http://www.cubieforums.com/)
- [CubieBoard GitHub Organization](https://github.com/cubieboard)
- [Waveshare Cubieboard Wiki](https://www.waveshare.com/wiki/Cubieboard)

## FreeBSD

### Official Documentation
- [FreeBSD/ARM Project](https://www.freebsd.org/platforms/arm/) — ARM platform overview
- [FreeBSD ARM Wiki](https://wiki.freebsd.org/arm) — Architecture support status
- [FreeBSD Allwinner Wiki](https://wiki.freebsd.org/arm/Allwinner) — Allwinner SoC support details
- [FreeBSD ARM SD Image](https://wiki.freebsd.org/arm/SDImage) — SD card image layout
- [FreeBSD Handbook](https://docs.freebsd.org/en/books/handbook/) — General FreeBSD documentation
- [FreeBSD ARM Developer Wiki](https://wiki-dev.freebsd.org/arm) — Developer resources

### Source Code
- [FreeBSD Allwinner Drivers](https://github.com/freebsd/freebsd-src/tree/main/sys/arm/allwinner) — Kernel driver source
- [GENERIC ARM Config](https://github.com/freebsd/freebsd-src/blob/releng/14.2/sys/arm/conf/GENERIC) — Kernel configuration
- [sun4i-a10-cubieboard.dts](https://github.com/freebsd/freebsd-src/blob/main/sys/contrib/device-tree/src/arm/allwinner/sun4i-a10-cubieboard.dts) — Device tree source

### Ports
- [u-boot-cubieboard on FreshPorts](https://www.freshports.org/sysutils/u-boot-cubieboard/) — FreeBSD U-Boot port (v2025.10)

### Release Images
- FreeBSD 14.2-RELEASE armv7 GENERICSD: `https://download.freebsd.org/releases/arm/armv7/ISO-IMAGES/14.2/`

### Community Guides
- [FreeBSD on CubieBoard2](https://www.cambus.net/freebsd-on-the-cubieboard2/) — Installation walkthrough
- [Reviving Cubieboard with FreeBSD](https://mcuer.sikamo.net/blog/reviving-cubieboard-with-freebsd/) — Modern FreeBSD on CB1
- [Porting FreeBSD to ARM Part 1](https://www.bidouilliste.com/blog/2015/11/27/Porting-FreeBSD-to-a-new-ARM-Board-Part-1/) — Boot process
- [Porting FreeBSD to ARM Part 2](https://www.bidouilliste.com/blog/2015/11/28/Porting-FreeBSD-to-a-new-ARM-Board-Part-2/) — Device tree
- [Porting FreeBSD to ARM Part 3](https://www.bidouilliste.com/blog/2016/02/10/Porting-FreeBSD-to-a-new-ARM-Board-Part-3/) — Driver development
- [Embedded FreeBSD Images](https://freebsdfoundation.org/our-work/journal/browser-based-edition/storage-and-filesystems/embedded-freebsd-rolling-your-own-images/) — makefs/mkimg guide
- [Cross-Compilation Guide](https://www.siberoloji.com/how-to-cross-compile-software-for-arm-architecture-on-freebsd-operating-system/)

## U-Boot

- [U-Boot Allwinner sunxi](https://docs.u-boot.org/en/stable/board/allwinner/sunxi.html) — Official sunxi documentation
- [U-Boot Allwinner Index](https://docs.u-boot.org/en/stable/board/allwinner/index.html) — All Allwinner boards
- [u-boot-sunxi GitHub](https://github.com/linux-sunxi/u-boot-sunxi) — Legacy sunxi U-Boot fork
- [u-boot-sunxi Wiki](https://github.com/linux-sunxi/u-boot-sunxi/wiki) — Build instructions

## sunxi-tools

- [sunxi-tools GitHub](https://github.com/linux-sunxi/sunxi-tools) — FEL, NAND tools
- [sunxi-blobs](https://github.com/smaeul/sunxi-blobs) — Allwinner firmware binaries

## Other Operating Systems (Reference)

- [Armbian Cubieboard 1](https://www.armbian.com/cubieboard-1/) — Linux reference
- [Debian Wiki CubieBoard](https://wiki.debian.org/CubieBoard)
- [Arch Linux ARM Cubieboard](https://archlinuxarm.org/platforms/armv7/allwinner/cubieboard)
- [QEMU Cubieboard Support](https://www.qemu.org/docs/master/system/arm/cubieboard.html) — For testing
- [Haiku OS A10 Notes](https://www.haiku-os.org/docs/develop/kernel/arch/arm/allwinner_a10.html)

## Academic & Technical References

- [BSDCan 2010 FDT Paper (PDF)](https://www.bsdcan.org/2010/schedule/attachments/143_FreeBSD_FDT-paper.pdf)
- [BSDCan 2010 FDT Slides (PDF)](https://www.bsdcan.org/2010/schedule/attachments/136_FreeBSD_FDT-slides.pdf)
- [Device Tree Reference (elinux.org)](https://elinux.org/Device_Tree_Reference)
- [Linux Kernel sunxi Docs](https://docs.kernel.org/arch/arm/sunxi.html)
