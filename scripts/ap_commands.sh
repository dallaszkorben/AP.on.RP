#!/bin/bash

# GREEN-BEAN AP Management CLI Commands
# Add these aliases to ~/.bashrc on the Raspberry Pi

# AP Control
alias ap-on='sudo systemctl start hostapd && sudo ifconfig wlan0 192.168.4.1 netmask 255.255.255.0'
alias ap-off='sudo systemctl stop hostapd'
alias ap-restart='sudo systemctl restart hostapd && sudo ifconfig wlan0 192.168.4.1 netmask 255.255.255.0'
alias ap-status='sudo systemctl is-active hostapd && echo "✓ AP Running" || echo "✗ AP Stopped"'
alias ap-logs='sudo journalctl -u hostapd -f'
alias ap-config='echo "SSID: $(grep ssid /etc/hostapd/hostapd.conf | cut -d= -f2)"; echo "Password: $(grep wpa_passphrase /etc/hostapd/hostapd.conf | cut -d= -f2)"'

# WiFi Client (wlan1)
alias wifi-scan='sudo iw dev wlan1 scan | grep SSID: | awk -F\'"\'\'"\' \'{print $2}\' | sort -u'
alias wifi-status='sudo wpa_cli -i wlan1 status | grep -E "^ssid|^ip_address"'
alias wifi-connect='sudo wpa_cli -i wlan1 reconfigure'
alias wifi-disconnect='sudo wpa_cli -i wlan1 remove_network all && sudo wpa_cli -i wlan1 save_config'

# System Status
alias rp-status='echo "=== AP STATUS ===" && ap-status && echo "" && echo "=== INTERFACES ===" && ip addr show wlan0 | grep inet && ip addr show wlan1 | grep inet && echo "" && echo "=== SERVICES ===" && sudo systemctl status hostapd dnsmasq ap-manager | grep -E "Active|Running"'
