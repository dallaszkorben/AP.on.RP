#!/bin/bash

# GREEN-BEAN AP System Status Diagnostic Script
# Comprehensive health check for AP.on.RP deployment
# Run with: bash diagnostics/system-status.sh

set -o pipefail

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Helper functions
print_header() {
    echo -e "\n${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}"
}

print_check() {
    local status=$1
    local message=$2
    if [ "$status" == "✓" ]; then
        echo -e "${GREEN}✓${NC} $message"
    elif [ "$status" == "✗" ]; then
        echo -e "${RED}✗${NC} $message"
    else
        echo -e "${YELLOW}⚠${NC} $message"
    fi
}

print_info() {
    echo -e "${CYAN}ℹ${NC} $1"
}

print_cmd() {
    echo -e "${CYAN}  $ $1${NC}"
}

# ====================
# SECTION 1: SERVICE STATUS
# ====================
print_header "1. SERVICE STATUS"

check_service() {
    local service=$1
    if systemctl is-active --quiet $service; then
        print_check "✓" "$service is ACTIVE"
        print_cmd "systemctl status $service"
        systemctl status $service | grep "Active:" | sed 's/^/  /'
        return 0
    else
        print_check "✗" "$service is INACTIVE"
        print_cmd "systemctl status $service"
        systemctl status $service | grep "Active:" | sed 's/^/  /'
        echo -e "    ${CYAN}Fix: sudo systemctl start $service${NC}"
        return 1
    fi
}

HOSTAPD_OK=0
DNSMASQ_OK=0
WLAN0IP_OK=0

check_service "hostapd.service" && HOSTAPD_OK=1
check_service "dnsmasq.service" && DNSMASQ_OK=1
check_service "wlan0-ip.service" && WLAN0IP_OK=1

# ====================
# SECTION 2: WLAN0 CONFIGURATION
# ====================
print_header "2. WLAN0 CONFIGURATION"

# Check if wlan0 exists
if ip link show wlan0 &>/dev/null; then
    print_check "✓" "wlan0 interface exists"
else
    print_check "✗" "wlan0 interface NOT FOUND"
    exit 1
fi

# Check wlan0 IP address (should be 192.168.4.1)
WLAN0_IP=$(ip addr show wlan0 | grep "inet " | awk '{print $2}' | cut -d/ -f1)
if [ -z "$WLAN0_IP" ]; then
    print_check "✗" "wlan0 has NO IP address"
    print_cmd "ip addr show wlan0 | grep inet"
    echo -e "    ${CYAN}Fix: sudo systemctl restart wlan0-ip.service${NC}"
else
    if [ "$WLAN0_IP" == "192.168.4.1" ]; then
        print_check "✓" "wlan0 IP is 192.168.4.1"
        print_cmd "ip addr show wlan0 | grep inet"
    else
        print_check "⚠" "wlan0 IP is $WLAN0_IP (expected 192.168.4.1)"
        print_cmd "ip addr show wlan0 | grep inet"
        echo -e "    ${CYAN}Fix: sudo ifconfig wlan0 192.168.4.1 netmask 255.255.255.0${NC}"
    fi
fi

# Check wlan0 mode (should be AP)
WLAN0_MODE=$(/usr/sbin/iw dev wlan0 info 2>/dev/null | grep "type" | awk '{print $2}')
if [ "$WLAN0_MODE" == "AP" ]; then
    print_check "✓" "wlan0 mode is AP"
    print_cmd "/usr/sbin/iw dev wlan0 info | grep type"
else
    print_check "✗" "wlan0 mode is $WLAN0_MODE (expected AP)"
    print_cmd "/usr/sbin/iw dev wlan0 info | grep type"
    echo -e "    ${CYAN}Fix: sudo systemctl restart hostapd${NC}"
fi

# Check wlan0 channel
WLAN0_CHANNEL=$(/usr/sbin/iw dev wlan0 info 2>/dev/null | grep "channel" | awk '{print $2}')

if [ -n "$WLAN0_CHANNEL" ]; then
    if [ "$WLAN0_CHANNEL" == "1" ]; then
        print_check "✓" "wlan0 channel is 1 (correct)"
        print_cmd "/usr/sbin/iw dev wlan0 info | grep channel"
    else
        print_check "⚠" "wlan0 channel is $WLAN0_CHANNEL (recommended: 1)"
        print_cmd "/usr/sbin/iw dev wlan0 info | grep channel"
    fi
else
    print_check "⚠" "Could not determine wlan0 channel"
    print_cmd "/usr/sbin/iw dev wlan0 info | grep channel"
fi

# Check power saving (should be OFF)
POWER_SAVE=$(/usr/sbin/iw dev wlan0 get power_save 2>/dev/null | grep "Power save:" | awk '{print $3}')

