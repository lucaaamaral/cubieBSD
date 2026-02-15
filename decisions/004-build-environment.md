# ADR-004: Build Environment

## Status

Accepted (revised)

## Context

Building cubieBSD requires cross-compiling FreeBSD for armv7 and assembling an SD card image. The build environment must provide:

1. **Cross-compilation**: Running `buildworld` and `buildkernel` with `TARGET=arm TARGET_ARCH=armv7`
2. **Image assembly**: Running `makefs` and `mkimg` to create filesystem images and partition layouts
3. **U-Boot build**: Cross-compiling U-Boot with `arm-none-eabi-gcc`

The key technical constraint is that **image assembly tools (`makefs`, `mkimg`) are FreeBSD-specific** — they are not available on Linux, macOS, or Windows. However, FreeBSD's `buildworld`/`buildkernel` can run on non-FreeBSD hosts using the `tools/build/make.py` bootstrap wrapper, which builds a temporary FreeBSD-compatible toolchain from source.

This ADR evaluates build environment options in a host-OS agnostic way.

## Options Considered

### Option A: FreeBSD VM (on any host OS)

Run FreeBSD 14.2-RELEASE as a virtual machine on macOS, Linux, or Windows.

- **Pros:**
  - Full FreeBSD environment — all tools available natively (`make`, `makefs`, `mkimg`, ports/packages)
  - Most reliable: no compatibility issues with the FreeBSD build system
  - Works on any host OS: UTM on macOS, QEMU/KVM on Linux, Hyper-V or VirtualBox on Windows
  - Well-documented and widely used approach for FreeBSD development
  - Snapshots available for rollback

- **Cons:**
  - Requires ~40 GB disk space for the VM
  - Build performance depends on host CPU and allocated VM resources
  - Initial VM setup takes some time

### Option B: Native build on Linux with `tools/build/make.py`

Run `buildworld`/`buildkernel` natively on the Linux host using FreeBSD's bootstrap build wrapper, then use a lightweight FreeBSD VM only for image assembly (`makefs`/`mkimg`).

FreeBSD's `tools/build/make.py` bootstraps a FreeBSD-compatible toolchain from the source tree, enabling `buildworld` and `buildkernel` to run on a Linux host with LLVM/Clang installed. This is not experimental — it is designed to work and is used by FreeBSD developers.

- **Pros:**
  - Faster builds — no VM overhead for the heavy compilation step
  - Host-native editor, terminal, and tooling
  - Reduces VM usage to just image assembly (a fast step)

- **Cons:**
  - Split workflow: build on Linux, assemble image in FreeBSD VM
  - `make.py` is less tested for armv7 targets than for amd64/aarch64
  - Still requires a FreeBSD environment for `makefs`/`mkimg` (image assembly)
  - Requires LLVM/Clang installed on the Linux host

### Option C: Native build on macOS with `tools/build/make.py`

Same approach as Option B but on macOS.

- **Pros:**
  - No VM overhead for compilation
  - Host-native tooling

- **Cons:**
  - `make.py` on macOS with armv7 targets is less tested than on Linux
  - Known to have issues with armv7 kernel builds specifically
  - Still requires a FreeBSD VM for image assembly
  - Requires LLVM from Homebrew

### Option D: Native FreeBSD machine

Install FreeBSD on dedicated physical hardware or use an existing FreeBSD workstation/server.

- **Pros:**
  - No VM overhead — fastest possible builds
  - All tools available natively
  - Most direct development experience

- **Cons:**
  - Requires dedicated hardware or existing FreeBSD installation
  - Less convenient if FreeBSD is not your primary OS

### Option E: Remote FreeBSD server

SSH to a remote FreeBSD machine (cloud instance, lab server, etc).

- **Pros:**
  - Potentially faster builds on dedicated hardware
  - No local resource usage

- **Cons:**
  - Requires access to a remote FreeBSD machine
  - Network dependency
  - Harder to iterate on SD card images (need to transfer files)

### Option F: Docker cross-compilation images

Use Docker images that provide FreeBSD cross-compilation toolchains (e.g., `empterdose/freebsd-cross-build`).

- **Pros:**
  - Lightweight compared to a full VM
  - Quick to set up

- **Cons:**
  - These images provide cross-compilation toolchains (Clang + FreeBSD sysroot) for building individual binaries — they do NOT support FreeBSD's full `buildworld`/`buildkernel` workflow
  - No `makefs`/`mkimg` for image assembly
  - On macOS, Docker itself runs a Linux VM, adding a layer of indirection
  - Not a viable replacement for a FreeBSD build environment

## Decision

**Option A: FreeBSD VM** (recommended default)

A FreeBSD VM provides the most reliable and complete build environment. All FreeBSD tools are available natively — `buildworld`, `buildkernel`, `makefs`, `mkimg`, and the ports collection. This works on any host OS:

| Host OS | Recommended VM Software                                      |
|---------|--------------------------------------------------------------|
| macOS   | UTM (uses Apple Hypervisor on Apple Silicon, QEMU on Intel)  |
| Linux   | QEMU/KVM (via virt-manager or command line)                  |
| Windows | Hyper-V, VirtualBox, or QEMU                                 |

**Option B (Linux native build + FreeBSD VM for image assembly)** is a valid alternative for Linux users who want faster compilation. Use `tools/build/make.py --bootstrap-toolchain` for `buildworld`/`buildkernel`, then transfer the output to a lightweight FreeBSD VM for the `makefs`/`mkimg` image assembly step.

## Consequences

- Set up a FreeBSD 14.2-RELEASE VM on your host OS (macOS, Linux, or Windows)
- Download the appropriate FreeBSD ISO: aarch64 for Apple Silicon Macs, amd64 for Intel/AMD hosts
- Configure the VM with: 4+ CPU cores, 4-8 GB RAM, 40 GB disk
- Inside the VM: install git, clone FreeBSD source, build and assemble the SD card image
- Transfer the completed SD card image to the host for writing to a physical SD card
- Linux users may optionally use `tools/build/make.py` for native builds (see `docs/build/build-environment-setup.md` for details)
