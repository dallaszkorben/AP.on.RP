# Diagnostics Suite for AP.on.RP

Complete diagnostic toolkit for troubleshooting the GREEN-BEAN Raspberry Pi dual-WiFi AP system.

## Files in This Directory

### 1. **system-status.sh** ⭐ START HERE
Main diagnostic script. Comprehensive health check.
- **Executable**: Yes (`bash system-status.sh`)
- **Lines**: 330
- **Sections**: 9
- **Output**: Color-coded status report

### 2. **README.md**
Full documentation of diagnostic scripts.
- Detailed description of each check
- Troubleshooting guide for common issues
- Instructions for running remotely

### 3. **QUICK_START.md**
Quick reference guide (5-minute read).
- Table of all checks
- Output interpretation
- One-line commands for manual verification
- Common scenarios and fixes

### 4. **TEST_RESULTS_TEMPLATE.md**
Template for documenting diagnostic runs.
- Structured results format
- Issue tracking
- Service status details
- Historical comparison

### 5. **INDEX.md** (this file)
Navigation guide for diagnostic tools.

## Quick Start (30 seconds)

```bash
# 1. SSH to RP
ssh pi@192.168.0.210

# 2. Run diagnostic
bash ~/AP.on.RP/diagnostics/system-status.sh

# 3. Read output - look for ✓ (good), ✗ (bad), ⚠ (warning)
```

## Diagnostic Workflow

```
Problem Occurs
     ↓
Run: system-status.sh
     ↓
Is system healthy?
     ├→ YES  : Problem is not in core AP system
     │        Check client devices or external factors
     │
     └→ NO   : Issues detected
              Check specific section in output
              Cross-reference with QUICK_START.md
              Apply suggested fixes
              Re-run system-status.sh to verify
```

## What system-status.sh Covers

| # | Area | Checks |
|---|------|--------|
| 1 | **Services** | hostapd, dnsmasq, wlan0-ip active/running |
| 2 | **wlan0 Config** | IP, mode (AP), channel, power_save setting |
| 3 | **Broadcast** | SSID in config, AP-ENABLED in logs |
| 4 | **wlan1 Status** | Interface up, IP assigned, connected |
| 5 | **DHCP** | dnsmasq config, lease range, active leases |
| 6 | **Clients** | Connected ESP32s, signal strength |
| 7 | **Systemd** | Ordering cycles, service dependencies |
| 8 | **Errors** | Recent errors in logs |
| 9 | **Summary** | Health verdict, issue count |

## Remote Usage

Run diagnostics from your development machine:

```bash
# Simple one-liner
ssh pi@192.168.0.210 'bash ~/AP.on.RP/diagnostics/system-status.sh'

# With output saved locally
ssh pi@192.168.0.210 'bash ~/AP.on.RP/diagnostics/system-status.sh' > local_results.txt

# Save both on RP and download
ssh pi@192.168.0.210 'bash ~/AP.on.RP/diagnostics/system-status.sh 2>&1 | tee ~/test_$(date +%s).log'
scp pi@192.168.0.210:~/test_*.log ./
```

## Interpreting Output

```
✓ Green Check   = Healthy, working as expected
✗ Red X         = Problem, needs immediate attention
⚠ Yellow Warn   = Suboptimal, monitor closely
ℹ Cyan Info     = Details, additional information
```

**Exit Codes:**
- `0` = All checks passed (system healthy)
- `1` = Issues found (review output for details)

## Common Issues & Quick Fixes

| Issue | Command |
|-------|---------|
| hostapd inactive | `sudo systemctl start hostapd` |
| dnsmasq inactive | `sudo systemctl start dnsmasq` |
| wlan0 wrong IP | `sudo systemctl restart wlan0-ip.service` |
| Ordering cycle | Check `/etc/systemd/system/wpa_supplicant.service.d/override.conf` |
| No clients | Verify: `sudo iw dev wlan0 info` (should show mode AP) |
| Power saving on | `sudo iw dev wlan0 set power_save off` |

## Testing Checklist

- [ ] System boots fresh
- [ ] Run system-status.sh
- [ ] All services active? (✓)
- [ ] wlan0 has correct IP? (✓)
- [ ] GREEN-BEAN visible in WiFi scan?
- [ ] Clients can connect?
- [ ] Clients get DHCP IP?
- [ ] No systemd cycles? (✓)
- [ ] No recent errors? (✓)
- [ ] Final verdict: Healthy? (✓)

## Saving Results

Document diagnostic runs:

```bash
# On RP - save to timestamped file
bash ~/AP.on.RP/diagnostics/system-status.sh 2>&1 | tee ~/diagnostics_$(date +%Y%m%d_%H%M%S).log

# Then download for archive
scp pi@192.168.0.210:~/diagnostics_*.log ./diagnostics_archive/
```

## Future Diagnostic Scripts

Planned additions:
- `esp32-connections.sh` - Detailed client analysis
- `wifi-channels.sh` - Frequency/interference analysis
- `logs-realtime.sh` - Live log monitoring
- `service-ordering.sh` - Systemd dependency visualization
- `dhcp-troubleshoot.sh` - DHCP-specific debugging
- `wpa-supplicant-check.sh` - Interface management check
- `performance-monitor.sh` - Resource usage monitoring
- `config-validator.sh` - Configuration syntax check
- `boot-sequence.sh` - Boot timeline analysis

## Key Files to Review (If Issues Found)

| Issue | File to Check |
|-------|---------------|
| Services won't start | `/etc/systemd/system/*.service` |
| wlan0 issues | `/etc/hostapd/hostapd.conf` |
| DHCP issues | `/etc/dnsmasq.conf` |
| Ordering cycles | `/etc/systemd/system/wpa_supplicant.service.d/override.conf` |
| Client problems | Check ESP32 device logs |

## Support & Debugging

**Can't connect to RP?**
```bash
ping 192.168.0.210
ssh -v pi@192.168.0.210  # verbose for troubleshooting
```

**Script won't run?**
```bash
# Check it's executable
ls -l ~/AP.on.RP/diagnostics/system-status.sh

# Make executable if needed
chmod +x ~/AP.on.RP/diagnostics/system-status.sh
```

**Output unclear?**
```bash
# See raw output without colors
bash system-status.sh | cat

# Or redirect to file for review
bash system-status.sh > output.txt
nano output.txt
```

## Related Documentation

- `/docs/SESSION_SUMMARY.md` - System architecture
- `/docs/KNOWN_ISSUES.md` - Issue history and fixes
- `/config/` - Configuration files
- `/systemd/` - Service definitions

---

**Last Updated**: Dec 25, 2026
**Script Version**: 1.0
**Status**: ✅ Production Ready