if [ "$POWER_SAVE" == "off" ]; then
    print_check "✓" "Power saving is OFF (correct)"
    print_cmd "/usr/sbin/iw dev wlan0 get power_save"
elif [ -n "$POWER_SAVE" ]; then
    print_check "⚠" "Power saving is $POWER_SAVE (should be off)"
    print_cmd "/usr/sbin/iw dev wlan0 get power_save"
    echo -e "    ${CYAN}Fix: sudo /usr/sbin/iw dev wlan0 set power_save off${NC}"
else
    print_check "⚠" "Could not verify power saving"
    print_cmd "/usr/sbin/iw dev wlan0 get power_save"
fi

# ====================
# SECTION 3: GREEN-BEAN SSID BROADCAST
# ====================
print_header "3. GREEN-BEAN SSID BROADCAST"

# Check hostapd config
if grep -q "ssid=GREEN-BEAN" /etc/hostapd/hostapd.conf 2>/dev/null; then
    print_check "✓" "hostapd.conf has SSID GREEN-BEAN"
    print_cmd "grep ssid= /etc/hostapd/hostapd.conf"
else
    print_check "⚠" "Could not verify SSID in hostapd.conf"
    print_cmd "grep ssid= /etc/hostapd/hostapd.conf"
fi

# Check if hostapd is broadcasting (look in logs)
if systemctl is-active --quiet hostapd; then
    if journalctl -u hostapd -n 100 --no-pager 2>/dev/null | grep -q "AP-ENABLED"; then
        print_check "✓" "hostapd reports AP-ENABLED"
    elif journalctl -u hostapd -n 100 --no-pager 2>/dev/null | grep -q "interface state.*ENABLED"; then
        print_check "✓" "hostapd AP interface is enabled"
    else
        print_check "⚠" "Could not verify AP-ENABLED in logs"
    fi
else
    print_check "✗" "hostapd not running - cannot verify broadcast"
fi

# ====================
# SECTION 4: DHCP STATUS
# ====================
print_header "4. DHCP STATUS (dnsmasq)"

if systemctl is-active --quiet dnsmasq; then
    print_check "✓" "dnsmasq is running"
    
    # Check dnsmasq config
    if grep -q "interface=wlan0" /etc/dnsmasq.conf 2>/dev/null; then
        print_check "✓" "dnsmasq configured for wlan0"
        print_cmd "grep interface= /etc/dnsmasq.conf"
    else
        print_check "⚠" "dnsmasq wlan0 configuration not found"
        print_cmd "grep interface= /etc/dnsmasq.conf"
        echo -e "    ${CYAN}Fix: Check /etc/dnsmasq.conf for interface=wlan0${NC}"
    fi
    
    # Check DHCP range
    DHCP_RANGE=$(grep "dhcp-range" /etc/dnsmasq.conf 2>/dev/null | head -1)
    if [ -n "$DHCP_RANGE" ]; then
        print_info "DHCP range: $DHCP_RANGE"
    fi
    
    # Count active leases
    LEASE_COUNT=$(dnsmasq-query dhcp-leases 2>/dev/null | wc -l || echo "unknown")
    print_info "Active DHCP leases: $LEASE_COUNT"
else
    print_check "✗" "dnsmasq is not running"
    echo -e "    ${CYAN}Fix: sudo systemctl start dnsmasq${NC}"
fi

# ====================
# SECTION 5: CONNECTED CLIENTS
# ====================
print_header "5. CONNECTED CLIENTS"

if systemctl is-active --quiet hostapd; then
    # Use iw to get real connected stations
    STATION_COUNT=$(/usr/sbin/iw dev wlan0 station dump 2>/dev/null | grep "^Station" | wc -l)
    
    if [ "$STATION_COUNT" -gt 0 ]; then
        print_check "✓" "Found $STATION_COUNT connected client(s)"
        
        print_cmd "/usr/sbin/iw dev wlan0 station dump"
        print_cmd "ip neigh show | grep 192.168.4"
        print_cmd "journalctl -u dnsmasq --no-pager | grep DHCPACK"
        
        # Get station details with hostnames from dnsmasq logs
        /usr/sbin/iw dev wlan0 station dump 2>/dev/null | while IFS= read -r line; do
            if [[ $line =~ ^Station ]]; then
                MAC=$(echo "$line" | grep -oE '[0-9a-f]{2}(:[0-9a-f]{2}){5}')
                # Get IP from neighbor table
                IP=$(ip neigh show | grep "$MAC" | awk '{print $1}')
                # Get hostname from dnsmasq DHCP logs (most recent DHCPACK for this MAC)
                HOSTNAME=$(journalctl -u dnsmasq --no-pager 2>/dev/null | grep "DHCPACK" | grep "$MAC" | tail -1 | awk '{print $NF}')
                echo "  MAC: $MAC  IP: $IP  Name: $HOSTNAME"
            fi
        done
    else
        print_check "⚠" "No clients currently connected"
        print_cmd "/usr/sbin/iw dev wlan0 station dump"
    fi
    
    # Also show recent log entries
    print_info "Recent associations from hostapd logs:"
    print_cmd "journalctl -u hostapd -n 20 | grep -E 'associated|disassociated'"
    journalctl -u hostapd -n 20 --no-pager 2>/dev/null | grep -E "associated|disassociated" | tail -5 | sed 's/^/  /'
