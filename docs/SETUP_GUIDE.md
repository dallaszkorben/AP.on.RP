# GREEN-BEAN Access Point Setup Guide

## Overview
This document describes how to set up a dual-WiFi Access Point on a Raspberry Pi:
- **wlan0**: Broadcasts GREEN-BEAN AP (for clients to connect)
- **wlan1**: Connects to blabla24 network (for internet/other network access)

## Hardware Requirements
- Raspberry Pi with built-in WiFi (wlan0)
- USB WiFi dongle (wlan1)
- Ethernet connection (eth0) for initial setup

## Installed Packages
```bash
sudo apt-get install hostapd dnsmasq dhcpcd5 iw python3-flask
```

## Core Configuration Files

### 1. `/etc/hostapd/hostapd.conf` - AP Configuration
```
interface=wlan0
driver=nl80211
ssid=GREEN-BEAN
hw_mode=g
channel=1
wpa=2
wpa_passphrase=12345678
wpa_key_mgmt=WPA-PSK
wpa_pairwise=CCMP
country_code=SE
```
**Purpose**: Configures wlan0 to broadcast GREEN-BEAN SSID with WPA2 security

**Note**: Channel is set to 1 (not 6) due to Broadcom driver limitations - see Troubleshooting section

### 2. `/etc/dnsmasq.conf` - DHCP/DNS for AP
```
interface=wlan0
dhcp-range=192.168.4.2,192.168.4.254,255.255.255.0,24h
dhcp-option=option:router,192.168.4.1
dhcp-option=option:dns-server,8.8.8.8,8.8.4.4
cache-size=150
```
**Purpose**: Assigns IPs (192.168.4.x) to devices connecting to GREEN-BEAN

### 3. `/etc/dhcpcd.conf` - Interface IP Configuration
```
denyinterfaces wpa_supplicant

interface wlan0
static ip_address=192.168.4.1/24
static routers=192.168.4.1
static domain_name_servers=8.8.8.8 8.8.4.4

interface wlan1
```
**Purpose**: 
- Sets wlan0 to static IP 192.168.4.1
- Lets wlan1 get DHCP from blabla24
- Prevents wpa_supplicant from managing wlan0

### Disable wpa_supplicant on wlan0 (Critical)
```bash
# These services will automatically start wpa_supplicant on wlan0 unless masked
sudo systemctl mask wpa_supplicant.service
sudo systemctl mask wpa_supplicant@wlan0
sudo systemctl mask wpa_supplicant-nl80211@wlan0
```
**Purpose**: wpa_supplicant constantly tries to reconnect to saved networks (like blabla5), which reverts wlan0 from AP mode to managed mode. Masking these services prevents automatic startup.

### 5. `/etc/systemd/system/wlan0-ip.service` - Auto IP Restore
```
[Unit]
Description=Set wlan0 IP address for AP
After=hostapd.service
Requires=hostapd.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/bin/sleep 2
ExecStart=/sbin/ifconfig wlan0 192.168.4.1 netmask 255.255.255.0

[Install]
WantedBy=hostapd.service
```
**Purpose**: Automatically restores wlan0's IP when hostapd restarts

## Services

### Running Services
```bash
sudo systemctl enable hostapd      # AP server
sudo systemctl enable dnsmasq      # DHCP server
sudo systemctl enable ap-manager   # Web portal
sudo systemctl enable wpa_supplicant # WiFi client
```

### Check Status
```bash
sudo systemctl status hostapd dnsmasq ap-manager
```

## Desktop Controller

### Location
`~/Desktop/GREEN-BEAN-AP.desktop` - Desktop launcher on RP

### What It Does
- Displays current AP status (Running/Stopped)
- STOP button: Disables AP (hides GREEN-BEAN from clients)
- START button: 
  - Disables power saving on wlan0 (critical for stability)
  - Sets wlan0 static IP 192.168.4.1
  - Enables hostapd broadcast
- Only relevant button is active (clickable)

### How START Works (under the hood)
When you click START, the controller:
1. Runs `sudo iw dev wlan0 set power_save off` - Prevents radio sleep timeout
2. Runs `sudo ifconfig wlan0 192.168.4.1 netmask 255.255.255.0` - Sets IP
3. Runs `sudo systemctl start hostapd` - Starts AP
4. Waits 2-3 seconds for services to stabilize
5. Updates UI to show Running status

### Files
- Python app: `/home/pi/ap_controller.py`
- Shell wrapper: `/home/pi/green-bean-ap.sh`
- Application launcher: `/usr/share/applications/greenbean-ap.desktop`

