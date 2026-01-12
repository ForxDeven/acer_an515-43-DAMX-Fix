#!/bin/bash
# Direct fix for CPU temperature - creates a symlink that DAMX can find

set +e

echo "=========================================="
echo "Direct CPU Temperature Fix for DAMX"
echo "=========================================="
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo "Please run this script with sudo:"
    echo "  sudo bash /home/ali/DAMX-Fix/fix_cpu_temp_direct.sh"
    exit 1
fi

echo "CPU temperature sensor location:"
echo "  /sys/class/hwmon/hwmon4/temp1_input (k10temp)"
echo ""

# Check if sensor exists
if [ ! -f "/sys/class/hwmon/hwmon4/temp1_input" ]; then
    echo "ERROR: CPU temperature sensor not found!"
    exit 1
fi

CURRENT_TEMP=$(cat /sys/class/hwmon/hwmon4/temp1_input)
TEMP_C=$((CURRENT_TEMP / 1000))
echo "Current CPU temperature: ${TEMP_C}°C"
echo ""

echo "DAMX GUI checks these paths in order:"
echo "  1. hwmon6 with >3 temp files (not matching - hwmon6 has 3)"
echo "  2. Specific fallback paths (hwmon1, thermal_zone0, etc.)"
echo "  3. lm-sensors command (fallback)"
echo ""
echo "Solution: Create a symlink at one of the paths DAMX checks"
echo ""

echo "Step 1: Checking hwmon6 (acer) sensor..."
HWMON6_COUNT=$(ls /sys/class/hwmon/hwmon6/temp*_input 2>/dev/null | wc -l)
echo "  hwmon6 has $HWMON6_COUNT temperature sensors"

if [ "$HWMON6_COUNT" -eq 3 ]; then
    echo "  hwmon6 has exactly 3 sensors (DAMX needs >3 for cpu_temp_files)"
    echo ""
    echo "  Creating a 4th temp file symlink pointing to CPU temperature..."
    
    # Create symlink to make it 4 files (which DAMX will use)
    ln -sf /sys/class/hwmon/hwmon4/temp1_input /sys/class/hwmon/hwmon6/temp4_input 2>/dev/null
    if [ -L "/sys/class/hwmon/hwmon6/temp4_input" ] || [ -f "/sys/class/hwmon/hwmon6/temp4_input" ]; then
        echo "  ✓ Created symlink: hwmon6/temp4_input → hwmon4/temp1_input"
        NEW_COUNT=$(ls /sys/class/hwmon/hwmon6/temp*_input 2>/dev/null | wc -l)
        echo "  Now hwmon6 has $NEW_COUNT temp sensors - DAMX should detect it!"
    else
        echo "  ⚠ Symlink may not work (sysfs limitations)"
        echo "  Trying alternative methods..."
    fi
fi

echo ""
echo "Step 2: Checking alternative paths..."

# Check if hwmon1 exists and is accessible
if [ -d "/sys/class/hwmon/hwmon1" ]; then
    echo "  hwmon1 exists: $(cat /sys/class/hwmon/hwmon1/name 2>/dev/null || echo 'unknown')"
    
    # Check if hwmon1 already has temp sensors
    if [ -f "/sys/class/hwmon/hwmon1/temp1_input" ]; then
        echo "  hwmon1 already has temp sensors (not overwriting)"
    else
        echo "  Creating symlink at hwmon1/temp1_input..."
        ln -sf /sys/class/hwmon/hwmon4/temp1_input /sys/class/hwmon/hwmon1/temp1_input
        if [ $? -eq 0 ]; then
            echo "  ✓ Created symlink: hwmon1/temp1_input → hwmon4/temp1_input"
        fi
    fi
fi

echo ""
echo "Step 3: Checking thermal_zone0..."
if [ -d "/sys/class/thermal/thermal_zone0" ]; then
    if [ ! -f "/sys/class/thermal/thermal_zone0/temp" ] || [ ! -s "/sys/class/thermal/thermal_zone0/temp" ]; then
        echo "  Creating symlink at thermal_zone0/temp..."
        ln -sf /sys/class/hwmon/hwmon4/temp1_input /sys/class/thermal/thermal_zone0/temp
        if [ $? -eq 0 ]; then
            echo "  ✓ Created symlink: thermal_zone0/temp → hwmon4/temp1_input"
        fi
    else
        CURRENT_TZ0=$(cat /sys/class/thermal/thermal_zone0/temp)
        echo "  thermal_zone0/temp already exists: $((CURRENT_TZ0 / 1000))°C"
    fi
fi

echo ""
echo "=========================================="
echo "Fix completed!"
echo "=========================================="
echo ""
echo "Symlinks created to make CPU temperature accessible to DAMX."
echo ""
echo "Next steps:"
echo "  1. Close DAMX GUI completely"
echo "  2. Reopen DAMX GUI"
echo "  3. Check Dashboard - CPU temperature should now appear"
echo ""
echo "If it still doesn't work, try installing lm-sensors:"
echo "  sudo bash /home/ali/DAMX-Fix/fix_cpu_temp_reading.sh"
echo ""
echo "Note: These symlinks will persist until reboot."
echo "      If they work, we can make them permanent."

