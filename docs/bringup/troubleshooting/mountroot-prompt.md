# Troubleshooting: mountroot Prompt

## Symptom

Instead of continuing to a normal boot and login prompt, the system stops at
an interactive `mountroot>` prompt:

```
Trying to mount root from ufs:/dev/mmcsd0s2a []...

mountroot: waiting for device /dev/mmcsd0s2a ...
Mounting from ufs:/dev/mmcsd0s2a failed with error 19.

Loader variables:
  vfs.root.mountfrom=ufs:/dev/mmcsd0s2a

Manual root filesystem specification:
  <fstype>:<device> [options]
      Mount <device> using filesystem <fstype>
      and target options <options>

    eg. ufs:/dev/da0s1a
        zfs:tank
        cd9660:/dev/cd0

  ?   List valid disk boot devices
  .   Yield 1 second (for background tasks)
  <empty line>   Abort manual input

mountroot>
```

## Possible Causes

1. Wrong root device path in `loader.conf` or `fstab`
2. Partition layout on the SD card does not match expected device names
3. SD card driver (`aw_mmc`) failed to attach or probe
4. Corrupted UFS filesystem on the root partition
5. Timing issue -- SD card not ready when kernel tries to mount

## Diagnostic Steps

### Step 1: List Available Devices

At the `mountroot>` prompt, type `?` and press Enter:

```
mountroot> ?
```

This lists all detected block devices. Look for entries like:

```
  mmcsd0s1
  mmcsd0s2
  mmcsd0s2a
  da0
  da0s1
```

### Step 2: Try the Correct Device

If you see `mmcsd0s2a` in the list, try mounting it:

```
mountroot> ufs:/dev/mmcsd0s2a
```

If the SD card appears as a different device (e.g., `mmcsd0s2` without the
`a` subpartition, or with a different slice number), try that:

```
mountroot> ufs:/dev/mmcsd0s2
mountroot> ufs:/dev/mmcsd0s1a
```

### Step 3: Try USB Device Names

If the system was imaged for USB boot or the SD card driver did not attach,
the device might appear under a different name:

```
mountroot> ufs:/dev/da0s2a
mountroot> ufs:/dev/da0s2
```

### Step 4: Check if mmcsd0 Appears at All

If `mmcsd0` does not appear in the device list from `?`, the SD card driver
did not attach. This is a more serious issue:

- The `aw_mmc` driver may be missing from the kernel configuration.
- The DTB may not include the MMC controller node.
- There may be a driver bug or clock configuration issue.

Check earlier boot messages (scroll up in the terminal if possible) for:

```
aw_mmc0: <Allwinner Integrated MMC/SD controller>
```

If this message is absent, the MMC driver did not probe.

### Step 5: Wait and Retry

Sometimes the SD card needs extra time to initialize. At the `mountroot>`
prompt, type `.` (period) several times to yield one second each:

```
mountroot> .
mountroot> .
mountroot> .
mountroot> ufs:/dev/mmcsd0s2a
```

### Step 6: Check fstab on the Root Partition

If you can mount the SD card on a host system, verify `/etc/fstab` on the
root partition:

```sh
# On the host, mount the root partition
mount /dev/sdX2 /mnt
cat /mnt/etc/fstab
```

The fstab should contain:

```
/dev/mmcsd0s2a  /     ufs   rw,noatime  1  1
/dev/mmcsd0s1   /boot msdosfs rw         0  0
```

If the device names in fstab do not match the actual device names on the
Cubieboard, correct them.

Also check `/boot/loader.conf` on the boot partition:

```
vfs.root.mountfrom="ufs:/dev/mmcsd0s2a"
```

## Resolution

| Root Cause | Fix |
|------------|-----|
| Wrong device in loader.conf | Set correct `vfs.root.mountfrom` value |
| Wrong device in fstab | Edit fstab on host to use correct device name |
| Partition layout mismatch | Re-partition and re-image the SD card |
| SD driver not attached | Check kernel config includes `aw_mmc` driver |
| Corrupted filesystem | Run `fsck` on the root partition from a host |
| Timing issue | Type `.` to wait, then retry the mount |
