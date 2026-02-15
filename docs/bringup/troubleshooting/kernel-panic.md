# Troubleshooting: Kernel Panic

## Symptom

The FreeBSD kernel starts loading (you see the FreeBSD copyright banner or
early kernel messages) but then panics. The console may show:

- A panic message with a backtrace
- `Fatal trap` followed by register dumps
- The system reboots in a loop (if watchdog is enabled)
- The system hangs with no further output after partial kernel messages

## Possible Causes

1. Wrong or mismatched device tree blob (DTB) -- DTB does not match kernel version
2. Missing or incompatible kernel module/driver
3. Wrong root device configuration
4. Corrupted kernel binary on the SD card
5. Insufficient memory mapping or bad DRAM

## Diagnostic Steps

### Step 1: Read the Panic Message Carefully

The panic message contains critical diagnostic information. Common patterns:

```
panic: mountroot: unable to (re-)mount root
```
--> See [mountroot Prompt](mountroot-prompt.md) instead.

```
panic: No usable DTB found!
```
--> The DTB is missing, corrupted, or incompatible.

```
panic: vm_fault: fault on nofault entry
```
--> Usually a driver bug or memory corruption. Note the backtrace.

```
data abort
```
--> Hardware access fault, often wrong DTB or driver accessing
    unmapped hardware registers.

Write down or photograph the entire panic output.

### Step 2: Check DTB Matches Kernel Version

The DTB and the kernel must come from the same FreeBSD build. A DTB from a
different version may reference drivers or bindings that the kernel does not
understand.

From the U-Boot shell (interrupt autoboot):

```
=> fatls mmc 0:1
```

Verify `sun4i-a10-cubieboard.dtb` is present and was built alongside the
kernel currently on the SD card.

If in doubt, re-copy both the kernel and DTB from the same build.

### Step 3: Try Verbose Boot

Interrupt autoboot and enter the U-Boot shell. Then boot loader.efi and pass
the verbose flag:

From the FreeBSD loader prompt (if you reach it), type:

```
boot -v
```

This enables verbose boot, which prints detailed device attachment and
initialization messages. The extra output may reveal which driver or subsystem
triggers the panic.

Alternatively, set verbosity in `loader.conf`:

```
boot_verbose="YES"
```

### Step 4: Check Root Device Setting

If the panic is related to mounting root, verify the root device:

From the FreeBSD loader prompt:

```
set vfs.root.mountfrom=ufs:/dev/mmcsd0s2a
boot
```

If this resolves the panic, update `/boot/loader.conf` on the SD card:

```
vfs.root.mountfrom="ufs:/dev/mmcsd0s2a"
```

### Step 5: Verify Kernel Integrity

The kernel binary may be corrupted on the SD card. To check:

1. Mount the SD card on the host.
2. Compare the kernel file against the original build output:

```sh
md5 /path/to/sdcard/boot/kernel/kernel
md5 /path/to/build/output/boot/kernel/kernel
```

If checksums differ, re-copy the kernel.

### Step 6: Rebuild if Necessary

If none of the above resolves the panic, the kernel configuration may be
wrong for the hardware. Rebuild with the correct configuration:

- Ensure `KERNCONF` targets the Cubieboard / sun4i platform
- Ensure the DTB source in the kernel tree matches the board
- Rebuild kernel and DTB together
- Re-flash the SD card with the new build

## Resolution

| Root Cause | Fix |
|------------|-----|
| Mismatched DTB | Use DTB from the same build as the kernel |
| Verbose needed | Boot with `-v` to identify failing driver |
| Wrong root device | Set `vfs.root.mountfrom` in loader.conf |
| Corrupted kernel | Re-copy kernel from build output |
| Driver bug | Check dmesg for the failing driver, report upstream |
| Bad kernel config | Rebuild with correct KERNCONF |
