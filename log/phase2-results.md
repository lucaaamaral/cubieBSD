# Phase 2 Results: HDMI Display

## Date

2026-02-14

## What Was Done

### HDMI Investigation

Debugged the complete HDMI display pipeline using SSH diagnostics and Arduino-based
UART serial console (115200 baud via `/dev/cu.usbmodem*`).

Identified that the display pipeline has three stages with a failure at stage 3:

1. **U-Boot** (works after fix): Initializes HDMI hardware at 1024x768, allocates
   framebuffer at `0x7e000000`, registers EFI GOP, injects `simple-framebuffer`
   device tree node. Confirmed via UART: `Setting up a 1024x768 dvi console`.

2. **FreeBSD loader** (works): Uses EFI GOP to render text on HDMI. Confirmed
   visually — loader menu and boot messages appear on screen.

3. **FreeBSD kernel** (fails): After `ExitBootServices()`, EFI services are gone.
   Kernel reports `VT: init without driver.` — no framebuffer backend attaches.

### U-Boot Video Fix

Initial builds had no HDMI output at all. The sunxi video driver's HDMI detection
logic (`drivers/video/sunxi/sunxi_display.c:1145`) shuts down HDMI if the monitor
isn't detected fast enough:

```c
if ((hpd || edid) && !hdmi_present) {
    sunxi_hdmi_shutdown();
    sunxi_display->monitor = sunxi_get_default_mon(false); // → none
}
```

With default `hpd=1,edid=1`, both Hot Plug Detection and EDID I2C reads fail during
early boot (timing issue), causing `(1||1) && true = true` → HDMI shutdown.

**Fix**: Patched `scripts/build-image.sh` to inject
`video-mode=sunxi:1024x768-24@60,monitor=dvi,hpd=0,edid=0` into U-Boot's compiled-in
default environment. With `hpd=0,edid=0`, the condition becomes `(0||0) && true = false`
→ HDMI stays active unconditionally.

### Kernel Framebuffer Analysis

The FreeBSD GENERIC armv7 kernel has two potential framebuffer drivers:

- `vt_efifb` — compiled in, but does not work on ARM32 (no EFI runtime services).
  `dmesg | grep efi` returns nothing.
- `vt_simplefb` — reads `simple-framebuffer` DT nodes. **Not compiled into GENERIC
  armv7.** Only enabled for arm64 in `sys/arm64/conf/std.dev`. The driver source at
  `sys/dev/vt/hw/simplefb/simplefb.c` uses `VT_DRIVER_DECLARE()` so it cannot be
  loaded as a kernel module — it must be compiled into the kernel.

The `simple-framebuffer` DT node exists (confirmed via
`strings /tmp/cubie.dtb | grep framebuffer` showing `framebuffer@7e000000`),
but no kernel driver consumes it.

### Custom System Build (From Source)

Created a Docker-based FreeBSD cross-compilation pipeline that builds the complete
system from source — no pre-built images needed:

- `scripts/Dockerfile.freebsd-kernel-build` — Ubuntu 24.04 with clang 18, lld, bmake,
  libncurses-dev, libmagic-dev
- `scripts/build-kernel.sh` — Downloads FreeBSD 14.3 source (src.txz), applies patches,
  runs `buildworld` + `buildkernel`, then `installworld` + `installkernel` + `distribution`
  into a rootfs staging directory. Configures fstab, rc.conf, loader.conf, ttys.
- `scripts/build-image.sh` — Builds U-Boot, then uses `makefs`/`mkimg` (built as FreeBSD
  bootstrap tools) to create a bootable SD card image from the rootfs.
- `scripts/CUBIEBOARD` — Custom kernel config: `include GENERIC` + `device vt_simplefb`
- `scripts/patches/simplefb-arm32-types.patch` — Fixes ARM32 type mismatch in simplefb.c

**Build approach**: Skip `_cross-tools` (which builds clang/lld from source, >4GB RAM).
Use the container's system clang 18 as both host and cross compiler via
`--host-compiler-type=clang --cross-bindir=/usr/bin`. Build sequence:
`_worldtmp` → `_legacy` → `_bootstrap-tools` → `_build-tools` → `buildworld` → `buildkernel`.
Then install to rootfs via `installworld` + `installkernel` + `distribution`.

**Key flags**: `--host-compiler-type=clang --cross-bindir=/usr/bin --no-clean`,
`-DWITHOUT_CLANG -DWITHOUT_LLD -DWITHOUT_CTF`, `NM=/usr/bin/nm OBJCOPY=/usr/bin/objcopy`
(needed because STRICT_TMPPATH excludes /usr/bin when _cross-tools is skipped).
`-DWITH_DISK_IMAGE_TOOLS_BOOTSTRAP` enables `makefs`/`mkimg` in `_bootstrap-tools`.

**ARM32 patch**: The `vt_simplefb` driver was written for arm64 and has a type mismatch
on ARM32 — `ofw_reg_to_paddr()` expects `bus_addr_t *` (unsigned long) but
`fb_info.fb_pbase` is `vm_paddr_t` (unsigned int). The patch uses a local `bus_addr_t`
variable and explicit cast.

