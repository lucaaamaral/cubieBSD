# FreeBSD GENERIC ARM Kernel Configuration

> Source: `sys/arm/conf/GENERIC` from FreeBSD 14.2-RELEASE

## Overview

The GENERIC kernel configuration for FreeBSD ARM (armv7) includes support for all actively maintained ARM platforms. This document reproduces the full config and annotates every line relevant to the Cubieboard (Allwinner A10).

## Full Configuration

```
# GENERIC -- Generic kernel configuration file for FreeBSD/arm
#
# For more information on this file, please read the config(5) manual page,
# and/or the handbook section on Kernel Configuration Files:
#
#    https://docs.freebsd.org/en/books/handbook/kernelconfig/#kernelconfig-config
#
# The handbook is also available locally in /usr/share/doc/handbook
# if you've installed the doc distribution, otherwise always see the
# FreeBSD World Wide Web server (https://www.FreeBSD.org/) for the
# latest information.
#
# An exhaustive list of options and more detailed explanations of the
# device lines is also present in the ../../conf/NOTES and NOTES files.
# If you are in doubt as to the purpose or necessity of a line, check first
# in NOTES.

cpu         CPU_CORTEXA
machine     arm armv7
makeoptions CONF_CFLAGS=-mcpu=cortex-a8

options     SCHED_ULE           # ULE scheduler
options     PREEMPTION          # Enable kernel thread preemption
options     VIMAGE              # Subsystem virtualization, e.g. VNET
options     INET                # InterNETworking
options     INET6               # IPv6 communications protocols
options     TCP_OFFLOAD         # TCP offload
options     TCP_HHOOK           # hhook(9) framework for TCP
options     SCTP                # Stream Control Transmission Protocol
options     FFS                 # Berkeley Fast Filesystem
options     SOFTUPDATES         # Enable FFS soft updates support
options     UFS_ACL             # Support for access control lists
options     UFS_DIRHASH         # Improve performance on big directories
options     UFS_GJOURNAL        # Enable gjournal-based UFS journaling
options     QUOTA               # Enable disk quotas for UFS
options     NFSCL               # Network Filesystem Client
options     NFSD                # Network Filesystem Server
options     NFSLOCKD            # Network Lock Manager
options     NFS_ROOT            # NFS usable as /, requires NFSCL
options     MSDOSFS             # MSDOS Filesystem
options     CD9660              # ISO 9660 Filesystem
options     PROCFS              # Process filesystem (requires PSEUDOFS)
options     PSEUDOFS            # Pseudo-filesystem framework
options     TMPFS               # Efficient memory filesystem
options     GEOM_PART_GPT       # GUID Partition Tables
options     GEOM_PART_BSD       # BSD partition scheme
options     GEOM_PART_MBR       # MBR partition scheme
options     GEOM_LABEL          # Provides labelization
options     COMPAT_FREEBSD10    # Compatible with FreeBSD10
options     COMPAT_FREEBSD11    # Compatible with FreeBSD11
options     COMPAT_FREEBSD12    # Compatible with FreeBSD12
options     COMPAT_FREEBSD13    # Compatible with FreeBSD13
options     SCSI_DELAY=5000     # Delay (in ms) before probing SCSI
options     KTRACE              # ktrace(1) support
options     STACK               # stack(9) support
options     SYSVSHM             # SYSV-style shared memory
options     SYSVMSG             # SYSV-style message queues
options     SYSVSEM             # SYSV-style semaphores
options     _KPOSIX_PRIORITY_SCHEDULING # POSIX P1003_1B real-time extensions
options     PRINTF_BUFR_SIZE=128 # Prevent printf output being interspersed
options     KBD_INSTALL_CDEV    # install a CDEV entry in /dev
options     HWPMC_HOOKS         # Necessary kernel hooks for hwpmc(4)
options     AUDIT               # Security event auditing
options     CAPABILITY_MODE     # Capsicum capability mode
options     CAPABILITIES        # Capsicum capabilities
options     MAC                 # TrustedBSD Mandatory Access Control Framework
options     KDTRACE_HOOKS       # Kernel DTrace hooks
options     DDB                 # Support DDB
options     KDB                 # Enable kernel debugger support
options     INVARIANTS          # Enable calls of extra sanity checking
options     INVARIANT_SUPPORT   # Extra sanity checks of internal structures
options     WITNESS             # Enable checks to detect deadlocks and cycles
options     WITNESS_SKIPSPIN    # Don't run witness on spinlocks for speed
options     MALLOC_DEBUG_MAXZONES=8 # Separate malloc(9) zones
options     ALT_BREAK_TO_DEBUGGER # Enter debugger on keyboard break sequence
options     USB_DEBUG           # Enable usb debug support code
options     RACCT               # Resource accounting framework
options     RACCT_DEFAULT_TO_DISABLED # Set kern.racct.enable=0 by default
options     RCTL                # Resource limits

# FDT — Flattened Device Tree support
options     FDT
options     SOC_ALLWINNER_A10
options     SOC_ALLWINNER_A13
options     SOC_ALLWINNER_A20
options     SOC_ALLWINNER_A31
options     SOC_ALLWINNER_A31S
options     SOC_ALLWINNER_A83T
options     SOC_TI_AM335X
options     SOC_OMAP4
options     SOC_IMX6

# SoC-specific source file lists
files       "../allwinner/files.allwinner"
files       "../allwinner/a10/files.a10"
files       "../allwinner/a13/files.a13"
files       "../allwinner/a20/files.a20"
files       "../broadcom/bcm2835/files.bcm2835"
files       "../broadcom/bcm2835/files.bcm283x"
files       "../ti/am335x/files.am335x"
files       "../ti/omap4/files.omap4"
files       "../freescale/imx/files.imx6"

# Pseudo devices
device      crypto          # core crypto support
device      loop            # Network loopback
device      ether           # Ethernet support
device      vlan            # 802.1Q VLAN support
device      tuntap          # Packet tunnel
device      md              # Memory "disks"
device      gif             # IPv6 and IPv4 tunneling
device      firmware        # firmware assist module
device      pflog           # pf log interface
device      pf              # PF OpenBSD packet-filter firewall
device      bpf             # Berkeley packet filter

# Serial (UART) support
device      uart
device      uart_ns8250

# MMC/SD
device      mmc             # MMC/SD bus
device      mmcsd           # MMC/SD memory card
device      sdhci           # Generic PCI SD Host Controller

# ATA/SCSI peripherals
device      scbus           # SCSI bus (required for ATA/SCSI)
device      da              # Direct Access (SCSI disk, USB mass storage)
device      cd              # CD
device      pass            # Passthrough device (SCSI)

# SATA
device      ahci            # AHCI-compatible SATA controllers

# USB support
device      usb             # USB Bus (required)
device      ukbd            # Keyboard
device      umass           # Disks/Massstorage - requiresass and da
device      ehci            # EHCI USB interface
device      ohci            # OHCI USB interface
device      dwcotg          # DWC OTG controller

# USB Ethernet
device      axe             # ASIX Electronics USB Ethernet
device      axge            # ASIX Electronics USB Ethernet (GigE)
device      cdce            # Generic USB over Ethernet
device      smsc            # SMSC LAN95xx USB Ethernet
device      ure             # Realtek RTL8152/RTL8153 USB Ethernet

# USB Serial
device      ucom            # USB serial support
device      uslcom          # Silicon Labs CP2101/CP2102/CP2103
device      uplcom          # Prolific PL-2303
device      uftdi           # For FTDI usb serial

# I2C
device      iic
device      iicbus

# GPIO
device      gpio
device      gpioled
device      gpiobacklight

# Allwinner-specific devices
device      aw_wdog         # Allwinner watchdog
device      aw_rtc          # Allwinner RTC
device      aw_thermal      # Allwinner thermal sensor
device      aw_mmc          # Allwinner MMC controller
device      aw_gpio         # Allwinner GPIO controller
device      aw_i2c          # Allwinner I2C controller
device      aw_spi          # Allwinner SPI controller
device      aw_sid          # Allwinner Security ID fuses
device      aw_ir           # Allwinner IR receiver
device      aw_pwm          # Allwinner PWM
device      aw_ccu          # Allwinner clock control unit

# Allwinner network
device      emac            # 10/100 Ethernet (A10, A13, A20)
device      awg             # Gigabit Ethernet (H3, A64, etc.)

# Power management ICs
device      axp209          # AXP209 PMIC (Cubieboard A10/A20)
device      axp2xx          # AXP2xx family

# Framebuffer/console
device      vt
device      kbdmux
device      vt_efifb

# Sound
device      sound
device      a10_codec       # Allwinner A10 audio codec

# Misc
device      psci            # Power State Coordination Interface
device      cpufreq         # CPU frequency control
device      fdt_pinctrl     # FDT-based pin muxing

# Flattened Device Tree
options     FDT_DTB_STATIC
makeoptions FDT_DTS_FILE=sun4i-a10-cubieboard.dts
```

