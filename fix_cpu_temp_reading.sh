#!/bin/bash
# Fix for CPU temperature reading in DAMX
# This installs lm-sensors which DAMX can use as a fallback

set +e

echo "=========================================="
echo "CPU Temperature Fix for DAMX"
echo "=========================================="
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo "Please run this script with sudo:"
    echo "  sudo bash /home/ali/DAMX-Fix/fix_cpu_temp_reading.sh"
    exit 1
fi

echo "The CPU temperature sensor exists at:"
echo "  /sys/class/hwmon/hwmon4/temp1_input (k10temp)"
echo ""
echo "However, DAMX GUI doesn't detect this path automatically."
echo ""
echo "Solution: Install lm-sensors which DAMX uses as a fallback."
echo ""

echo "Step 1: Installing lm-sensors..."
if command -v dnf &> /dev/null; then
    dnf install -y lm_sensors
elif command -v apt-get &> /dev/null; then
    apt-get update && apt-get install -y lm-sensors
elif command -v pacman &> /dev/null; then
    pacman -S --noconfirm lm_sensors
else
    echo "  ✗ Cannot detect package manager. Please install lm-sensors manually."
    exit 1
fi

if [ $? -eq 0 ]; then
    echo "  ✓ lm-sensors installed successfully"
else
    echo "  ✗ Failed to install lm-sensors"
    exit 1
fi

echo ""
echo "Step 2: Running sensors-detect..."
echo "  This will detect your hardware sensors."
echo "  Press ENTER for all questions (defaults are safe)."
echo ""
sensors-detect --auto

echo ""
echo "Step 3: Testing sensors..."
if command -v sensors &> /dev/null; then
    echo "  Current readings:"
    sensors | grep -E "Tctl|Package|CPU|Core" | head -5
    echo ""
    echo "  ✓ Sensors command working!"
else
    echo "  ⚠ sensors command not found (may need reboot)"
fi

echo ""
echo "=========================================="
echo "Fix completed!"
echo "=========================================="
echo ""
echo "Next steps:"
echo "  1. Close DAMX GUI completely"
echo "  2. Reopen DAMX GUI"
echo "  3. The CPU temperature should now be visible"
echo ""
echo "If it still doesn't work:"
echo "  - Try restarting your laptop"
echo "  - Check if sensors shows CPU temperature: 'sensors' command"

