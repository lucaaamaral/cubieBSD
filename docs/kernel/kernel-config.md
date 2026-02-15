# Kernel Configuration

## GENERIC Kernel and the Cubieboard

Historically, the Cubieboard had its own standalone kernel configuration file (`CUBIEBOARD`). This was merged into the **GENERIC** armv7 kernel configuration, which now supports multiple SoC families through a single unified config. This is the standard approach in modern FreeBSD for ARM platforms.

The GENERIC kernel configuration file is located at:

```
sys/arm/conf/GENERIC
```

## What GENERIC Includes

The GENERIC armv7 kernel is a multi-platform kernel that includes support for a wide range of SoC families:

- **Allwinner**: A10 (sun4i), A13, A20, A31, A83T, H2+, H3, H5, A64, H6
- **Broadcom**: BCM2835/2836/2837 (Raspberry Pi)
- **Freescale / NXP**: i.MX6
- **Marvell**: Armada 38x
- **NVIDIA**: Tegra
- **Rockchip**: RK3288, RK3399
- **Xilinx**: Zynq-7000

For the Cubieboard specifically, the relevant option is:

```
options    SOC_ALLWINNER_A10
```

This option ensures that all A10-specific drivers and platform code are compiled into the kernel.

## Key Kernel Options

The following options in GENERIC are relevant to the Cubieboard:

```
cpu        CPU_CORTEXA          # Cortex-A8 compatible (A8 is a subset of Cortex-A)
options    SMP                  # Symmetric Multi-Processing (no-op on single-core A10, but harmless)
options    PLATFORM             # ARM platform support framework
options    FDT                  # Flattened Device Tree support
options    LINUX_BOOT_ABI       # Support Linux boot protocol (used by U-Boot)
options    SOC_ALLWINNER_A10    # Allwinner A10 SoC support
```

The `LINUX_BOOT_ABI` option is critical because U-Boot passes the device tree blob to the kernel using the Linux boot protocol. Without this option, the kernel would not be able to receive hardware descriptions from the bootloader.

The `FDT` (Flattened Device Tree) option enables runtime hardware discovery through device tree blobs, which is the mechanism by which the kernel learns about the Cubieboard's specific hardware configuration.

## Allwinner A10 File Includes

The kernel build system pulls in A10-specific source files through these includes in the GENERIC configuration:

```
../allwinner/files.allwinner       # Common Allwinner driver files (shared across SoCs)
../allwinner/files.allwinner_up    # Allwinner single-core platform files (A10, A13)
../allwinner/a10/files.a10         # A10-specific driver files
```

These file lists reference the actual C source files for Allwinner drivers such as `aw_mmc` (MMC/SD), `aw_wdog` (watchdog), `aw_rtc` (real-time clock), `a10_dmac` (DMA controller), and others.

## Building the Kernel

To build the GENERIC kernel for armv7 (cross-compilation from a FreeBSD host):

```sh
cd /usr/src
make -j$(sysctl -n hw.ncpu) TARGET=arm TARGET_ARCH=armv7 KERNCONF=GENERIC buildkernel
```

This will produce a kernel at:

```
/usr/obj/usr/src/arm.armv7/sys/GENERIC/kernel
```

## Creating a Custom Kernel Configuration (Optional)

If you want to reduce kernel size and boot time by stripping out support for SoCs that are not the Cubieboard, you can create a custom configuration. This is **optional** -- the GENERIC kernel works perfectly fine.

Create a file at `sys/arm/conf/CUBIEBOARD_CUSTOM`:

```
include GENERIC
ident CUBIEBOARD_CUSTOM

# Remove other SoC families we don't need
nooptions    SOC_ALLWINNER_A13
nooptions    SOC_ALLWINNER_A20
nooptions    SOC_ALLWINNER_A31
nooptions    SOC_ALLWINNER_A31S
nooptions    SOC_ALLWINNER_A83T
nooptions    SOC_ALLWINNER_H2PLUS
nooptions    SOC_ALLWINNER_H3
nooptions    SOC_BROADCOM_BCM2835
nooptions    SOC_BROADCOM_BCM2836
nooptions    SOC_BRCM_BCM2837
nooptions    SOC_MV_ARMADA38X
nooptions    SOC_TI_AM335X
nooptions    SOC_OMAP4
nooptions    SOC_NVIDIA_TEGRA124
nooptions    SOC_ROCKCHIP_RK3288
nooptions    SOC_XILINX_ZYNQ
```

Then build with:

```sh
make -j$(sysctl -n hw.ncpu) TARGET=arm TARGET_ARCH=armv7 KERNCONF=CUBIEBOARD_CUSTOM buildkernel
```

Benefits of a custom config:
- Smaller kernel binary (less memory usage on the 1GB Cubieboard)
- Slightly faster boot time (fewer driver probes)
- Easier to debug (less unrelated code)

Drawbacks:
- Must be maintained separately as FreeBSD evolves
- Risk of accidentally removing a needed option

## Decision Reference

The decision to use the GENERIC kernel rather than maintaining a custom config is documented in **ADR-005**. The rationale is that GENERIC is well-tested, requires no additional maintenance, and the overhead of unused SoC drivers is minimal on a system with 1GB of RAM.

## References

- `sys/arm/conf/GENERIC`: The kernel configuration file
- `sys/arm/allwinner/`: Allwinner platform and driver source code
- FreeBSD Handbook, Chapter 9: Configuring the FreeBSD Kernel