## Annotations for Cubieboard (Allwinner A10)

### CPU and Machine

| Line | Meaning |
|------|---------|
| `cpu CPU_CORTEXA` | Selects Cortex-A class CPU support. The A10 uses a Cortex-A8 core, which is covered by this option. |
| `machine arm armv7` | Targets 32-bit ARMv7 architecture. |
| `makeoptions CONF_CFLAGS=-mcpu=cortex-a8` | Tells the compiler to optimize for Cortex-A8 specifically. |

### SoC Selection

| Line | Meaning |
|------|---------|
| `options SOC_ALLWINNER_A10` | Enables all kernel code paths specific to the Allwinner A10 SoC. This is required for Cubieboard. |
| `files "../allwinner/a10/files.a10"` | Includes A10-specific source files in the kernel build (SATA, display engine, etc.). |
| `files "../allwinner/files.allwinner"` | Includes source files common to all Allwinner SoCs (MMC, GPIO, clocks, etc.). |

### Flattened Device Tree (FDT)

| Line | Meaning |
|------|---------|
| `options FDT` | Enables Flattened Device Tree support. ARM boards describe hardware via DTS files rather than BIOS/ACPI tables. The kernel reads the DTB (compiled DTS) at boot to discover devices. |
| `options FDT_DTB_STATIC` | Compiles a specific DTB into the kernel image itself, so it does not need to be loaded separately. |
| `makeoptions FDT_DTS_FILE=sun4i-a10-cubieboard.dts` | Selects the Cubieboard device tree as the statically compiled DTB. |

