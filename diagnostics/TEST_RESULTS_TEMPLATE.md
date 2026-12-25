# Diagnostic Test Results Template

Use this template to document diagnostic runs and track issues over time.

## Test Information

- **Date & Time**: `YYYY-MM-DD HH:MM:SS`
- **RP Hostname**: `pi@192.168.0.210`
- **Test Duration**: Fresh boot / Post-maintenance / Pre-deployment
- **Tester**: Your name or initials
- **Notes**: Any relevant context

## Running the Test

```bash
# SSH to RP
ssh pi@192.168.0.210

# Run diagnostic
bash ~/AP.on.RP/diagnostics/system-status.sh 2>&1 | tee ~/test_results_$(date +%Y%m%d_%H%M%S).log
```

## Results Summary

| Check | Status | Notes |
|-------|--------|-------|
| Services Active | ✓/✗/⚠ | hostapd, dnsmasq, wlan0-ip |
| wlan0 IP | ✓/✗/⚠ | 192.168.4.1 |
| wlan0 Mode | ✓/✗/⚠ | Should be AP |
| wlan0 Channel | ✓/✗/⚠ | Should be 1 |
| Power Saving | ✓/✗/⚠ | Should be OFF |
| GREEN-BEAN SSID | ✓/✗/⚠ | Visible in scans |
| wlan1 Connection | ✓/✗/⚠ | IP assigned |
| DHCP Leases | ✓/✗/⚠ | Clients getting IPs |
| Connected Clients | ✓/✗/⚠ | Number connected |
| Systemd Ordering | ✓/✗/⚠ | No cycles |
| Recent Errors | ✓/✗/⚠ | Error count |

## Overall Result

```
✓ SYSTEM HEALTHY - All checks passed!
      OR
⚠ ISSUES FOUND: X problem(s) detected
      OR
✗ SYSTEM HAS CRITICAL ISSUES
```

## Issues Found (if any)

### Issue 1: [Description]
- **Severity**: Critical / High / Medium / Low
- **Symptom**: What was observed
- **Root Cause**: What caused it (if known)
- **Fix Applied**: What was done to fix it
- **Result**: Did it work?

### Issue 2: [Description]
- **Severity**: 
- **Symptom**: 
- **Root Cause**: 
- **Fix Applied**: 
- **Result**: 

## Service Details

### hostapd
- Status: 
- Mode: 
- Uptime: 
- Recent clients: 

### dnsmasq
- Status: 
- DHCP Range: 
- Active Leases: 
- Last error: 

### wlan0-ip
- Status: 
- IP Assigned: 
- Last run: 
- Error: 

## Network Configuration

### wlan0
- IP Address: 
- Netmask: 
- Mode: 
- Channel: 
- Frequency: 
- TX Power: 
- Power Saving: 

### wlan1
- IP Address: 
- Connected to: 
- Signal Strength: 
- Gateway: 

## Connected Clients

| MAC Address | Hostname | IP | Signal | Connected Since |
|-------------|----------|----|---------| |
| 94:e6:86:a7:93:d0 | esp32-A793D0 | 192.168.4.144 | -40 dBm | HH:MM |
| 98:cd:ac:1d:e9:81 | ESP-1DE981 | 192.168.4.183 | -38 dBm | HH:MM |

## Systemd Boot Sequence

```
Time   Event
----   -----
X.XXs  Started network-pre.target
X.XXs  Started wlan0-ip.service
X.XXs  Started hostapd.service
X.XXs  Started dnsmasq.service
X.XXs  Started wpa_supplicant.service
X.XXs  Boot complete
```

## Action Items

- [ ] Issue 1 resolved?
- [ ] Issue 2 resolved?
- [ ] Configuration changed?
- [ ] Service restarted?
- [ ] Reboot required?
- [ ] Next test scheduled?

## Log Snippets (if relevant)

### hostapd Error
```
<paste relevant error from logs>
```

### dnsmasq Error
```
<paste relevant error from logs>
```

### Systemd Error
```
<paste relevant error from systemd journal>
```

## Comparison with Previous Test

Previous test: `YYYY-MM-DD HH:MM:SS`
- Changes since then: 
- Improvements: 
- Regressions: 

## Sign-Off

- **Test Status**: ✓ Passed / ✗ Failed / ⚠ Needs Review
- **Approval**: Yes / No / Pending
- **Follow-up**: None / Scheduled for DATE / Requires investigation
- **Tester Signature**: ___________________

---

## Tips for Effective Testing

1. **Document baseline** - Run test on fresh/known-good system first
2. **Test after changes** - Run after any config modifications
3. **Compare trends** - Keep results in version control to spot patterns
4. **Include context** - Note what triggered the test (new feature, bug report, etc.)
5. **Be thorough** - Don't skip sections even if everything looks good
6. **Timestamp logs** - Save with date/time for correlation

## File Retention

Keep test results for:
- **1 week**: Active troubleshooting
- **1 month**: Performance trending
- **6 months**: Historical reference for major issues

Archive old results in: `diagnostics/results_archive/`

