# Known Issues and Limitations

This document lists known hardware and software limitations for running FreeBSD
on the Cubieboard (Allwinner A10).

## Hardware Limitations

### NAND Flash Not Supported

The 4 GB on-board NAND flash has no FreeBSD driver. The Allwinner A10 NAND
controller at 0x01C03000 requires a dedicated kernel driver, ECC engine
integration, bad block management, and wear leveling -- none of which exist in
FreeBSD for this platform.

The NAND flash retains its factory contents (Android or Linux) and is not
usable by FreeBSD. Boot and root storage must use the SD card or SATA.

See [NAND Overview](../nand/nand-overview.md) and ADR-007 for details.

### Display Engine 2.0 Not Implemented

The Allwinner A10 Display Engine (DE) has no FreeBSD driver. There is no
framebuffer console, no desktop environment, and no GUI support. The system is
serial-console and SSH only.

### HDMI Partial Support

HDMI output on the A10 has partial support in FreeBSD. Basic output may work
with U-Boot initialization, but there is no accelerated graphics driver and no
reliable runtime mode switching.

### Mali 400 GPU Not Supported

The ARM Mali 400 MP2 GPU in the A10 SoC has no open-source kernel driver
suitable for FreeBSD. The proprietary ARM Mali driver is Linux-only. Mesa's
Lima driver targets Linux/DRM only.

### CedarX VPU Not Supported

The Allwinner CedarX video processing unit (hardware video decode/encode) has
no FreeBSD driver. Video playback must use software decoding, which the A10's
single Cortex-A8 core cannot handle at high resolutions.

### No Hardware Crypto Acceleration

The A10's security system (crypto engine) has no FreeBSD driver. Cryptographic
operations (OpenSSL, IPsec, etc.) use software implementations only.

### USB OTG May Need Testing

The A10's USB OTG port (micro-USB) can function as either host or device. OTG
support in FreeBSD on this platform may have edge cases. The dedicated USB
host ports (USB-A connectors) are well supported via EHCI/OHCI.

## Software Limitations

### A10 SoC in Maintenance-Only Mode

The Allwinner A10 (sun4i) has been in "maintenance only" mode in both Linux
and FreeBSD since approximately 2018. This means:

- No new features are being added
- Only critical bug fixes and security patches are applied
- Driver development effort has moved to newer Allwinner SoCs (A64, H5, H6, H616)
- Existing functionality is preserved but not enhanced

### SD Card Write Endurance

SD cards have limited write endurance. For a system that runs continuously,
take steps to reduce unnecessary writes:

```sh
# Mount root filesystem with noatime to avoid access time updates
# In /etc/fstab:
/dev/mmcsd0s2a  /  ufs  rw,noatime  1  1

# Use tmpfs for /tmp to avoid SD card writes for temporary files
# In /etc/fstab:
tmpfs  /tmp  tmpfs  rw,mode=1777  0  0
```

Also consider:

- Disabling swap on the SD card (or placing swap on SATA if available)
- Reducing syslog verbosity
- Using a high-endurance SD card (industrial grade if possible)

## Summary Table

| Feature | Status | Notes |
|---------|--------|-------|
| Serial console (UART) | Working | Primary interface |
| SD card boot | Working | Primary boot method |
| SATA | Working | Recommended for persistent storage |
| USB host (EHCI/OHCI) | Working | USB-A ports |
| Ethernet (EMAC/AWG) | Working | 10/100 Mbit |
| GPIO | Partial | Basic support via sysctl |
| NAND flash | Not supported | No FreeBSD driver |
| HDMI | Partial | Basic output only |
| Display Engine | Not supported | No framebuffer driver |
| Mali 400 GPU | Not supported | No open-source driver |
| CedarX VPU | Not supported | No FreeBSD driver |
| Crypto engine | Not supported | No FreeBSD driver |
| USB OTG | Untested | May have edge cases |
| I2C | Partial | Basic support |
| SPI | Partial | Basic support |
