#!/bin/bash
# Fix wpa_supplicant interference with hostapd AP mode
# Run this if GREEN-BEAN keeps disappearing after 1-2 minutes

set -e

echo "=== Fixing wpa_supplicant interference ==="
echo ""

echo "1. Killing wpa_supplicant processes..."
sudo pkill -9 wpa_supplicant 2>/dev/null || true
sleep 1

echo "2. Removing wpa_supplicant-wlan0 config files..."
sudo rm -f /etc/wpa_supplicant/wpa_supplicant-wlan0.conf

echo "3. Masking wpa_supplicant services on wlan0..."
sudo systemctl mask wpa_supplicant.service 2>/dev/null || true
sudo systemctl mask wpa_supplicant@wlan0 2>/dev/null || true
sudo systemctl mask wpa_supplicant-nl80211@wlan0 2>/dev/null || true

echo "4. Restarting hostapd..."
sudo systemctl restart hostapd
sleep 3

echo ""
echo "=== Verification ==="
echo ""

echo "wlan0 interface info:"
sudo iw dev wlan0 info | grep -E "ssid|type|channel"

echo ""
echo "wpa_supplicant processes:"
if ps aux | grep wpa_supplicant | grep -v grep > /dev/null; then
    echo "ERROR: wpa_supplicant still running!"
    ps aux | grep wpa_supplicant | grep -v grep
    exit 1
else
    echo "✓ No wpa_supplicant running"
fi

echo ""
echo "hostapd status:"
sudo systemctl is-active hostapd

echo ""
echo "✓ Fix complete! GREEN-BEAN should now stay stable."
echo ""
echo "Test connection from another device:"
echo "  1. Scan for GREEN-BEAN"
echo "  2. Connect with password 12345678"
echo "  3. Should remain connected for >5 minutes"