## Web Portal

### Access
From any device connected to GREEN-BEAN:
```
http://192.168.4.1:5000
```

### Features
- View interface status
- Change AP SSID/password
- Reset to defaults
- Manage wlan1 connections
- Mobile-responsive interface

### Files
- Flask app: `/home/pi/ap_manager/ap_manager.py`
- HTML template: `/home/pi/ap_manager/templates/index.html`
- Service: `/etc/systemd/system/ap-manager.service`

## CLI Commands

Run on RP terminal:

### AP Control
```bash
ap-on              # Start AP
ap-off             # Stop AP
ap-status          # Show AP status
ap-restart         # Restart AP
ap-logs            # Watch AP logs in real-time
ap-config          # Show current SSID/password
```

### WiFi Client (wlan1)
```bash
wifi-scan          # List visible networks
wifi-status        # Show connection status
wifi-connect SSID PASSWORD   # Connect to network
wifi-disconnect    # Disconnect from network
```

### System Status
```bash
rp-status          # Show complete system status
```

## IP Addresses

| Interface | IP | Purpose |
|-----------|----|----|
| wlan0 | 192.168.4.1 | AP gateway (GREEN-BEAN) |
| wlan1 | 192.168.0.x | Client connected to blabla24 |
| eth0 | 192.168.0.212 | RP ethernet connection |

## Troubleshooting

### GREEN-BEAN disappears after ~90 seconds (carrier loss)
**Symptom**: AP starts and broadcasts GREEN-BEAN correctly. Clients can connect. After ~90 seconds, the AP stops broadcasting and becomes unreachable.

**Root Cause**: Two-part issue:
1. **wpa_supplicant interference**: wpa_supplicant runs on wlan0 trying to reconnect to saved networks (blabla5). This causes wlan0 to revert from AP mode to managed mode.
2. **Power management timeout**: Even after disabling wpa_supplicant, the Broadcom driver (brcmfmac) has power saving enabled by default. After ~90 seconds of no activity, the driver puts the radio into sleep mode, which dhcpcd interprets as "carrier lost". This triggers interface teardown, stopping hostapd.

**Diagnosis**:
```bash
# Check dhcpcd logs - look for "carrier lost"
sudo journalctl -u dhcpcd | grep "carrier"

# Check if power saving is on
sudo iw dev wlan0 get power_save
```

**Solution**: Two-step fix:

1. **Disable wpa_supplicant on wlan0** (permanent):
```bash
sudo pkill -9 wpa_supplicant
sudo rm -f /etc/wpa_supplicant/wpa_supplicant-wlan0.conf
sudo systemctl mask wpa_supplicant@wlan0
sudo systemctl mask wpa_supplicant-nl80211@wlan0
sudo systemctl mask wpa_supplicant.service
```

2. **Disable power saving on wlan0** (automatic via ap_controller.py START button):
- The AP controller now calls `sudo iw dev wlan0 set power_save off` before starting hostapd
- This is set fresh every time you click START, ensuring power saving never comes back
- Manual command: `sudo iw dev wlan0 set power_save off`

**Verification** (5+ minute test):
```bash
# Connect to GREEN-BEAN
sudo nmcli dev wifi rescan
sudo nmcli dev wifi connect GREEN-BEAN password 12345678

# Wait 5 minutes
sleep 300

# Should still be visible and reachable
sudo nmcli dev wifi list | grep GREEN-BEAN
ping -c 1 192.168.4.1
```

**Files Changed**:
- `/home/pi/ap_controller.py` - START button now disables power saving
- wpa_supplicant services masked on RP system

### GREEN-BEAN not visible (Broadcom driver issue)
**Symptom**: hostapd shows AP-ENABLED but the SSID doesn't appear in client scans

**Root Cause**: Broadcom brcmfmac driver (used in Raspberry Pi 4/5) has a bug where it cannot send beacon frames on channel 6 with WPA2 enabled. The driver silently fails (vendor IE error -52 in dmesg).

**Solution**: Change channel from 6 to 1 in `/etc/hostapd/hostapd.conf`:
```
# Change this:
channel=6

# To this:
channel=1
```

Then restart:
```bash
sudo systemctl restart hostapd
```

Both channels are in the 2.4GHz band and work equally well. Channel 1 is more reliable with this driver.

**Verification**:
```bash
# Check channel is now 1
sudo iw dev wlan0 info | grep channel

# Desktop should now see GREEN-BEAN
nmcli dev wifi rescan
nmcli dev wifi list | grep GREEN-BEAN
```

