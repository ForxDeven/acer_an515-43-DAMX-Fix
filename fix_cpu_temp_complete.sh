#!/bin/bash
# Complete fix for CPU temperature reading in DAMX
# This script tries multiple methods to make CPU temperature accessible

set +e

echo "=========================================="
echo "Complete CPU Temperature Fix for DAMX"
echo "=========================================="
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo "Please run this script with sudo:"
    echo "  sudo bash /home/ali/DAMX-Fix/fix_cpu_temp_complete.sh"
    exit 1
fi

CPU_TEMP_PATH="/sys/class/hwmon/hwmon4/temp1_input"
if [ ! -f "$CPU_TEMP_PATH" ]; then
    echo "ERROR: CPU temperature sensor not found at $CPU_TEMP_PATH"
    exit 1
fi

CURRENT_TEMP=$(cat "$CPU_TEMP_PATH")
TEMP_C=$((CURRENT_TEMP / 1000))
echo "CPU temperature sensor: $CPU_TEMP_PATH"
echo "Current CPU temperature: ${TEMP_C}°C"
echo ""

echo "Problem: DAMX GUI doesn't check this path automatically."
echo ""

echo "Solution 1: Install lm-sensors (Best option)"
echo "-------------------------------------------"
if command -v sensors &> /dev/null; then
    echo "✓ lm-sensors already installed"
    sensors | grep -i "cpu\|tctl\|package" | head -3
else
    echo "Installing lm-sensors..."
    if command -v dnf &> /dev/null; then
        dnf install -y lm_sensors >/dev/null 2>&1
        if [ $? -eq 0 ]; then
            echo "✓ lm-sensors installed"
            echo "Running sensors-detect (auto mode)..."
            yes "" | sensors-detect --auto >/dev/null 2>&1
        else
            echo "✗ Failed to install lm-sensors"
        fi
    else
        echo "✗ Package manager not detected (dnf/apt)"
    fi
fi

echo ""
echo "Solution 2: Create thermal_zone0 (Fallback path)"
echo "-------------------------------------------"
if [ -d "/sys/class/thermal" ]; then
    if [ ! -d "/sys/class/thermal/thermal_zone0" ]; then
        echo "Creating thermal_zone0 directory structure..."
        # Can't create sysfs directories, so we'll skip this
        echo "⚠ Cannot create thermal_zone0 (sysfs limitation)"
    else
        if [ -f "/sys/class/thermal/thermal_zone0/temp" ]; then
            EXISTING=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null)
            if [ -n "$EXISTING" ] && [ "$EXISTING" != "0" ]; then
                echo "✓ thermal_zone0/temp already exists: $((EXISTING / 1000))°C"
            else
                echo "Creating symlink at thermal_zone0/temp..."
                ln -sf "$CPU_TEMP_PATH" /sys/class/thermal/thermal_zone0/temp 2>/dev/null
                if [ -L "/sys/class/thermal/thermal_zone0/temp" ] || [ -f "/sys/class/thermal/thermal_zone0/temp" ]; then
                    echo "✓ Created symlink: thermal_zone0/temp → CPU temp"
                else
                    echo "⚠ Symlink creation may have failed (sysfs limitation)"
                fi
            fi
        fi
    fi
fi

echo ""
echo "Solution 3: Make hwmon6 have 4+ temp files"
echo "-------------------------------------------"
HWMON6_COUNT=$(ls /sys/class/hwmon/hwmon6/temp*_input 2>/dev/null | wc -l)
echo "hwmon6 currently has $HWMON6_COUNT temperature sensors"
if [ "$HWMON6_COUNT" -eq 3 ]; then
    echo "Creating temp4_input symlink to make it 4 sensors..."
    ln -sf "$CPU_TEMP_PATH" /sys/class/hwmon/hwmon6/temp4_input 2>/dev/null
    NEW_COUNT=$(ls /sys/class/hwmon/hwmon6/temp*_input 2>/dev/null | wc -l)
    if [ "$NEW_COUNT" -gt 3 ]; then
        echo "✓ hwmon6 now has $NEW_COUNT temp sensors"
    else
        echo "⚠ Symlink may not persist (sysfs limitation)"
    fi
fi

echo ""
echo "Solution 4: Create hwmon1 symlink (Fallback path)"
echo "-------------------------------------------"
if [ -d "/sys/class/hwmon/hwmon1" ]; then
    if [ ! -f "/sys/class/hwmon/hwmon1/temp1_input" ]; then
        echo "Creating temp1_input at hwmon1..."
        ln -sf "$CPU_TEMP_PATH" /sys/class/hwmon/hwmon1/temp1_input 2>/dev/null
        if [ -L "/sys/class/hwmon/hwmon1/temp1_input" ] || [ -f "/sys/class/hwmon/hwmon1/temp1_input" ]; then
            echo "✓ Created symlink: hwmon1/temp1_input → CPU temp"
        else
            echo "⚠ Symlink creation may have failed"
        fi
    else
        echo "hwmon1/temp1_input already exists"
    fi
fi

echo ""
echo "=========================================="
echo "Fix Summary"
echo "=========================================="
echo ""
echo "Methods attempted:"
echo "  1. lm-sensors installation: $(command -v sensors >/dev/null && echo '✓ Installed' || echo '✗ Not available')"
echo "  2. thermal_zone0 symlink: $(test -L /sys/class/thermal/thermal_zone0/temp 2>/dev/null && echo '✓ Created' || echo '✗ Failed/Skipped')"
echo "  3. hwmon6 temp4 symlink: $(test -L /sys/class/hwmon/hwmon6/temp4_input 2>/dev/null && echo '✓ Created' || echo '✗ Failed/Skipped')"
echo "  4. hwmon1 temp1 symlink: $(test -L /sys/class/hwmon/hwmon1/temp1_input 2>/dev/null && echo '✓ Created' || echo '✗ Failed/Skipped')"
echo ""
echo "Note: Symlinks in sysfs may not persist across reboots."
echo "      The most reliable solution is installing lm-sensors."
echo ""
echo "Next steps:"
echo "  1. Close DAMX GUI completely"
echo "  2. Reopen DAMX GUI"
echo "  3. Check Dashboard - CPU temperature should appear"
echo ""
echo "If it still doesn't work:"
echo "  - Try restarting your laptop"
echo "  - Check terminal output when launching DAMX for errors"
echo "  - Run 'sensors' command to verify lm-sensors is working"

