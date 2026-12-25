#!/bin/bash
# Installation script for AP Controller on Raspberry Pi
# Run this on the RP to deploy all files

echo "📶 AP Controller Setup"
echo "===================="

# Check if running as pi user
if [ "$USER" != "pi" ]; then
    echo "✗ Please run as pi user"
    exit 1
fi

# Create directories
echo "Creating directories..."
mkdir -p ~/.local/share/applications

# Copy config files
echo "Installing config files..."
sudo cp config/hostapd.conf /etc/hostapd/
sudo cp config/dnsmasq.conf /etc/dnsmasq.conf
sudo cp config/dhcpcd.conf /etc/dhcpcd.conf
sudo cp config/wpa_supplicant.conf /etc/wpa_supplicant/

# Create wpa_supplicant override
echo "Setting up wpa_supplicant..."
sudo mkdir -p /etc/systemd/system/wpa_supplicant.service.d/
sudo cp config/wpa_supplicant-override.conf /etc/systemd/system/wpa_supplicant.service.d/override.conf

# Install systemd services
echo "Installing systemd services..."
sudo cp systemd/wlan0-ip.service /etc/systemd/system/
sudo systemctl daemon-reload

# Copy desktop controller
echo "Installing AP Controller..."
cp app/ap_controller.py ~/
chmod +x ~/ap_controller.py

# Register application launcher
echo "Setting up desktop launcher..."
sudo cp desktop/greenbean-ap.desktop /usr/share/applications/
cp desktop/GREEN-BEAN-AP.desktop ~/Desktop/
chmod 644 ~/Desktop/GREEN-BEAN-AP.desktop

# Add CLI commands to bashrc
echo "Adding CLI commands..."
if ! grep -q "alias ap-on=" ~/.bashrc; then
    cat scripts/ap_commands.sh >> ~/.bashrc
    echo "✓ CLI commands added to ~/.bashrc"
fi

# Enable services
echo "Enabling services..."
sudo systemctl enable hostapd dnsmasq wpa_supplicant

# Final status
echo ""
echo "✓ Installation complete!"
echo ""
echo "Next steps:"
echo "1. Reboot: sudo reboot"
echo "2. Test: rp-status"
echo "3. Use AP Controller: Double-click AP Controller icon on desktop"
echo ""
