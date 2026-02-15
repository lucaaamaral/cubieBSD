# Phase 2: Cross-Compilation Toolchain

## Goal

Set up a working FreeBSD build environment and successfully cross-compile FreeBSD world and kernel for armv7.

## Prerequisites

- Phase 1 completed (understand the boot chain)
- A development machine (macOS, Linux, or Windows) with at least 40 GB free disk space
- Internet connection for downloading FreeBSD ISO and source

## Steps

### 2.1 Set Up a FreeBSD VM

Set up a FreeBSD 14.2-RELEASE VM on your development machine. The VM software depends on your host OS:

| Host OS | VM Software |
|---------|-------------|
| macOS   | UTM         |
| Linux   | QEMU/KVM    |
| Windows | Hyper-V     |

See `docs/build/build-environment-setup.md` for detailed instructions for each host OS.

VM requirements:
- RAM: 8 GB (minimum 4 GB)
- CPU: 4+ cores
- Disk: 40 GB (minimum 30 GB)
- Network: NAT

Download the appropriate FreeBSD 14.2-RELEASE ISO:
- ARM64 hosts (Apple Silicon): `FreeBSD-14.2-RELEASE-aarch64-disc1.iso`
- x86-64 hosts (Intel/AMD): `FreeBSD-14.2-RELEASE-amd64-disc1.iso`
- Mirror: `https://download.freebsd.org/releases/`

Install FreeBSD with default settings.

### 2.2 Set Up Build Environment

Inside the FreeBSD VM:

```sh
# Install prerequisites
pkg install git

# Clone FreeBSD source (14.2 release branch)
git clone -b releng/14.2 https://git.freebsd.org/src.git /usr/src

# Verify source tree
ls /usr/src/sys/arm/conf/GENERIC
```

### 2.3 Build World

```sh
cd /usr/src

# Set object directory (optional, keeps source tree clean)
export MAKEOBJDIRPREFIX=/usr/obj

# Build world (all userland programs and libraries)
make -j$(sysctl -n hw.ncpu) TARGET=arm TARGET_ARCH=armv7 buildworld
```

Expected time: 1-3 hours depending on CPU and cores.

### 2.4 Build Kernel

```sh
# Build kernel with GENERIC config
make -j$(sysctl -n hw.ncpu) TARGET=arm TARGET_ARCH=armv7 KERNCONF=GENERIC buildkernel
```

Expected time: 15-30 minutes.

### 2.5 Verify Build Output

```sh
# Check that kernel was built
ls /usr/obj/usr/src/arm.armv7/sys/GENERIC/kernel

# Check that DTB was built
ls /usr/obj/usr/src/arm.armv7/sys/GENERIC/modules/usr/src/sys/modules/dtb/allwinner/sun4i-a10-cubieboard.dtb
```

## Alternative: Native Linux Build

Linux users can optionally run `buildworld`/`buildkernel` natively on the Linux host using `tools/build/make.py`, then use the FreeBSD VM only for image assembly. See `docs/build/build-environment-setup.md` for details on this approach.

## Options & Decisions

- Build environment: FreeBSD VM (on any host OS) — see [ADR-004](../decisions/004-build-environment.md)
- Kernel config: GENERIC — see [ADR-005](../decisions/005-kernel-config.md)

## Expected Outcomes

- A working FreeBSD VM with the 14.2 source tree
- Successful `buildworld` for armv7
- Successful `buildkernel` with GENERIC config
- Kernel binary and DTB files in the object directory

## Known Risks

- Build failure due to insufficient disk space (need ~10 GB for objects)
- Build failure due to insufficient memory (need at least 2 GB)
- Source tree checkout may take 30+ minutes on slow connections
- First buildworld is slow; subsequent builds are faster (incremental)

## Verification

```sh
# Kernel exists
file /usr/obj/usr/src/arm.armv7/sys/GENERIC/kernel
# Should show: ELF 32-bit LSB executable, ARM

# DTB exists
file /usr/obj/usr/src/arm.armv7/sys/GENERIC/modules/usr/src/sys/modules/dtb/allwinner/sun4i-a10-cubieboard.dtb
```

## Log Template

Copy to `log/phase2-results.md` when implementing:

```markdown
# Phase 2 Results: Cross-Compilation

## Date

## What Was Done

## What Worked

## What Didn't Work

## Deviations from Roadmap

## Lessons Learned

## Artifacts Produced

## Time Spent
```
