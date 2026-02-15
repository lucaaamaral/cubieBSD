# Cross-Compilation

## Overview

Cross-compilation is the process of building software on one architecture (the **host**) for a different architecture (the **target**). For cubieBSD, the host is a FreeBSD system (amd64 or aarch64) and the target is armv7 (the Cubieboard's Cortex-A8 processor).

The FreeBSD build system natively supports cross-compilation through the `TARGET` and `TARGET_ARCH` variables.

## Build Variables

| Variable | Value | Description |
|----------|-------|-------------|
| `TARGET` | `arm` | Selects the ARM architecture family |
| `TARGET_ARCH` | `armv7` | Selects the ARMv7 sub-architecture (Cortex-A8 compatible) |
| `KERNCONF` | `GENERIC` | Uses the GENERIC kernel configuration, which includes `SOC_ALLWINNER_A10` |
| `-j` | `$(sysctl -n hw.ncpu)` | Parallel build using all available CPU cores |

## Full Build Sequence

The build consists of two main phases: **buildworld** (userland) and **buildkernel** (kernel). Both must be performed before installation.

### Step 1: Build World (Userland)

```sh
cd /usr/src
make -j$(sysctl -n hw.ncpu) TARGET=arm TARGET_ARCH=armv7 buildworld
```

This compiles:
- The cross-compiler toolchain (GCC or Clang targeting armv7)
- All userland libraries (libc, libm, libpthread, etc.)
- All userland programs (/bin, /sbin, /usr/bin, /usr/sbin)
- System headers and static libraries

**Estimated time**: 1.5 - 3 hours on a 4-core VM with 8 GB RAM.

### Step 2: Build Kernel

```sh
cd /usr/src
make -j$(sysctl -n hw.ncpu) TARGET=arm TARGET_ARCH=armv7 KERNCONF=GENERIC buildkernel
```

This compiles:
- The GENERIC kernel with `SOC_ALLWINNER_A10` support
- All kernel modules
- Device Tree Blobs (DTBs) for supported boards, including `sun4i-a10-cubieboard.dtb`

**Estimated time**: 20 - 45 minutes on a 4-core VM.

### Total Build Time

Expect **2 to 4 hours** for a complete `buildworld` + `buildkernel` on a VM with 4 CPU cores and 8 GB RAM. Subsequent rebuilds are faster if the object directory is preserved, as the build system uses incremental compilation.

## Installing to a Staging Directory

After building, the compiled system must be installed to a staging directory that will become the root filesystem of the SD card image. Do **not** install to the host system's root (`/`).

```sh
# Define the staging directory
export DESTDIR=/path/to/staging

# Create the staging directory
mkdir -p $DESTDIR

# Install userland
make TARGET=arm TARGET_ARCH=armv7 DESTDIR=$DESTDIR installworld

# Install kernel and DTBs
make TARGET=arm TARGET_ARCH=armv7 DESTDIR=$DESTDIR KERNCONF=GENERIC installkernel

# Create system configuration files (/etc, /var, etc.)
make TARGET=arm TARGET_ARCH=armv7 DESTDIR=$DESTDIR distribution
```

### What Each Target Does

- **`installworld`**: Installs all compiled userland binaries, libraries, and headers into `$DESTDIR`. This populates `/bin`, `/sbin`, `/lib`, `/usr/bin`, `/usr/sbin`, `/usr/lib`, `/usr/include`, and other standard directories.

- **`installkernel`**: Installs the kernel binary to `$DESTDIR/boot/kernel/kernel` and all kernel modules to `$DESTDIR/boot/kernel/`. It also installs Device Tree Blobs to `$DESTDIR/boot/dtb/`, including `sun4i-a10-cubieboard.dtb`.

- **`distribution`**: Creates the initial system configuration files. This includes `/etc/rc.conf`, `/etc/passwd`, `/etc/group`, `/etc/fstab` (empty template), `/var/` directory structure, and other files that are not part of `installworld` but are required for a functional system. This target is essential -- without it, the system will not boot correctly because critical configuration files will be missing.

## Common Errors and Solutions

### Insufficient Disk Space

```
*** Error: not enough space in /usr/obj
```

The object directory needs approximately 10 GB of free space. Solutions:
- Increase the VM's disk size
- Set `MAKEOBJDIRPREFIX` to a directory on a larger filesystem
- Clean previous build artifacts: `make TARGET=arm TARGET_ARCH=armv7 cleanworld`

### Missing Source Tree

```
*** Error: cannot open /usr/src/Makefile
```

The FreeBSD source tree is not checked out. Clone it:
```sh
git clone -b releng/14.2 https://git.freebsd.org/src.git /usr/src
```

### MAKEOBJDIRPREFIX Errors

```
*** Error: MAKEOBJDIRPREFIX must be an absolute path
```

Ensure `MAKEOBJDIRPREFIX` is set to an absolute path (starting with `/`), not a relative path. Also ensure the directory exists:
```sh
export MAKEOBJDIRPREFIX=/build/obj
mkdir -p /build/obj
```

### Stale Object Directory

If a build fails midway and subsequent builds produce strange errors, clean the object directory and rebuild:

```sh
# Clean everything (will require a full rebuild)
make TARGET=arm TARGET_ARCH=armv7 cleanworld
make TARGET=arm TARGET_ARCH=armv7 cleandir

# Then rebuild
make -j$(sysctl -n hw.ncpu) TARGET=arm TARGET_ARCH=armv7 buildworld
make -j$(sysctl -n hw.ncpu) TARGET=arm TARGET_ARCH=armv7 KERNCONF=GENERIC buildkernel
```

### Permission Errors During Install

The `installworld`, `installkernel`, and `distribution` targets create files owned by `root`. You must run them as root:

```sh
sudo make TARGET=arm TARGET_ARCH=armv7 DESTDIR=$DESTDIR installworld
sudo make TARGET=arm TARGET_ARCH=armv7 DESTDIR=$DESTDIR KERNCONF=GENERIC installkernel
sudo make TARGET=arm TARGET_ARCH=armv7 DESTDIR=$DESTDIR distribution
```

## Build Output Locations

After a successful build, the key output files are:

| File | Location |
|------|----------|
| Kernel | `/usr/obj/usr/src/arm.armv7/sys/GENERIC/kernel` |
| Kernel modules | `/usr/obj/usr/src/arm.armv7/sys/GENERIC/*.ko` |
| DTBs | `/usr/obj/usr/src/arm.armv7/sys/GENERIC/dtbs/` |
| World (userland) | Distributed across `/usr/obj/usr/src/arm.armv7/` |

These are intermediate build artifacts. The actual files you will use are those installed into `$DESTDIR` by the install targets.

## Incremental Builds

After making changes to the source (e.g., kernel configuration or a driver), you do not need to rebuild everything:

```sh
# Rebuild only the kernel (much faster than buildworld)
make -j$(sysctl -n hw.ncpu) TARGET=arm TARGET_ARCH=armv7 KERNCONF=GENERIC buildkernel
```

If you have only changed userland programs and not the kernel, you can rebuild only the world:

```sh
make -j$(sysctl -n hw.ncpu) TARGET=arm TARGET_ARCH=armv7 buildworld
```

However, if you change system headers or libraries, both world and kernel should be rebuilt to ensure consistency.

## Next Steps

After cross-compilation, proceed to:

- `docs/build/rootfs-creation.md` for configuring the root filesystem
- `docs/build/sd-card-image.md` for assembling the final bootable SD card image
