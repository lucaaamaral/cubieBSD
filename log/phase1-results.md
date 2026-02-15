# Phase 1 Results: Boot Chain

## Date

2026-02-13

## What Was Done

### Build System

Created a Docker-based build pipeline for U-Boot cross-compilation on macOS:

- `scripts/Dockerfile.uboot-build` — Ubuntu 24.04 container with `gcc-arm-none-eabi`
  and build dependencies
- `scripts/build-image.sh` — Automated script that clones U-Boot, configures, builds
  inside Docker, downloads FreeBSD GENERICSD image, and assembles the final SD card
  image
- `.artifacts/` directory structure for caching downloads and build outputs

### U-Boot Build

Built U-Boot v2026.01 from source for the Cubieboard (Allwinner A10) with:

```
Cubieboard_defconfig
+ CONFIG_EFI_LOADER=y
+ CONFIG_EFI_GRUB_ARM32_WORKAROUND=y
```

`Cubieboard_defconfig` also enables by default:
- `CONFIG_VIDEO_SUNXI=y` (HDMI display driver)
- `CONFIG_VIDEO_HDMI=y`
- `CONFIG_VIDEO_DT_SIMPLEFB=y` (simple-framebuffer DT node for OS)
- `CONFIG_CONSOLE_MUX=y`

### FreeBSD Image

Downloaded FreeBSD 14.3-RELEASE GENERICSD armv7 pre-built image and overlaid the
Cubieboard-specific U-Boot at the 8KB offset (sector 16) where the A10 BROM expects
the eGON.BT0 header.

### First Boot

Flashed `cubiebsd.img` to SD card and booted the Cubieboard. FreeBSD boots
successfully, confirmed via SSH over Ethernet.

## What Worked

- Docker-based cross-compilation on macOS (Apple Silicon) — clean, reproducible builds
- U-Boot eGON header verification (hexdump check for magic bytes)
- FreeBSD 14.3 GENERICSD image boots on the Cubieboard with custom U-Boot
- SSH access to the running FreeBSD system via Ethernet (DHCP)
- The `dd` overlay approach — writing U-Boot at 8KB into the GENERICSD image without
  affecting the MBR, FAT partition, or UFS root partition

## What Didn't Work

### Build Failure 1: macOS Make Too Old

macOS ships GNU Make 3.81 which cannot build U-Boot. Switched to Docker-based build.

### Build Failure 2: Missing gnutls Header

U-Boot's `mkeficapsule` tool requires `libgnutls28-dev`. Added to Dockerfile.

### Build Failure 3: `make mrproper` Fails on SPL Directory

A leftover `SPL/` directory from a failed macOS-native build attempt caused
`make mrproper` to fail. Fixed by using `git clean -fdx` instead.

### Build Failure 4: FreeBSD 14.2 Download 404

FreeBSD 14.2-RELEASE was removed from the mirrors. Updated to 14.3-RELEASE.

### Boot Failure 1: NAND Fallback (Missing ARM32 Workaround)

First boot fell through to the NAND Android image. Root cause:
`CONFIG_EFI_GRUB_ARM32_WORKAROUND=y` was not set. This option flushes CPU data and
instruction caches before launching an EFI application. Without it, `loader.efi`
executes stale/corrupted instructions from cache and crashes, causing the BROM to
fall through to NAND on subsequent reset.

The Kconfig for this option has `default n if ARCH_SUNXI`, so it must be explicitly
enabled even though it is critical for 32-bit ARM EFI boot.

### HDMI: U-Boot Video Initialization Failure (Fixed)

Initially, no HDMI output appeared at any stage. Root cause: U-Boot's HDMI detection
logic was shutting down the display before FreeBSD could use it.

In `drivers/video/sunxi/sunxi_display.c:1145`, the shutdown condition is:

```c
if ((hpd || edid) && !hdmi_present) {
    sunxi_hdmi_shutdown();
}
```

With default settings (`hpd=1, edid=1`), if the HDMI cable isn't detected fast enough
during early boot (Hot Plug Detection fails) and EDID I2C read also fails, U-Boot
shuts down the HDMI controller entirely. The video device probe returns `-EINVAL`,
so no EFI GOP is registered and no `simple-framebuffer` device tree node is created.

**Fix**: Patched the compiled-in U-Boot environment with
`video-mode=sunxi:1024x768-24@60,monitor=dvi,hpd=0,edid=0`. With both `hpd=0` and
`edid=0`, the shutdown condition becomes `(0 || 0) && true = false`, so HDMI stays
active unconditionally with the default 1024x768@60 resolution.

After this fix, the UART log confirms: `Setting up a 1024x768 dvi console (overscan 0x0)`.

### HDMI: Kernel Framebuffer Driver Missing (Open)

