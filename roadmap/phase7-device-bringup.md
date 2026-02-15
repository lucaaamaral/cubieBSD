# Phase 7: Device Bringup

## Goal

Boot the Cubieboard from the prepared SD card, get a working FreeBSD system, and validate all supported hardware.

## Prerequisites

- Phase 6 completed (bootable SD card ready)
- USB-UART adapter and cable
- Terminal emulator software (screen, picocom, or cu)
- Cubieboard 1 with 5V power supply

## Steps

### 7.1 Hardware Setup

1. **Do NOT insert the SD card yet**
2. Connect USB-UART adapter:
   - GND → GND (pin 1)
   - Adapter TX → Board RX (pin 2)
   - Adapter RX → Board TX (pin 3)
   - **DO NOT connect VCC (pin 4)**
3. Open terminal emulator at 115200 8N1:
   ```sh
   # macOS
   screen /dev/tty.usbserial-XXXX 115200
   # Linux
   picocom -b 115200 /dev/ttyUSB0
   ```
4. Connect Ethernet cable (optional, for network testing)

See [Serial Console Setup](../docs/bringup/serial-console-setup.md) for detailed instructions.

### 7.2 First Boot

Follow the [First Boot Checklist](../docs/bringup/first-boot-checklist.md):

1. Insert SD card into Cubieboard
2. Connect power (5V barrel jack recommended)
3. Watch serial console for output

Expected boot sequence:

```
U-Boot SPL 2025.10 (...)
DRAM: 1024 MiB
...
U-Boot 2025.10 (...)
...
Hit any key to stop autoboot: 3
...
>> FreeBSD/arm U-Boot loader, Revision 1.x
Loading /boot/defaults/loader.conf
...
FreeBSD 14.2-RELEASE ...
...
login:
```

### 7.3 Initial Login

```sh
# Login as root (password set during Phase 5)
login: root
Password: ********

# Verify system
uname -a
# FreeBSD cubiebsd 14.2-RELEASE FreeBSD 14.2-RELEASE ... arm
```

### 7.4 Hardware Validation

Run these tests to verify hardware functionality:

#### System Info

```sh
sysctl hw.model
sysctl hw.ncpu
sysctl hw.physmem
```

#### Storage

```sh
df -h
# Should show /dev/mmcsd0s2a mounted on /
```

#### Network

```sh
ifconfig -a
# Look for emac0 or awg0
dhclient emac0    # If DHCP didn't run automatically
ping -c 3 8.8.8.8
```

#### USB

```sh
# Insert a USB device
dmesg | tail -20
# Look for da0, umass0 attachments
```

#### SATA

```sh
# Connect a SATA drive (need separate power)
dmesg | grep ada
# Look for ada0 attachment
```

#### GPIO / LEDs

```sh
gpioctl -l | head -20
# Toggle blue LED
gpioctl -f /dev/gpioc0 PH21 1    # On
gpioctl -f /dev/gpioc0 PH21 0    # Off
```

#### Temperature

```sh
sysctl dev.aw_thermal
# Should show current temperature
```

#### Watchdog

```sh
sysctl dev.aw_wdog
```

#### RTC

```sh
date
# Check if RTC is keeping time
```

### 7.5 Troubleshooting

If any stage fails, consult the appropriate troubleshooting guide:

| Problem | Guide |
| --- | --- |
| No serial output | [no-serial-output.md](../docs/bringup/troubleshooting/no-serial-output.md) |
| U-Boot hangs | [uboot-hangs.md](../docs/bringup/troubleshooting/uboot-hangs.md) |
| Kernel panic | [kernel-panic.md](../docs/bringup/troubleshooting/kernel-panic.md) |
| `mountroot>` prompt | [mountroot-prompt.md](../docs/bringup/troubleshooting/mountroot-prompt.md) |
| No network | [no-network.md](../docs/bringup/troubleshooting/no-network.md) |
| Board won't boot at all | [fel-recovery.md](../docs/bringup/troubleshooting/fel-recovery.md) |

### 7.6 Post-Boot Configuration

After successful boot:

```sh
# Update packages
pkg update && pkg upgrade

# Install useful tools
pkg install nano htop tmux

# Enable NTP (Cubieboard has no battery-backed RTC by default)
echo 'ntpd_enable="YES"' >> /etc/rc.conf
service ntpd start

# Set timezone
tzsetup
```

## Options & Decisions

- Root device: SD card — see [ADR-006](../decisions/006-rootfs-device.md)

## Expected Outcomes

- Cubieboard boots to a FreeBSD login prompt
- Serial console works at 115200 8N1
- SD card is the root filesystem
- Ethernet works (DHCP or static)
- USB host ports work
- GPIO LEDs can be controlled
- Temperature sensor reads valid values

## Known Risks

- First boot may reveal driver issues not caught during build
- Network interface name may differ from rc.conf configuration
- SD card may need `growfs` to use full capacity
- Some peripherals may need kernel module loading

## Verification

All hardware validation tests from Step 7.4 pass:

```sh
# Quick validation script
echo "=== System ===" && uname -a
echo "=== Storage ===" && df -h /
echo "=== Network ===" && ifconfig emac0 2>/dev/null || ifconfig awg0 2>/dev/null
echo "=== Temperature ===" && sysctl -n dev.aw_thermal.0.temperature 2>/dev/null
echo "=== Uptime ===" && uptime
```

## Log Template

Copy to `log/phase7-results.md` when implementing:

```markdown
# Phase 7 Results: Device Bringup

## Date

## What Was Done

## What Worked

## What Didn't Work

## Deviations from Roadmap

## Lessons Learned

## Hardware Validation Results
- [ ] Serial console
- [ ] SD card root
- [ ] Ethernet
- [ ] USB host
- [ ] SATA
- [ ] GPIO/LEDs
- [ ] Temperature sensor
- [ ] Watchdog
- [ ] RTC

## Artifacts Produced

## Time Spent
```
