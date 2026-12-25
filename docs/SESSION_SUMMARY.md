# GREEN-BEAN Raspberry Pi Dual-WiFi AP - Session Summary

## Quick Reference for Future Reproduction

### What Was Built
A complete dual-WiFi Access Point system on Raspberry Pi with:
- **wlan0**: Access Point (GREEN-BEAN, 192.168.4.1)
- **wlan1**: WiFi client (connects to blabla24 network)
- Web management portal (Flask, http://192.168.4.1:5000)
- Desktop GUI controller (tkinter, no popups)
- CLI commands for terminal control
- Automated systemd services

### Critical Files & Their Purpose

**Config Files** (in `/etc/`):
- `hostapd.conf` - AP SSID/password/channel (wlan0)
- `dnsmasq.conf` - DHCP 192.168.4.2-254 range
- `dhcpcd.conf` - Static IP wlan0 (192.168.4.1), DHCP wlan1
- `wpa_supplicant.service.d/override.conf` - Forces wpa_supplicant to only manage wlan1

**Systemd Services** (in `/etc/systemd/system/`):
- `wlan0-ip.service` - Auto-restores wlan0 IP after hostapd restart (CRITICAL)
- `wpa_supplicant.service.d/override.conf` - Prevents ordering cycle with hostapd
- `ap-manager.service` - Runs Flask web portal

**Applications** (in `/home/pi/`):
- `ap_manager/ap_manager.py` - Flask web app
- `ap_controller.py` - tkinter desktop GUI (no messagebox popups)
- `Desktop/GREEN-BEAN-AP.desktop` - Link-type launcher (points to /usr/share/applications/greenbean-ap.desktop)

### Key Implementation Details

1. **wpa_supplicant override** - Must use `/etc/systemd/system/wpa_supplicant.service.d/override.conf` to prevent wpa_supplicant from managing wlan0 (would interfere with hostapd). **CRITICAL: Must clear `Before=network.target`** to avoid ordering cycle with hostapd.service. The override sets `Before=` (empty) to clear this constraint.

2. **Systemd service ordering** - Critical sequence for AP startup:
   - wlan0-ip.service waits for network-pre.target
   - wlan0-ip.service sets wlan0 IP (192.168.4.1)
   - hostapd.service starts AFTER wlan0-ip.service (via override.conf)
   - dnsmasq.service starts AFTER wlan0-ip.service
   - wpa_supplicant.service runs AFTER hostapd.service and dnsmasq.service
   - **Without** clearing `Before=network.target` from wpa_supplicant, systemd creates a cycle and deletes hostapd's startup job

3. **wlan0 IP restoration** - After hostapd restarts, it doesn't automatically get the IP. The `wlan0-ip.service` fixes this by running `ifconfig wlan0 192.168.4.1 netmask 255.255.255.0` with a 5-second delay to allow network subsystem initialization

3. **Desktop launcher** - Must be Link-type (Type=Link) pointing to application in /usr/share/applications/, not Type=Application directly on desktop. This avoids "Execute File" dialog.

4. **Flask app** - No popups on START/STOP. Status updates in-place via JavaScript polling (/api/status every 5 seconds)

5. **Desktop GUI** - tkinter app with disabled buttons (one button always disabled based on state). No messagebox imports.

### Packages to Install
```bash
sudo apt-get install hostapd dnsmasq dhcpcd5 iw python3-flask
```

### Key IP Assignments
- wlan0: 192.168.4.1/24 (static in dhcpcd.conf)
- DHCP range: 192.168.4.2-254
- wlan1: DHCP from blabla24 network

### Default Credentials
- SSID: GREEN-BEAN
- Password: 12345678
- Web Portal: http://192.168.4.1:5000
- RP SSH: ssh pi@192.168.0.212 (passwordless with SSH key)

### Project Location
Complete reproducible project at:
`/home/akoel/Projects/AP.on.RP/`

**Structure:**
- `config/` - All config files (copy to /etc/)
- `app/` - Flask + GUI apps (copy to ~/ap_manager/ and ~/)
- `systemd/` - Service files (copy to /etc/systemd/system/)
- `desktop/` - Launcher files (copy to ~/Desktop/ and /usr/share/applications/)
- `scripts/install.sh` - Automated deployment
- `docs/` - Technical documentation

### Deployment Steps (from scratch)
1. Copy project to RP: `scp -r AP.on.RP/ pi@192.168.0.212:~/`
2. SSH to RP: `ssh pi@192.168.0.212`
3. Run install: `bash ~/AP.on.RP/scripts/install.sh`
4. Reboot: `sudo reboot`
5. Test: `rp-status` or access http://192.168.4.1:5000

### Testing Checklist
- [ ] GREEN-BEAN visible in WiFi scans
- [ ] Can connect to GREEN-BEAN from desktop
- [ ] Desktop gets DHCP IP in 192.168.4.x range
- [ ] Web portal accessible at http://192.168.4.1:5000
- [ ] Desktop GUI launcher works without dialog
- [ ] START/STOP buttons work without popups
- [ ] Status updates immediately in window
- [ ] CLI commands work: rp-status, ap-on, ap-off, etc.
- [ ] wlan1 can scan and connect to other networks

### Common Issues & Solutions

| Issue | Solution |
|-------|----------|
| GREEN-BEAN not visible | `ap-restart` command |
| wlan0 IP lost after restart | wlan0-ip.service auto-fixes this |
| Web portal not accessible | `sudo systemctl restart ap-manager` |
| "Execute File" dialog on launcher | Must use Link-type launcher in /usr/share/applications/ |
| Messageboxes on START/STOP | Remove messagebox imports, use refresh_status() |
| wpa_supplicant interferes with AP | Override config required (already in project) |

### Files Modified on RP
After installation, these files are created/modified:
- `/etc/hostapd/hostapd.conf`
- `/etc/dnsmasq.conf`
- `/etc/dhcpcd.conf`
- `/etc/systemd/system/wpa_supplicant.service.d/override.conf`
- `/etc/systemd/system/wlan0-ip.service`
- `/etc/systemd/system/ap-manager.service`
- `/home/pi/ap_manager/ap_manager.py`
- `/home/pi/ap_manager/templates/index.html`
- `/home/pi/ap_controller.py`
- `/home/pi/Desktop/GREEN-BEAN-AP.desktop`
- `/usr/share/applications/greenbean-ap.desktop`
- `~/.bashrc` (appended with CLI commands)

### Session Context
- RP hostname: pi@192.168.0.212 (eth0)
- RP also accessible via: 192.168.0.213 (wlan1 when connected to blabla24)
- SSH key authentication configured (passwordless)
- User's local machine: /home/akoel/
- All files fully reproducible in project structure

### Key Lessons Learned
1. **wlan0-ip.service is critical** - Without it, wlan0 loses IP after hostapd restart
2. **wpa_supplicant override prevents conflicts** - Must explicitly configure to only manage wlan1
3. **Link-type desktop launcher avoids dialogs** - Type=Link instead of Type=Application
4. **No popups in GUI apps** - Use status updates instead of messagebox for better UX
5. **Flask with JavaScript polling** - Web portal status updates without page reload
