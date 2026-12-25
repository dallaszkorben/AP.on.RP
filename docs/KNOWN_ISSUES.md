# GREEN-BEAN AP Known Issues & Fixes

## Issue #1: GREEN-BEAN Disappears After ~90 Seconds
**Status**: ✅ FIXED (September 14, 2026)

### Problem Description
After starting the AP and allowing clients to connect, GREEN-BEAN SSID disappears from WiFi scans after approximately 90 seconds. Clients lose connection. The AP must be restarted to reconnect.

### Root Causes (Multiple)
1. **Primary**: Power saving timeout on Broadcom brcmfmac driver
   - Driver enters sleep mode after ~90 seconds of inactivity
   - dhcpcd detects "carrier lost" signal
   - Interface shuts down, killing hostapd

2. **Secondary**: wpa_supplicant interference (if not masked)
   - wpa_supplicant running on wlan0 tries to connect to saved networks
   - Forces wlan0 back to managed mode, overriding AP mode
   - GREEN-BEAN switches to whatever network wpa_supplicant is configured for

### Fix Applied
**Permanent solutions**:
1. Masked all wpa_supplicant services on wlan0:
   ```bash
   sudo systemctl mask wpa_supplicant@wlan0
   sudo systemctl mask wpa_supplicant-nl80211@wlan0
   sudo systemctl mask wpa_supplicant.service
   ```

2. Updated `ap_controller.py` START button to disable power saving:
   ```python
   self.run_cmd("sudo iw dev wlan0 set power_save off")
   ```
   This is called every time START is clicked, ensuring power saving never returns.

### Verification
Test with 5+ minute stable connection:
```bash
# Connect and wait
sudo nmcli dev wifi connect GREEN-BEAN password 12345678
sleep 300

# Verify still visible and reachable
sudo nmcli dev wifi list | grep GREEN-BEAN
ping -c 1 192.168.4.1
```

### Technical Details
- **Driver**: Broadcom brcmfmac (used in Raspberry Pi 4/5)
- **Timeout**: ~90 seconds of inactivity (driver default)
- **Symptom in logs**: `dhcpcd[PID]: wlan0: carrier lost`
- **Solution location**: `/home/pi/ap_controller.py` line 309

---

## Issue #2: GREEN-BEAN Not Visible in WiFi Scan (Channel 6)
**Status**: ✅ FIXED (September 14, 2026)

### Problem Description
hostapd shows "AP-ENABLED" but GREEN-BEAN doesn't appear in client WiFi scans. Other networks on the same frequency are visible.

### Root Cause
Broadcom brcmfmac driver bug on channel 6 with WPA2:
- Driver fails to send beacon frames
- Error in dmesg: `brcmf_vif_set_mgmt_ie: vndr ie set error : -52`
- hostapd thinks it's broadcasting, but beacons never transmit

### Fix Applied
Changed channel from 6 to 1 in `/etc/hostapd/hostapd.conf`:
```
channel=1  # Changed from channel=6
```

Both channels are in 2.4GHz band and work equally well. Channel 1 is more reliable with this driver.

### Verification
```bash
# Check current channel
sudo iw dev wlan0 info | grep channel
# Should show: channel 1 (2412 MHz)

# Desktop should see GREEN-BEAN
nmcli dev wifi rescan
nmcli dev wifi list | grep GREEN-BEAN
```

### Technical Details
- **Driver bug**: Only affects channel 6 + WPA2 with certain Broadcom chipsets
- **Other channels tested**: Channel 1 works reliably
- **Configuration file**: `/etc/hostapd/hostapd.conf`
- **Affects**: All Raspberry Pi 4/5 with built-in WiFi

---

## Issue #3: wpa_supplicant Reverts AP Mode
**Status**: ✅ FIXED (September 14, 2026)

### Problem Description
wlan0 constantly switches between AP mode (GREEN-BEAN) and managed mode (blabla5 client). Interface type shown as `managed` instead of `AP`.

