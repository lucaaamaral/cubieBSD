# Build Environment Setup

## Overview

Building cubieBSD requires cross-compiling the FreeBSD operating system for the armv7 architecture and assembling a bootable SD card image.

The **recommended approach** is to run all build steps inside a **FreeBSD 14.2-RELEASE VM**. This provides the most reliable environment with all required tools available natively.

An **alternative approach** for Linux users is to run `buildworld`/`buildkernel` natively on the Linux host using FreeBSD's `tools/build/make.py` bootstrap wrapper, then use a FreeBSD VM only for the image assembly step. See the [Alternative: Native Linux Build](#alternative-native-linux-build) section below.

See [ADR-004](../../decisions/004-build-environment.md) for the build environment decision.

### What Requires FreeBSD?

The image assembly tools `makefs` and `mkimg` are FreeBSD-specific and have no Linux or macOS equivalents. These tools create the UFS and FAT filesystem images and partition the final disk image. A FreeBSD environment (VM, native, or remote) is required for this step.

FreeBSD's `buildworld`/`buildkernel` can also run on Linux hosts via the `tools/build/make.py` wrapper (see below), but the image assembly step always needs FreeBSD.

## Recommended Setup: FreeBSD VM

The recommended approach is to run **FreeBSD 14.2-RELEASE** in a virtual machine on your development machine.

### Choosing a VM Software

| Host OS         | Recommended VM Software                                     |
|-----------------|-------------------------------------------------------------|
| macOS           | UTM (uses Apple Hypervisor on Apple Silicon, QEMU on Intel) |
| Linux           | QEMU/KVM (via virt-manager or command line)                 |
| Windows         | Hyper-V, VirtualBox, or QEMU                                |

### VM Resource Requirements

| Resource  | Minimum | Recommended |
|-----------|---------|-------------|
| CPU Cores | 2       | 4+          |
| RAM       | 4 GB    | 8 GB        |
| Disk      | 30 GB   | 40 GB       |

The disk space requirement breaks down approximately as:

- **~5 GB**: FreeBSD source tree (`/usr/src`)
- **~10 GB**: Object files generated during `buildworld` and `buildkernel`
- **~5 GB**: Installed world (staging directory for the root filesystem)
- **~5-10 GB**: FreeBSD base installation + packages + swap
- **~5 GB**: Headroom for temporary files, logs, and working space

### Choosing the Right ISO

The ISO you download depends on your host machine's processor architecture:

- **ARM64 hosts (Apple Silicon Macs, ARM Linux machines)**: Use the **aarch64** (arm64) ISO.
  ```
  FreeBSD-14.2-RELEASE-aarch64-disc1.iso
  ```
  An aarch64 FreeBSD host can cross-compile armv7 binaries. The FreeBSD build system handles this cross-compilation transparently.

- **x86-64 hosts (Intel/AMD Macs, Intel/AMD Linux/Windows PCs)**: Use the **amd64** ISO.
  ```
  FreeBSD-14.2-RELEASE-amd64-disc1.iso
  ```
  An amd64 FreeBSD host can also cross-compile armv7 binaries.

Download from: https://download.freebsd.org/releases/

### VM Setup: macOS (UTM)

UTM is a free, open-source virtualization application for macOS. It uses Apple's Hypervisor framework on Apple Silicon and QEMU on Intel Macs.

Download from: https://mac.getutm.app or install via Homebrew:

```sh
brew install --cask utm
```

1. Open UTM and click **Create a New Virtual Machine**.
2. Select **Virtualize** (not Emulate) for best performance.
3. Choose **Other** as the operating system.
4. Browse to the downloaded FreeBSD ISO file.
5. Configure hardware:
   - CPU: 4+ cores
   - Memory: 8192 MB
   - Storage: 40 GB (or more)
6. Configure network: use **Shared Network** (NAT) for simplicity, or **Bridged** if you need the VM to be directly accessible on your local network.
7. Start the VM and proceed with the FreeBSD installer.

### VM Setup: Linux (QEMU/KVM)

QEMU/KVM provides near-native performance on Linux hosts with hardware virtualization support.

Install QEMU and virt-manager (Debian/Ubuntu):

```sh
sudo apt install qemu-system-x86 qemu-utils virt-manager
```

Or on Fedora/RHEL:

```sh
sudo dnf install qemu-kvm virt-manager
```

Create and start a FreeBSD VM:

```sh
# Create a disk image
qemu-img create -f qcow2 freebsd-build.qcow2 40G

# Boot from the FreeBSD ISO for installation
qemu-system-x86_64 \
  -enable-kvm \
  -m 8G \
  -smp 4 \
  -hda freebsd-build.qcow2 \
  -cdrom FreeBSD-14.2-RELEASE-amd64-disc1.iso \
  -boot d \
  -net nic \
  -net user,hostfwd=tcp::2222-:22
```

After installation, boot without the CD-ROM:

```sh
qemu-system-x86_64 \
  -enable-kvm \
  -m 8G \
  -smp 4 \
  -hda freebsd-build.qcow2 \
  -net nic \
  -net user,hostfwd=tcp::2222-:22
```

SSH into the VM:

```sh
ssh -p 2222 user@localhost
```

Alternatively, use **virt-manager** for a graphical VM management experience.

### FreeBSD Installation Notes

During the FreeBSD installation:

- Choose **Auto (ZFS)** or **Auto (UFS)** for disk partitioning. ZFS provides better data integrity but uses more memory. For a build VM, either is fine.
- Enable **sshd** during installation so you can SSH into the VM from your host.
- Create a regular user account and add it to the `wheel` group for `su` access.
- After installation, eject the ISO from the virtual drive settings.