else
    print_check "✗" "hostapd not running - cannot check clients"
fi

# ====================
# SECTION 6: SYSTEMD SERVICE ORDERING
# ====================
print_header "6. SYSTEMD SERVICE ORDERING"

# Check for ordering cycles
print_cmd "journalctl -b | grep -i 'ordering cycle'"
CYCLES=$(journalctl -b --no-pager 2>/dev/null | grep -i "ordering cycle" | wc -l)
if [ "$CYCLES" -eq 0 ]; then
    print_check "✓" "No systemd ordering cycles detected"
else
    print_check "✗" "Found $CYCLES ordering cycle(s) in boot logs"
    journalctl -b --no-pager 2>/dev/null | grep -i "ordering cycle" | sed 's/^/  /'
fi

# Check service dependencies
print_info "Service startup order verification:"
print_cmd "systemctl cat hostapd.service.d/override.conf"

# wlan0-ip should run before hostapd
if systemctl cat hostapd.service 2>/dev/null | grep -q "After=wlan0-ip"; then
    print_check "✓" "hostapd starts AFTER wlan0-ip.service"
elif systemctl cat hostapd.service.d/override.conf 2>/dev/null | grep -q "After=wlan0-ip"; then
    print_check "✓" "hostapd starts AFTER wlan0-ip.service (via override)"
else
    print_check "⚠" "Could not verify hostapd depends on wlan0-ip"
fi

# Check wpa_supplicant override
print_cmd "cat /etc/systemd/system/wpa_supplicant.service.d/override.conf"
if [ -f /etc/systemd/system/wpa_supplicant.service.d/override.conf ]; then
    if grep -q "Before=" /etc/systemd/system/wpa_supplicant.service.d/override.conf; then
        print_check "✓" "wpa_supplicant override clears Before= constraint"
    else
        print_check "⚠" "wpa_supplicant override found but Before= not cleared"
    fi
fi

# ====================
# SECTION 7: ERROR LOG CHECK
# ====================
print_header "7. RECENT ERRORS & WARNINGS"

print_cmd "journalctl -u hostapd -u dnsmasq -u wlan0-ip | grep -iE 'error|failed|unable'"
ERRORS=$(journalctl -u hostapd -u dnsmasq -u wlan0-ip --no-pager 2>/dev/null | grep -iE "error|failed|unable" | tail -5)
if [ -z "$ERRORS" ]; then
    print_check "✓" "No recent errors in service logs"
else
    print_check "⚠" "Found recent errors:"
    echo "$ERRORS" | sed 's/^/  /'
fi

# ====================
# SECTION 8: SUMMARY
# ====================
print_header "8. HEALTH SUMMARY"

TOTAL_ISSUES=0

if [ "$HOSTAPD_OK" -eq 0 ]; then
    print_check "✗" "hostapd service not active"
    ((TOTAL_ISSUES++))
fi

if [ "$DNSMASQ_OK" -eq 0 ]; then
    print_check "✗" "dnsmasq service not active"
    ((TOTAL_ISSUES++))
fi

if [ "$WLAN0IP_OK" -eq 0 ]; then
    print_check "✗" "wlan0-ip service not active"
    ((TOTAL_ISSUES++))
fi

if [ "$WLAN0_IP" != "192.168.4.1" ]; then
    print_check "✗" "wlan0 IP not correct"
    ((TOTAL_ISSUES++))
fi

if [ "$WLAN0_MODE" != "AP" ]; then
    print_check "✗" "wlan0 mode not AP"
    ((TOTAL_ISSUES++))
fi

echo ""
if [ "$TOTAL_ISSUES" -eq 0 ]; then
    echo -e "${GREEN}✓ SYSTEM HEALTHY - All checks passed!${NC}"
    exit 0
else
    echo -e "${YELLOW}⚠ ISSUES FOUND: $TOTAL_ISSUES problem(s) detected${NC}"
    exit 1
fi