### Root Cause
wpa_supplicant service auto-starts on wlan0 via systemd templated unit (`wpa_supplicant@wlan0.service`). It's configured to connect to saved networks like blabla5. This conflicts with hostapd's AP mode.

### Fix Applied
Permanently masked the wpa_supplicant templated services:
```bash
sudo systemctl mask wpa_supplicant@wlan0
sudo systemctl mask wpa_supplicant-nl80211@wlan0
sudo systemctl mask wpa_supplicant.service
```

Also removed wlan0-specific config files:
```bash
sudo rm -f /etc/wpa_supplicant/wpa_supplicant-wlan0.conf
```

### Verification
```bash
# Should show type AP
sudo iw dev wlan0 info | grep type
# Output: type AP

# Should show no wpa_supplicant processes
ps aux | grep wpa_supplicant | grep -v grep
# Output: (empty)
```

### Technical Details
- **Service**: `wpa_supplicant@wlan0.service` (templated unit)
- **Also masked**: `wpa_supplicant-nl80211@wlan0.service`, `wpa_supplicant.service`
- **Config removed**: `/etc/wpa_supplicant/wpa_supplicant-wlan0.conf`
- **Workaround doesn't work**: Service override files get ignored by templated units

---

## Issue #4: Clients Can't Get IP Address
**Status**: Not Encountered (preventatively documented)

### Likely Cause
dnsmasq not running or misconfigured on wlan0.

### Quick Fix
```bash
sudo systemctl restart dnsmasq
sudo systemctl status dnsmasq

# Check config
sudo cat /etc/dnsmasq.conf | grep -A 3 "interface=wlan0"
```

---

## Issue #5: AP Controller Button Clicks Don't Work
**Status**: Not Encountered (preventatively documented)

