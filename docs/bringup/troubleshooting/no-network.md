# Troubleshooting: No Network

## Symptom

The system boots to a login prompt, but there is no network connectivity.
Symptoms may include:

- No IP address on any interface
- `ping` to external hosts fails
- `ifconfig` shows no Ethernet interface, or the interface has no IP address
- SSH is unreachable from other machines on the network

## Possible Causes

1. Ethernet cable not connected or faulty
2. Network interface driver did not attach
3. DHCP client did not run or failed
4. Wrong interface name in `/etc/rc.conf`
5. Static IP misconfigured
6. Network switch/router issue

## Diagnostic Steps

### Step 1: List All Interfaces

```sh
ifconfig -a
```

Look for an Ethernet interface. On the Cubieboard, it will be one of:

- `emac0` -- Allwinner EMAC driver (older FreeBSD versions)
- `awg0` -- Allwinner Gigabit Ethernet driver (newer FreeBSD versions)

If neither appears, proceed to Step 3. If the interface appears but has no
IP address, proceed to Step 4.

### Step 2: Check Interface Status

```sh
ifconfig emac0
# or
ifconfig awg0
```

Look for:

- `status: active` -- cable is connected and link is up
- `status: no carrier` -- cable issue or no link partner
- `inet` line -- the assigned IP address

### Step 3: Check Driver Attachment

If no Ethernet interface appears in `ifconfig -a`, the driver may not have
attached:

```sh
dmesg | grep -i emac
dmesg | grep -i awg
dmesg | grep -i ethernet
```

If there are no messages about the Ethernet controller:

- The kernel may be missing the driver. Check kernel configuration.
- The DTB may not include the EMAC node. Verify the correct DTB is in use.

If you see error messages, note them for further investigation.

### Step 4: Try DHCP Manually

If the interface exists but has no IP address, try running DHCP manually:

```sh
dhclient emac0
# or
dhclient awg0
```

Watch for output indicating success or failure:

```
DHCPDISCOVER on emac0 to 255.255.255.255 port 67 interval 3
DHCPOFFER from 192.168.1.1
DHCPREQUEST on emac0 to 255.255.255.255 port 67
DHCPACK from 192.168.1.1
bound to 192.168.1.100 -- renewal in 43200 seconds.
```

If DHCP times out, check that the cable is connected to a network with a DHCP
server.

### Step 5: Check /etc/rc.conf

Verify the network configuration in `/etc/rc.conf`:

```sh
grep -i ifconfig /etc/rc.conf
grep -i defaultrouter /etc/rc.conf
```

The interface name must match what the kernel uses. If `rc.conf` says
`ifconfig_awg0` but the kernel uses `emac0`, DHCP will not run at boot.

Correct example:

```sh
# For DHCP:
ifconfig_emac0="DHCP"

# Or for static IP:
ifconfig_emac0="inet 192.168.1.100 netmask 255.255.255.0"
defaultrouter="192.168.1.1"
```

### Step 6: Try Static IP

If DHCP is not available, configure a static IP to test basic connectivity:

```sh
ifconfig emac0 inet 192.168.1.100 netmask 255.255.255.0
route add default 192.168.1.1
```

Then test:

```sh
ping -c 3 192.168.1.1
```

### Step 7: Verify Physical Connection

- Try a different Ethernet cable.
- Try a different port on the switch/router.
- Check the Ethernet LEDs on the Cubieboard's RJ45 jack (link/activity).
- Try connecting directly to another computer with a crossover cable or
  auto-MDI/X capable port.

## Resolution

| Root Cause | Fix |
|------------|-----|
| Cable disconnected | Connect Ethernet cable, verify link LEDs |
| Driver not attached | Check kernel config and DTB for EMAC/AWG driver |
| DHCP not configured | Add `ifconfig_emac0="DHCP"` to `/etc/rc.conf` |
| Wrong interface name | Match the interface name in rc.conf to dmesg output |
| DHCP server unavailable | Use static IP configuration |
| No default route | Add `defaultrouter` to `/etc/rc.conf` |
