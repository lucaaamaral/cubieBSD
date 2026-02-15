# Troubleshooting: U-Boot Hangs

## Symptom

The U-Boot SPL banner appears and DRAM is detected, but then U-Boot proper
either:

- Hangs silently after the SPL output
- Displays the U-Boot banner but freezes before the autoboot countdown
- Starts the autoboot countdown but hangs when loading the next stage
- Displays errors about missing or corrupted files

## Possible Causes

1. Wrong device tree blob (DTB) specified
2. U-Boot environment corruption (saved environment on SD conflicts with current build)
3. Missing `EFI/BOOT/BOOTARM.EFI` (loader.efi) on the boot partition
4. U-Boot built without `CONFIG_EFI_LOADER=y`
5. U-Boot built without `CONFIG_EFI_GRUB_ARM32_WORKAROUND=y` (causes
   loader.efi to crash due to stale cache on 32-bit ARM)
6. Hardware issue (marginal SD card, power brownout)

## Diagnostic Steps

### Step 1: Interrupt Autoboot

Power-cycle the board and press any key within 3 seconds of the autoboot
countdown appearing:

```
Hit any key to stop autoboot:  3
```

This drops you into the U-Boot command shell (`=>`). If the hang occurs before
the autoboot countdown, try holding a key (like spacebar) while powering on.

### Step 2: Check U-Boot Environment

From the U-Boot shell, inspect the current environment:

```
=> printenv
```

Look for these critical variables:

```
=> printenv bootcmd
=> printenv bootargs
=> printenv fdtfile
```

Verify that `bootcmd` references the correct device (typically `mmc 0`) and
that `fdtfile` points to a valid DTB file.

### Step 3: List Boot Partition Contents

Verify the FAT boot partition is readable and contains the expected files:

```
=> fatls mmc 0:1
```

You should see the EFI directory structure:

```
  EFI/
```

Then check inside:

```
=> fatls mmc 0:1 EFI/BOOT/
  BOOTARM.EFI
```

If the partition is unreadable or files are missing, the SD card may be
corrupted.

### Step 4: Try Manual Boot

Attempt to boot manually to isolate which stage fails:

```
# Try EFI boot manager
=> bootefi bootmgr

# Or load loader.efi directly
=> fatload mmc 0:1 ${loadaddr} EFI/BOOT/BOOTARM.EFI
=> bootefi ${loadaddr}
```

Note which command fails and any error messages.

### Step 5: Reset U-Boot Environment

If the environment appears corrupted (wrong variables, stale values from a
previous installation), reset to defaults:

```
=> env default -a
=> saveenv
=> reset
```

This clears any saved environment on the SD card and restores the compiled-in
defaults.

### Step 6: Reflash U-Boot

If the above steps do not resolve the issue, re-write U-Boot to the SD card:

1. Power off the board and remove the SD card.
2. On the host machine, re-flash U-Boot SPL and U-Boot proper:

```sh
# Write U-Boot (SPL + main) to the SD card at the correct offset
dd if=u-boot-sunxi-with-spl.bin of=/dev/sdX bs=1024 seek=8 conv=notrunc
sync
```

3. Reinsert the SD card and power on.

## Resolution

| Root Cause | Fix |
|------------|-----|
| Wrong DTB | Ensure `sun4i-a10-cubieboard.dtb` matches kernel version |
| Environment corruption | `env default -a` then `saveenv` |
| Missing loader.efi | Re-copy `loader.efi` to `EFI/BOOT/BOOTARM.EFI` on FAT partition |
| No EFI support | Rebuild U-Boot with `CONFIG_EFI_LOADER=y` |
| ARM32 cache issue | Rebuild U-Boot with `CONFIG_EFI_GRUB_ARM32_WORKAROUND=y` |
| Corrupted U-Boot | Reflash `u-boot-sunxi-with-spl.bin` to SD card |
| Bad SD card | Try a different SD card |
