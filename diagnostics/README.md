# AP.on.RP Diagnostic Scripts

Collection of troubleshooting scripts for the GREEN-BEAN Raspberry Pi dual-WiFi AP system.

## Available Scripts

### 1. system-status.sh - Overall Health Check ✓ COMPLETE

Comprehensive diagnostic of the entire AP system. Run this first when troubleshooting.

**What it checks:**
- ✓ Service status (hostapd, dnsmasq, wlan0-ip)
- ✓ wlan0 IP address (should be 192.168.4.1)
- ✓ wlan0 mode (should be AP)
- ✓ wlan0 channel and power settings
- ✓ GREEN-BEAN SSID is broadcasting
- ✓ wlan1 connection status
- ✓ DHCP configuration and active leases
- ✓ Connected clients with signal strength
- ✓ Systemd service ordering and cycles
- ✓ Recent errors and warnings

**Usage:**
```bash
# Run from RP
bash diagnostics/system-status.sh

# Or if in project root
cd /home/pi/AP.on.RP
bash diagnostics/system-status.sh
```

**Output:**
Color-coded sections with:
- ✓ Green checks for healthy items
- ✗ Red X's for problems
- ⚠ Yellow warnings for suboptimal states
- ℹ Cyan info messages with details
- Final summary with issue count

**Example output:**
```
========================================
1. SERVICE STATUS
========================================
✓ hostapd.service is ACTIVE
  Active: active (running) since...
✓ dnsmasq.service is ACTIVE
  Active: active (running) since...
✓ wlan0-ip.service is ACTIVE
  Active: active (exited) since...

========================================
2. WLAN0 CONFIGURATION
========================================
✓ wlan0 interface exists
✓ wlan0 IP is 192.168.4.1
✓ wlan0 mode is AP
✓ wlan0 channel is 1 (correct)
✓ Power saving is OFF (correct)
...
```

## Troubleshooting Guide

### If system-status.sh shows issues:

**hostapd not active?**
```bash
# Check why it won't start
sudo systemctl status hostapd
sudo journalctl -u hostapd -n 50

# Try restarting
sudo systemctl restart hostapd
```

**dnsmasq not active?**
```bash
# Check DHCP configuration
sudo systemctl status dnsmasq
sudo cat /etc/dnsmasq.conf | grep -E "interface|dhcp-range"

# Restart
sudo systemctl restart dnsmasq
```

**wlan0 has wrong IP?**
```bash
# Check wlan0-ip.service
sudo systemctl status wlan0-ip.service
sudo systemctl restart wlan0-ip.service

# Manual fix
sudo ifconfig wlan0 192.168.4.1 netmask 255.255.255.0
```

**Systemd ordering cycle detected?**
```bash
# Check boot logs for cycle details
journalctl -b | grep -i "ordering cycle"

# This usually indicates wpa_supplicant override needs fixing
# Verify the override clears Before= constraint:
cat /etc/systemd/system/wpa_supplicant.service.d/override.conf
```

**wlan0 mode is not AP?**
```bash
# Check if wpa_supplicant is interfering
ps aux | grep wpa_supplicant

# Should show no wpa_supplicant processes
# If running, it's taking over wlan0 management

# Verify masking
systemctl is-enabled wpa_supplicant@wlan0 2>/dev/null || echo "Not enabled (good)"
```

**No clients connected?**
```bash
# Check if GREEN-BEAN is broadcasting
sudo iw dev wlan0 info

# Look for recent associations in logs
sudo journalctl -u hostapd -n 50 | grep -i associated

# Verify power saving is off
sudo iw dev wlan0 get power_save
```

## Running Remotely

To run the script remotely from your development machine:

```bash
# From your local machine
ssh pi@192.168.0.210 'bash ~/AP.on.RP/diagnostics/system-status.sh'

# Or copy and run
scp /path/to/AP.on.RP/diagnostics/system-status.sh pi@192.168.0.210:~/
ssh pi@192.168.0.210 'bash system-status.sh'
```

## Future Diagnostic Scripts

Planned additions:
- [ ] esp32-connections.sh - Client connectivity details
- [ ] wifi-channels.sh - Frequency analysis and interference
- [ ] logs-realtime.sh - Live log monitoring
- [ ] service-ordering.sh - Systemd dependency visualization
- [ ] dhcp-troubleshoot.sh - DHCP-specific issues
- [ ] wpa-supplicant-check.sh - Interference detection
- [ ] performance-monitor.sh - Resource usage
- [ ] config-validator.sh - Configuration audit
- [ ] boot-sequence.sh - Boot timeline analysis

## Notes

- Run as `pi` user (uses sudo for privileged commands)
- Best run immediately after issues are noticed
- Saves output for comparison over time
- No changes made to system (read-only diagnosis)