### Storage

| Line | Meaning |
|------|---------|
| `device ahci` | AHCI SATA controller driver. The A10 has a built-in SATA port exposed on the Cubieboard. |
| `device mmcsd` | SD/MMC memory card driver. Required to boot from the SD card slot. |
| `device aw_mmc` | Allwinner-specific MMC host controller driver. Talks to the A10's MMC hardware. |
| `device mmc` | MMC/SD bus layer (sits between mmcsd and aw_mmc). |

### Networking

| Line | Meaning |
|------|---------|
| `device emac` | Allwinner EMAC 10/100 Ethernet driver. This is the Ethernet controller on A10 and A20. |
| `device awg` | Allwinner Gigabit Ethernet driver for newer SoCs (H3, A64). Not used on Cubieboard but included in GENERIC. |

### USB

| Line | Meaning |
|------|---------|
| `device ehci` | Enhanced Host Controller Interface — USB 2.0 host. The A10 has two EHCI controllers. |
| `device ohci` | Open Host Controller Interface — USB 1.1 host. Companion controllers for EHCI. |
| `device dwcotg` | DesignWare OTG controller — handles the USB OTG port for dual-role (host/device) operation. |
| `device usb` | USB bus support (required base for all USB drivers). |

### Power Management

| Line | Meaning |
|------|---------|
| `device axp209` | Driver for the X-Powers AXP209 PMIC. On the Cubieboard, the AXP209 manages all power rails including CPU voltage (DCDC2), memory voltage (DCDC3), and peripheral LDOs. Connected via I2C at address 0x34. |

### Allwinner Platform Devices

| Line | Meaning |
|------|---------|
| `device aw_wdog` | Allwinner watchdog timer. Used for system reset and hang recovery. |
| `device aw_rtc` | Allwinner real-time clock. Maintains time across reboots (battery-backed on some boards). |
| `device aw_thermal` | Allwinner thermal sensor. Reads SoC die temperature for thermal management. |
| `device aw_gpio` | Allwinner GPIO controller. Manages pin multiplexing and digital I/O. |
| `device aw_i2c` | Allwinner I2C bus controller. Used to communicate with PMIC, sensors, etc. |
| `device aw_ir` | Allwinner infrared receiver. The Cubieboard has an IR receiver header. |
| `device aw_ccu` | Allwinner Clock Control Unit. Manages all SoC clocks (PLL, bus, peripheral). |

### Console and Display

| Line | Meaning |
|------|---------|
| `device uart` | UART serial port support. The Cubieboard exposes UART0 on header pins for serial console. |
| `device vt` | Virtual terminal — the FreeBSD console subsystem. |
| `device a10_codec` | Allwinner A10 analog audio codec driver. Drives the 3.5mm audio jack and line-in. |
