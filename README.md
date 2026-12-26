# AP Controller for Raspberry Pi

A desktop GUI controller for managing a dual-WiFi Access Point on a Raspberry Pi.

## Project Structure

```
AP.on.RP/
├── docs/                          # Documentation
│   ├── SETUP_GUIDE.md            # Complete setup guide
│   └── SESSION_SUMMARY.md        # Development notes
├── config/                         # Configuration files
│   ├── hostapd.conf              # AP settings
│   ├── dnsmasq.conf              # DHCP server
│   ├── dhcpcd.conf               # Network interface IPs
│   └── wpa_supplicant-override.conf  # WiFi client control
├── app/                            # Applications
│   └── ap_controller.py          # Desktop GUI controller
├── systemd/                        # System services
│   └── wlan0-ip.service          # Auto IP restore
├── desktop/                        # Desktop integration
│   ├── AP-Controller.desktop     # Desktop launcher
│   └── greenbean-ap.desktop      # Application entry
├── scripts/                        # Utility scripts
│   ├── install.sh                # Installation script
│   └── ap_commands.sh            # CLI commands
├── diagnostics/                    # Diagnostics tools
│   └── system-status.sh          # Health check script
└── README.md                       # This file
```

## Features

### 📡 Access Point Management
- **SSID**: Configurable (default: GREEN-BEAN)
- **Password**: Configurable (default: 12345678)
- **IP Address**: 192.168.4.1
- **DHCP Range**: 192.168.4.2 - 192.168.4.254

### 🖥️ Desktop GUI (AP-GUI)
- Start/Stop AP with single click
- Change SSID and password
- Show/hide password field
- Reset to defaults
- Real-time status display
- Scrollable interface for small monitors

### 📡 Dual WiFi
- **wlan0**: Access Point (AP mode)
- **wlan1**: Client connection (can connect to other networks)

## Quick Start

### 1. Copy Files to RP
```bash
# From your local machine
scp -r AP.on.RP/ pi@192.168.0.212:~/

# SSH into RP
ssh pi@192.168.0.212
cd ~/AP.on.RP
```

### 2. Run Installation
```bash
bash scripts/install.sh
```

### 3. Reboot
```bash
sudo reboot
```

### 4. Use AP Controller
- Double-click **AP Controller** icon on desktop
- Start/Stop AP
- Change SSID and password

## Configuration Files

### hostapd.conf
Broadcasts the GREEN-BEAN access point with WPA2 security.
- Modify `ssid=` to change network name
- Modify `wpa_passphrase=` to change password

### dnsmasq.conf
DHCP server for connected clients.
- Configures IP range 192.168.4.2-254
- Sets DNS servers to 8.8.8.8, 8.8.4.4

### dhcpcd.conf
Network interface configuration.
- Sets wlan0 to static IP 192.168.4.1
- Configures wlan1 as DHCP client
- Prevents wpa_supplicant from managing wlan0

### wpa_supplicant-override.conf
Forces wpa_supplicant to only manage wlan1.
- Prevents interference with hostapd on wlan0

## CLI Commands

Once installed, use these from RP terminal:

```bash
# AP Control
ap-on               # Start AP
ap-off              # Stop AP
ap-restart          # Restart AP
ap-status           # Show AP status
ap-logs             # Watch AP logs
ap-config           # Show current SSID/password

# System Status
rp-status           # Show complete status

# Diagnostics
bash ~/AP.on.RP/diagnostics/system-status.sh   # Full health check (8 sections)
```

## Web Portal Features

**NOT YET IMPLEMENTED** - The Flask web application at http://192.168.4.1:5000 is not currently available in this project.

Planned features (for future implementation):
- **AP Status**: See if GREEN-BEAN is running
- **Change SSID/Password**: Update AP credentials
- **Reset to Defaults**: Restore GREEN-BEAN / 12345678
- **Scan Networks**: Find WiFi networks for wlan1
- **Connect wlan1**: Connect RP to another network for internet access
- **View IPs**: See all interface IP addresses

## Desktop Controller

Double-click **GREEN-BEAN-AP** on RP desktop:

- **Status Display**: Shows AP running/stopped
- **STOP Button**: Disables the AP (goes red when AP off)
- **START Button**: Enables the AP (goes green when AP running)
- **No Pop-ups**: Status updates in-place

## Services

### Managed Services
```bash
# View status
sudo systemctl status hostapd dnsmasq

# Enable/disable at boot
sudo systemctl enable/disable hostapd
sudo systemctl enable/disable dnsmasq
sudo systemctl enable/disable wpa_supplicant
```

### Service Dependencies
- `hostapd`: Creates AP on wlan0
- `dnsmasq`: DHCP server for AP clients
- `wlan0-ip.service`: Auto-restores wlan0 IP after hostapd restart
- `wpa_supplicant`: Manages wlan1 client connection

## Troubleshooting

### GREEN-BEAN not visible
```bash
ap-restart
```

### Check logs
```bash
ap-logs                    # hostapd logs
sudo journalctl -u dnsmasq -f   # DHCP logs
```

## Diagnostics

Run the full health check:
```bash
bash ~/AP.on.RP/diagnostics/system-status.sh
```

This performs 8 health checks:
1. **Service Status** - hostapd, dnsmasq, wpa_supplicant running
2. **wlan0 Configuration** - IP, subnet mask, power saving
3. **AP SSID/Password** - Current GREEN-BEAN settings
4. **DHCP Server** - dnsmasq status and configuration
5. **Connected Clients** - ESP32 and other devices (MAC, IP, hostname)
6. **Systemd Ordering** - Service startup dependencies
7. **Error Logs** - Recent errors from services
8. **System Summary** - Overall AP health status

Each check shows the actual command used and provides fix hints if issues are found.

## IP Addresses

| Interface | IP | Purpose |
|-----------|----|----|
| wlan0 | 192.168.4.1 | AP gateway |
| wlan1 | Dynamic | Client connection |
| eth0 | 192.168.0.212 | RP ethernet |

## Default Credentials

| Item | Value |
|------|-------|
| SSID | GREEN-BEAN |
| Password | 12345678 |
| RP SSH | ssh pi@192.168.0.212 |

## File Locations (on RP)

```
/etc/hostapd/hostapd.conf              # AP config
/etc/dnsmasq.conf                      # DHCP config
/etc/dhcpcd.conf                       # IP config
/etc/systemd/system/wlan0-ip.service   # Auto IP restore
/home/pi/ap_controller.py              # Desktop GUI app
~/.bashrc                              # CLI commands (appended)
```

## Support

For detailed setup information, see:
- `docs/SETUP_GUIDE.md` - Complete technical documentation
- `scripts/install.sh` - Automated installation

## License

Personal project for Raspberry Pi AP management.