With U-Boot video working, the FreeBSD loader displays text on HDMI via EFI GOP.
However, once the kernel starts, the screen goes blank:

```
VT: init without driver.
uart0: console (115384,n,8,1)
```

The HDMI display pipeline has three stages:

1. **U-Boot** (works): Initializes HDMI, allocates framebuffer at `0x7e000000`,
   registers EFI GOP, injects `simple-framebuffer` DT node.
2. **FreeBSD loader** (works): Uses EFI GOP to draw text on HDMI.
3. **FreeBSD kernel** (fails): After `ExitBootServices()`, EFI services are gone.
   The kernel needs its own framebuffer driver.

Two kernel drivers could consume the framebuffer:

- `vt_efifb` — reads EFI GOP data. Compiled into GENERIC but **does not work on
  ARM32** (FreeBSD's ARM32 EFI support lacks runtime services).
- `vt_simplefb` — reads the `simple-framebuffer` DT node. **Not compiled into
  GENERIC armv7.** Only enabled for arm64 (`sys/arm64/conf/std.dev`).

This is not a U-Boot resource-release issue. U-Boot intentionally leaves the HDMI
hardware running and passes framebuffer info via the device tree — this is the
standard `simple-framebuffer` protocol. The kernel simply needs the `vt_simplefb`
driver to map the framebuffer address that U-Boot already set up.

**Evidence**:
- FDT dump: `framebuffer@7e000000` with `compatible = "simple-framebuffer"` exists
- `kldstat -v | grep simplefb` — empty (driver not compiled in)
- `dmesg | grep efi` — empty (no EFI runtime on ARM32)

**Fix**: Requires a custom kernel build with `device vt_simplefb` added to the
kernel configuration. See Phase 2.

## Deviations from Roadmap

Phase 1 in the roadmap was study-only. We proceeded directly to implementation
because the documentation was already comprehensive and the pre-built GENERICSD
image approach minimized risk — no need to build FreeBSD from source.

Key deviations:
- Used FreeBSD 14.3 instead of 14.2 (mirror availability)
- Used Docker for U-Boot cross-compilation instead of native macOS toolchain
- Used U-Boot v2026.01 instead of v2025.10 (docs reference)

## Lessons Learned

1. **`CONFIG_EFI_GRUB_ARM32_WORKAROUND` is critical and non-obvious.** The Kconfig
   defaults it to `n` for sunxi boards despite being required for EFI boot. Without
   it, loader.efi silently crashes from stale cache. This should be prominently
   documented.

2. **The GENERICSD image does not include board-specific U-Boot.** The 8KB–1MB gap
   between the MBR and the first partition is where U-Boot lives, and `dd` with
   `bs=1024 seek=8 conv=notrunc` surgically patches just that area.

3. **FreeBSD ARM32 HDMI requires `vt_simplefb`.** The `vt_efifb` driver doesn't work
   on ARM32 (no EFI runtime services). U-Boot can provide HDMI via the
   `simple-framebuffer` device tree protocol, but the GENERIC armv7 kernel doesn't
   include the `vt_simplefb` driver. A custom kernel build is required.

6. **U-Boot HDMI detection is aggressive about shutting down.** With `hpd=1` or
   `edid=1`, if the monitor doesn't respond fast enough during early boot, U-Boot
   disables HDMI entirely. Use `hpd=0,edid=0` in the compiled-in environment to
   force unconditional HDMI output.

7. **UART via Arduino Uno works for debugging.** With the Arduino's RESET held to
   GND, pins are relabeled: Cubieboard TX connects to Arduino pin 1 (labeled "TX",
   which is the USB-serial chip's RX). The Cubieboard's 3.3V logic is compatible
   with the Uno's 5V ATmega16U2.

4. **Docker-based builds are essential on macOS.** The native macOS toolchain (Make
   3.81, missing headers) cannot build U-Boot. A purpose-built Docker image provides
   a consistent, reproducible environment.

5. **FreeBSD mirror versions rotate.** Pin to a specific version but be prepared to
   update when older releases are removed from mirrors.

## Artifacts Produced

| Artifact | Location |
|----------|----------|
| U-Boot binary | `.artifacts/u-boot/u-boot-sunxi-with-spl.bin` (578 KB) |
| FreeBSD GENERICSD image | `.artifacts/download/FreeBSD-14.3-RELEASE-arm-armv7-GENERICSD.img.xz` (489 MB) |
| Final SD card image | `.artifacts/image/cubiebsd.img` (5.0 GB) |
| Docker build image | `cubiebsd-uboot-builder` (local Docker image) |
| Build script | `scripts/build-image.sh` |
| Dockerfile | `scripts/Dockerfile.uboot-build` |

## Time Spent

~4 hours (including build iterations, debugging, and documentation updates)