**Image creation**: The SD card image is assembled using FreeBSD's own `makefs` and
`mkimg` tools (built as Linux host binaries during `_bootstrap-tools`). Layout:
FAT16 boot partition (32MB, contains `EFI/BOOT/BOOTARM.EFI`) + FreeBSD slice
(BSD disklabel with UFS2 root 3GB + 512MB swap) + U-Boot at 8KB offset.

**Result**: Complete FreeBSD system built from source. 11MB ARM ELF kernel with
`vt_simplefb` statically linked. Full userland rootfs. Bootable SD card image
(~3.5GB) ready to flash.

## What Worked

- Arduino Uno as UART adapter (RESET→GND, Cubieboard TX→Arduino pin 1 "TX")
- U-Boot `edid=0` fix enables HDMI unconditionally
- FreeBSD loader displays on HDMI via EFI GOP
- FDT dump from FreeBSD confirms U-Boot's simplefb DT node injection

## What Didn't Work

- Default U-Boot HDMI detection — HPD and EDID both fail during early boot
- `vt_efifb` — does not function on ARM32 FreeBSD
- `vt_simplefb` as loadable module — not possible (uses `VT_DRIVER_DECLARE`)

## Deviations from Roadmap

Phase 2 in the roadmap planned a FreeBSD VM for cross-compilation. Instead, we use
Docker on Linux (matching the U-Boot build pattern) with FreeBSD's `tools/build/make.py`
which bootstraps bmake and the cross-toolchain natively on Linux.

## Lessons Learned

1. **U-Boot's HDMI shutdown is aggressive.** Both `hpd` and `edid` options must be
   set to 0 to prevent HDMI from being disabled during early boot. Setting only
   `hpd=0` is insufficient — EDID failure still triggers shutdown.

2. **The `simple-framebuffer` protocol is a bootloader-to-OS handoff.** U-Boot
   intentionally leaves HDMI running and records the framebuffer address in the
   device tree. The OS driver just maps that memory — no hardware init needed.

3. **ARM32 EFI in FreeBSD is minimal.** `vt_efifb` exists but doesn't work because
   ARM32 lacks EFI runtime services. The `vt_simplefb` path via device tree is the
   correct approach for ARM32 boards.

4. **`vt_simplefb` uses `VT_DRIVER_DECLARE`, not `DRIVER_MODULE`.** This means it
   cannot be built as a loadable kernel module (kld). It must be compiled into the
   kernel, requiring a full kernel rebuild.

5. **FreeBSD can be cross-compiled on Linux.** Since FreeBSD 13.0, `tools/build/make.py`
   bootstraps bmake and the full cross-toolchain on Linux hosts.

6. **Skip `kernel-toolchain` when system clang is sufficient.** Building clang/lld from
   FreeBSD source requires >4GB RAM and takes hours. Using the container's system clang
   as cross-compiler (via `--cross-bindir=/usr/bin`) needs only minimal bootstrap tools
   and builds in minutes.

7. **STRICT_TMPPATH breaks tools when _cross-tools is skipped.** The FreeBSD kernel build
   restricts PATH to the build's temporary toolchain directory. When _cross-tools isn't
   built, `nm`, `objcopy`, `size`, and `strings` aren't in that directory — they must be
   passed explicitly as make variables.

8. **ARM32/arm64 type differences catch driver code.** `vm_paddr_t` is `unsigned int`
   on ARM32 but `unsigned long` on arm64. Drivers written for arm64 (like `vt_simplefb`)
   may need patches for ARM32 compilation with `-Werror`.

## Artifacts Produced

| Artifact | Location |
|----------|----------|
| SD card image | `.artifacts/image/cubiebsd.img` (~3.5GB) |
| Root filesystem | `.artifacts/rootfs/` (complete FreeBSD rootfs) |
| Kernel binary | `.artifacts/kernel/kernel` (11MB ARM ELF) |
| Kernel modules | `.artifacts/kernel/modules/` (.ko files) |
| Image tools | `.artifacts/tools/makefs`, `.artifacts/tools/mkimg` |
| Kernel config | `scripts/CUBIEBOARD` |
| System build script | `scripts/build-kernel.sh` |
| Image build script | `scripts/build-image.sh` |
| Build Dockerfile | `scripts/Dockerfile.freebsd-kernel-build` |
| ARM32 simplefb patch | `scripts/patches/simplefb-arm32-types.patch` |
| Serial boot log | `screenlog.0` (raw), `screenlog_clean.txt` (stripped ANSI) |

## Next Steps

Flash the SD card image and boot:

```sh
# Build the system (first run: ~1-2 hours)
./scripts/build-kernel.sh

# Create bootable image
./scripts/build-image.sh

# Flash to SD card (macOS)
diskutil list                  # find your SD card device
diskutil unmountDisk /dev/diskN
sudo dd if=.artifacts/image/cubiebsd.img of=/dev/rdiskN bs=1m
```

After boot, verify via serial console (115200 baud) or SSH:
- `uname -i` — should show `CUBIEBOARD`
- `dmesg | grep -i "simplefb\|vt"` — should show `vt_simplefb` attaching
- HDMI should display FreeBSD console login prompt

## Time Spent

~4 hours (HDMI investigation, U-Boot video fix, kernel build pipeline — 11 iterations)