## Installing Prerequisites

After the FreeBSD VM is installed and running, install the required packages:

```sh
# Update the package repository
pkg update

# Install required packages
pkg install git
```

For building U-Boot from source (required for EFI support), also install:

```sh
pkg install arm-none-eabi-gcc arm-none-eabi-binutils dtc swig python3
```

See [docs/boot/uboot-for-cubieboard.md](../boot/uboot-for-cubieboard.md) for U-Boot build instructions.

## Getting the FreeBSD Source

Clone the FreeBSD source tree for the 14.2-RELEASE branch:

```sh
git clone -b releng/14.2 https://git.freebsd.org/src.git /usr/src
```

This downloads approximately 1.5 GB of source code. The `releng/14.2` branch tracks the 14.2-RELEASE with security patches, making it the most appropriate branch for building a stable system.

Alternative: If you want the latest development code (not recommended for production):

```sh
git clone https://git.freebsd.org/src.git /usr/src    # main branch (current development)
```

## Configuring MAKEOBJDIRPREFIX

By default, the FreeBSD build system places object files in `/usr/obj`. If you want to use a different location (e.g., because `/usr` is on a small partition), set the `MAKEOBJDIRPREFIX` environment variable:

```sh
# Optional: redirect object files to a different location
export MAKEOBJDIRPREFIX=/build/obj
mkdir -p /build/obj
```

You can add this to your shell profile (`~/.profile` or `~/.shrc`) to make it persistent.

If you do not set `MAKEOBJDIRPREFIX`, the default `/usr/obj` will be used, which is fine in most cases.

## SSH Access from Host

For a more comfortable development experience, SSH into the FreeBSD VM from your host's terminal:

```sh
# From your host machine (replace IP with your VM's IP address)
ssh user@<vm-ip-address>

# If using QEMU with port forwarding:
ssh -p 2222 user@localhost
```

Find the VM's IP address by running `ifconfig` inside the FreeBSD VM.

You can also set up SSH key authentication for passwordless access:

```sh
ssh-copy-id user@<vm-ip-address>
```

## Shared Folders (Optional)

UTM supports shared folders between macOS and the FreeBSD VM using VirtIO-9p. QEMU supports similar functionality via 9p or SSHFS. This can be useful for transferring the final SD card image from the VM to your host for writing to a physical SD card. However, the shared folder should not be used for the build tree itself, as the performance over 9p is significantly worse than native disk I/O.

## Verifying the Environment

After setup, verify that everything is in place:

```sh
# Check FreeBSD version
uname -a
# Expected: FreeBSD ... 14.2-RELEASE ...

# Check source tree
ls /usr/src/Makefile
# Should exist

# Check available disk space
df -h /usr/obj
# Should have at least 10 GB free
```

## Alternative: Native Linux Build

Linux users can run `buildworld` and `buildkernel` natively using FreeBSD's `tools/build/make.py` bootstrap wrapper. This avoids VM overhead for the compilation step (which is the longest part of the build). A FreeBSD VM is still needed for image assembly (`makefs`/`mkimg`).

### How It Works

FreeBSD's source tree includes `tools/build/make.py`, which bootstraps a temporary FreeBSD-compatible toolchain from source. It uses the host's LLVM/Clang to cross-compile the FreeBSD build tools, then uses those tools to build the target system. This is not experimental — it is designed to work and is used by FreeBSD developers.

### Linux Host Prerequisites

Install LLVM/Clang on your Linux host:

```sh
# Debian/Ubuntu
sudo apt install clang lld llvm

# Fedora/RHEL
sudo dnf install clang lld llvm
```

Clone the FreeBSD source tree:

```sh
git clone -b releng/14.2 https://git.freebsd.org/src.git ~/freebsd-src
```

### Building with make.py

```sh
cd ~/freebsd-src

# Bootstrap the toolchain and build world
python3 tools/build/make.py --bootstrap-toolchain \
  TARGET=arm TARGET_ARCH=armv7 \
  -j$(nproc) buildworld

# Build kernel
python3 tools/build/make.py \
  TARGET=arm TARGET_ARCH=armv7 \
  KERNCONF=GENERIC \
  -j$(nproc) buildkernel
```

### Transferring Output to FreeBSD VM

After building on Linux, transfer the object directory to a FreeBSD VM for `installworld`/`installkernel`/`distribution` and image assembly:

```sh
# From the Linux host, transfer the output to the FreeBSD VM
rsync -avz /usr/obj/ user@freebsd-vm:/usr/obj/
rsync -avz ~/freebsd-src/ user@freebsd-vm:/usr/src/
```

Then inside the FreeBSD VM, run `installworld`, `installkernel`, `distribution`, and the image assembly steps as documented in `docs/build/cross-compilation.md` and `docs/build/sd-card-image.md`.

### Caveats

- `tools/build/make.py` is better tested for amd64 and aarch64 targets. armv7 is supported but less frequently exercised.
- Image assembly (`makefs`, `mkimg`) must still be done on FreeBSD. There is no Linux equivalent.
- This approach requires maintaining two environments (Linux host + FreeBSD VM), adding workflow complexity.

## Next Steps

Once the build environment is set up, proceed to:

- `docs/build/cross-compilation.md` for the actual build commands
- `docs/build/rootfs-creation.md` for configuring the root filesystem
- `docs/build/sd-card-image.md` for assembling the final SD card image

## Decision Reference

The decision to use a FreeBSD VM (with a native Linux build as an alternative) is documented in [ADR-004](../../decisions/004-build-environment.md).
