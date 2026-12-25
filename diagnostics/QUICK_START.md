# Quick Start: system-status.sh

## One-Line Usage

```bash
bash diagnostics/system-status.sh
```

## What Gets Checked (9 Sections)

| # | Section | Checks |
|---|---------|--------|
| 1 | Service Status | hostapd, dnsmasq, wlan0-ip active? |
| 2 | wlan0 Config | IP=192.168.4.1, mode=AP, channel=1, power_save=off |
| 3 | GREEN-BEAN SSID | hostapd.conf has SSID, AP-ENABLED in logs |
| 4 | wlan1 Status | wlan1 up, has IP, connected to network |
| 5 | DHCP Status | dnsmasq running, configured for wlan0 |
| 6 | Connected Clients | Lists connected devices with signal strength |
| 7 | Systemd Ordering | No ordering cycles, correct service dependencies |
| 8 | Error Logs | Recent errors/warnings in service logs |
| 9 | Health Summary | Total issues found, final verdict |

## Reading the Output

```
✓ Green checkmark   = Healthy, no issues
✗ Red X             = Critical problem, needs fixing
⚠ Yellow warning    = Suboptimal but not critical
ℹ Cyan info         = Additional details/values
```

## Common Scenarios

### Everything Green ✓
System is healthy. AP should be working.
```bash
✓ SYSTEM HEALTHY - All checks passed!
exit 0
```

### Some Warnings ⚠
One or more non-critical issues. Check the details.
```bash
⚠ ISSUES FOUND: 2 problem(s) detected
exit 1
```

### Critical Issues ✗
Services down or configuration wrong. Needs immediate attention.
```bash
✗ hostapd.service is INACTIVE
✗ dnsmasq.service is INACTIVE
✗ wlan0-ip.service is INACTIVE
```

## Manual Checks (When Script Can't Help)

If the script shows incomplete info, run these manually:

```bash
# Check if GREEN-BEAN is visible (from client machine)
nmcli dev wifi rescan
nmcli dev wifi list | grep GREEN-BEAN

# Check if clients can connect and get IP
ping 192.168.4.1
ifconfig  # Check your IP is 192.168.4.x

# Check hostapd is actually working
sudo journalctl -u hostapd -n 100 | grep -E "AP-ENABLED|associated"

# Check dnsmasq is serving leases
sudo journalctl -u dnsmasq -n 50 | grep DHCP

# Check service boot order
sudo journalctl -b | grep -E "Starting|Started.*hostapd|Started.*dnsmasq|Started.*wlan0-ip"
```

## Script Output Example

```
========================================
1. SERVICE STATUS
========================================
✓ hostapd.service is ACTIVE
  Active: active (running) since Fri 2026-12-25 22:58:45 CET; 1min 2s ago
✓ dnsmasq.service is ACTIVE
  Active: active (running) since Fri 2026-12-25 22:58:45 CET; 1min 2s ago
✓ wlan0-ip.service is ACTIVE
  Active: active (exited) since Fri 2026-12-25 22:58:44 CET; 1min 3s ago

========================================
2. WLAN0 CONFIGURATION
========================================
✓ wlan0 interface exists
✓ wlan0 IP is 192.168.4.1
✓ wlan0 mode is AP
✓ wlan0 channel is 1 (correct)
✓ Power saving is OFF (correct)

========================================
3. GREEN-BEAN SSID BROADCAST
========================================
✓ hostapd.conf has SSID GREEN-BEAN
✓ hostapd reports AP-ENABLED

========================================
4. WLAN1 CONNECTION STATUS
========================================
✓ wlan1 interface exists
✓ wlan1 is UP
✓ wlan1 has IP: 192.168.1.5
✓ wlan1 is connected to: blabla24

========================================
5. DHCP STATUS (dnsmasq)
========================================
✓ dnsmasq is running
✓ dnsmasq configured for wlan0
ℹ DHCP range: dhcp-range=192.168.4.2,192.168.4.254,255.255.255.0,2h
ℹ Active DHCP leases: 2

========================================
6. CONNECTED CLIENTS
========================================
✓ Found 2 connected client(s)
  Station 94:e6:86:a7:93:d0 (on wlan0)
	signal avg: -40 dBm
  Station 98:cd:ac:1d:e9:81 (on wlan0)
	signal avg: -38 dBm
ℹ Recent associations from hostapd logs:
  wlan0: STA 98:cd:ac:1d:e9:81 IEEE 802.11: associated
  wlan0: STA 94:e6:86:a7:93:d0 IEEE 802.11: associated

========================================
7. SYSTEMD SERVICE ORDERING
========================================
✓ No systemd ordering cycles detected
✓ hostapd starts AFTER wlan0-ip.service (via override)
✓ wpa_supplicant override clears Before= constraint

========================================
8. RECENT ERRORS & WARNINGS
========================================
✓ No recent errors in service logs

========================================
9. HEALTH SUMMARY
========================================
✓ SYSTEM HEALTHY - All checks passed!
```

## Troubleshooting Quick Links

**Service won't start?**
- Run: `sudo systemctl restart hostapd`
- Check: `sudo journalctl -u hostapd -n 50`

**wlan0 has wrong IP?**
- Run: `sudo systemctl restart wlan0-ip.service`
- Check: `ip addr show wlan0`

**No clients connecting?**
- Check: `sudo iw dev wlan0 info` (should show mode AP)
- Check: `sudo iw dev wlan0 get power_save` (should be off)

**Ordering cycle error?**
- Check: `journalctl -b | grep "ordering cycle"`
- Fix: Verify `/etc/systemd/system/wpa_supplicant.service.d/override.conf` has `Before=` line

## Tips

1. **Run regularly** - Compare outputs over time to catch gradual issues
2. **Run after changes** - Verify changes worked as expected
3. **Run before testing** - Ensure system is healthy before testing
4. **Run after boot** - Verify everything starts correctly
5. **Run when issues occur** - Diagnose problems quickly