### Likely Cause
One of:
- `DISPLAY` environment variable not set (GUI can't start)
- Permissions: `pi` user can't run `sudo` without password
- Python dependencies missing (tkinter)

### Quick Fix
```bash
# Test sudo without password
sudo -l | grep hostapd

# Test GUI can start
DISPLAY=:0 python3 /home/pi/ap_controller.py &
# Should open window on screen

# Check Python dependencies
python3 -c "import tkinter; print('OK')"
```

---

## Issue #6: hostapd Doesn't Start on Fresh Boot (Ordering Cycle)
**Status**: ✅ FIXED (December 25, 2026)

### Problem Description
After running fresh installation script, hostapd appears inactive/dead even though it's enabled. Manual `systemctl start hostapd` works fine. Issue only occurs on fresh boot after install.

### Root Cause
wpa_supplicant.service has `Before=network.target` in its base service file. The `wpa_supplicant.service.d/override.conf` adds `After=hostapd.service`. Combined:
- wpa_supplicant must start before network.target
- hostapd must start before dnsmasq 
- dnsmasq must be ready after network-pre.target
- This creates an ordering cycle: `network.target` → `hostapd.service` → `wpa_supplicant.service` → `network.target`

When systemd detects the cycle at boot, it **deletes hostapd's startup job** to break it, leaving hostapd inactive.

### Boot Log Evidence
```
Dec 25 22:55:17 raspberrypi systemd[1]: wpa_supplicant.service: Found ordering cycle on hostapd.service/start
Dec 25 22:55:17 raspberrypi systemd[1]: wpa_supplicant.service: Job hostapd.service/start deleted to break ordering cycle
```

### Fix Applied
Update `wpa_supplicant.service.d/override.conf` to clear the `Before=network.target` constraint:

```ini
[Unit]
After=hostapd.service
Before=
```

The `Before=` (empty value) overrides the base service's `Before=network.target`, breaking the cycle.

### Verification
```bash
# After fresh install and reboot, check boot logs:
journalctl -b | grep -i "ordering cycle"
# Should show NO ordering cycle messages

# Verify hostapd is active on boot:
systemctl is-active hostapd
# Output: active

# Verify both ESP32s connected:
journalctl -u hostapd | grep "associated"
# Should show both device MACs
```

### Technical Details
- **Root cause**: Interaction between base service constraints and override
- **systemd behavior**: Cycles are fatal → jobs deleted → services don't start
- **Solution**: Override the conflicting constraint rather than adding more
- **File location**: `/etc/systemd/system/wpa_supplicant.service.d/override.conf`
- **Impact**: Fresh installations now work on first boot without manual intervention

---

## Issue #5: AP Controller Button Clicks Don't Work
**Status**: Not Encountered (preventatively documented)

### Likely Cause
One of:
- `DISPLAY` environment variable not set (GUI can't start)
- Permissions: `pi` user can't run `sudo` without password
- Python dependencies missing (tkinter)

### Quick Fix
```bash
# Test sudo without password
sudo -l | grep hostapd

# Test GUI can start
DISPLAY=:0 python3 /home/pi/ap_controller.py &
# Should open window on screen

# Check Python dependencies
python3 -c "import tkinter; print('OK')"
```

---

## Summary of System State

| Issue | Root Cause | Fix | Status |
|-------|-----------|-----|--------|
| Disappears after 90s | Power saving timeout + wpa_supplicant | Disable power save + mask wpa_supplicant | ✅ Fixed |
| Not visible in scan | Channel 6 driver bug | Switch to channel 1 | ✅ Fixed |
| Reverts to managed mode | wpa_supplicant auto-start | Mask all wpa_supplicant services | ✅ Fixed |
| hostapd inactive on fresh boot | Systemd ordering cycle | Clear `Before=network.target` in wpa_supplicant override | ✅ Fixed |
| Can't get IP | dnsmasq issues | Restart dnsmasq | Preventative |
| GUI buttons don't work | Environment/permissions | Check DISPLAY and sudo setup | Preventative |

---

## Prevention Checklist

Before deployment, verify:
- [ ] `sudo iw dev wlan0 get power_save` returns `Power save: off`
- [ ] `sudo iw dev wlan0 info | grep type` shows `type AP`
- [ ] `sudo iw dev wlan0 info | grep channel` shows `channel 1`
- [ ] `ps aux | grep wpa_supplicant | grep -v grep` shows no processes
- [ ] `sudo systemctl is-active hostapd` returns `active`
- [ ] `sudo systemctl is-active dnsmasq` returns `active`
- [ ] Desktop can see GREEN-BEAN after 5 minute test
- [ ] Desktop can ping 192.168.4.1 and maintain connection

---

## Files Modified

| File | Change | Date |
|------|--------|------|
| `/etc/hostapd/hostapd.conf` | Changed channel 6 → 1 | Sept 14, 2026 |
| `/etc/systemd/system/wpa_supplicant@wlan0.service` | Masked (symlink to /dev/null) | Sept 14, 2026 |
| `/etc/systemd/system/wpa_supplicant-nl80211@wlan0.service` | Masked (symlink to /dev/null) | Sept 14, 2026 |
| `/etc/systemd/system/wpa_supplicant.service` | Masked (symlink to /dev/null) | Sept 14, 2026 |
| `/etc/systemd/system/wpa_supplicant.service.d/override.conf` | Added `Before=` to clear network.target constraint | Dec 25, 2026 |
| `/home/pi/ap_controller.py` | Added `power_save off` to START | Sept 14, 2026 |

---

## Recommended Testing

### Full Stability Test
```bash
# On RP
ssh pi@192.168.0.212
sudo systemctl restart hostapd
sleep 2
sudo iw dev wlan0 info | grep -E "ssid|type|channel"

# On desktop (5 minute duration)
sudo nmcli dev wifi rescan
sudo nmcli dev wifi connect GREEN-BEAN password 12345678
for i in {1..300}; do 
  sleep 1
  echo -n "."
done
echo ""
sudo nmcli dev wifi list | grep GREEN-BEAN
ping -c 1 192.168.4.1
```

Expected output:
- GREEN-BEAN visible throughout entire 5-minute window
- `ping` succeeds every time
- No disconnects or reconnects observed