### Clients can't connect
```bash
sudo systemctl restart dnsmasq
sudo systemctl status dnsmasq
```

### General visibility issue - restart everything
```bash
sudo systemctl restart hostapd
sudo ifconfig wlan0 192.168.4.1 netmask 255.255.255.0
```

### Clients can't connect
```bash
sudo systemctl restart dnsmasq
sudo systemctl status dnsmasq
```

### Web portal not accessible
```bash
sudo systemctl restart ap-manager
curl http://192.168.4.1:5000
```

### wlan1 won't connect to blabla24
```bash
wifi-disconnect
wifi-connect "blabla24" "ElmebetegekAlmaiban"
sudo wpa_cli -i wlan1 status
```

## How It Works

1. **Boot**:
   - wlan0 gets 192.168.4.1 automatically
   - hostapd starts broadcasting GREEN-BEAN
   - dnsmasq starts DHCP server
   - wpa_supplicant starts (only manages wlan1)
   - Web portal starts on port 5000

2. **Client Connection**:
   - Device scans and sees GREEN-BEAN
   - Device connects with password 12345678
   - DHCP assigns 192.168.4.2-254
   - Client can access web portal at 192.168.4.1:5000

3. **AP Control**:
   - Click STOP on desktop app: hostapd stops
   - Click START on desktop app: hostapd restarts, wlan0 IP auto-restored
   - wlan0-ip.service ensures IP is always set after hostapd restart

4. **Internet Access**:
   - wlan1 separately connects to blabla24
   - RP can access internet via wlan1
   - Clients on GREEN-BEAN can access internet through RP forwarding (if enabled)

## SSH Key Setup (for remote access)

Password-less SSH configured:
```bash
# Public key already added to RP
ssh pi@192.168.0.212  # No password needed
```

## Reproduction Steps

If you need to recreate this setup:

1. Install packages: `sudo apt-get install hostapd dnsmasq dhcpcd5 iw python3-flask`
2. Copy configuration files from this guide
3. Set up wpa_supplicant override: `/etc/systemd/system/wpa_supplicant.service.d/override.conf`
4. Create wlan0-ip.service: `/etc/systemd/system/wlan0-ip.service`
5. Copy Flask app: `/home/pi/ap_manager/`
6. Copy desktop controller: `/home/pi/ap_controller.py`
7. Create desktop launcher: `~/Desktop/GREEN-BEAN-AP.desktop`
8. Enable all services: `sudo systemctl enable hostapd dnsmasq ap-manager wpa_supplicant`
9. Reboot: `sudo reboot`

## Default Credentials

| Item | Value |
|------|-------|
| SSID | GREEN-BEAN |
| Password | 12345678 |
| AP IP | 192.168.4.1 |
| Web Portal | http://192.168.4.1:5000 |
| RP Access | ssh pi@192.168.0.212 |

## Technical Details

### Power Saving Issue (Broadcom brcmfmac driver)
The Broadcom WiFi chipset used in Raspberry Pi has power saving enabled by default. After ~90 seconds without client activity:
- Driver enters power-save mode (radio sleeps)
- dhcpcd detects "carrier lost" 
- Interface shuts down
- hostapd is killed (no interface to broadcast on)

**Solution**: Disable power saving at startup (done via ap_controller.py).

**Why 90 seconds?**: Exact timeout depends on driver settings, typically 60-120 seconds of inactivity.

### wpa_supplicant Conflict
wpa_supplicant is designed to manage WiFi client connections. If it runs on wlan0 while hostapd is also running:
- wpa_supplicant detects the SSID it's configured to connect to (blabla5)
- It forces wlan0 to managed mode (overriding hostapd's AP mode)
- Connection switches from GREEN-BEAN AP to blabla5 client
- Clients lose connection

**Solution**: Mask all wpa_supplicant services on wlan0, use only for wlan1 (if needed).

### Channel Selection (Broadcom driver limitation)
Broadcom brcmfmac has a known bug with channel 6 + WPA2:
- Driver fails to send beacon frames (vendor IE error -52)
- SSID doesn't appear in client scans despite hostapd showing AP-ENABLED
- Switching to channel 1 resolves the issue

**Current config**: Channel 1 (2412 MHz, 2.4GHz band).

## Last Setup Date
September 14, 2026 (power saving fix added)

## Status
✅ Fully Operational (stable 5+ minute connections verified)
